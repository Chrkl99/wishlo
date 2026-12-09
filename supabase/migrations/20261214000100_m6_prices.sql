-- =============================================================================
-- Meilenstein 6: Preisvergleich
-- Angebote kommen nur über die Edge Function `offers` (idealo bzw. Mock) in den
-- Zwischenspeicher. Die App liest sie über get_offers, Klicks auf Shop-Links laufen
-- über open_offer (zählt anonym, liefert den Affiliate-Link).
-- =============================================================================

insert into public.app_settings (key, value) values
  ('offer_refreshes_per_hour', '60'::jsonb),   -- Abrufe je Konto und Stunde (nur echte Aktualisierungen)
  ('offer_fetch_lock_seconds', '30'::jsonb),   -- solange gilt ein laufender Abruf als "in Arbeit"
  ('offers_max_per_product', '30'::jsonb)
on conflict (key) do nothing;

-- Herkunft der Angebote (idealo, mock, …), damit die Quelle tauschbar bleibt.
alter table public.offers add column source text not null default 'idealo'
  check (source ~ '^[a-z0-9_]{1,20}$');

-- "Preis ab" zeigt den zuletzt bekannten günstigsten Preis, auch wenn der Cache
-- abgelaufen ist; ob er frisch ist, steht in fetched_at. Ohne das verschwände der
-- Preis im Feed sechs Stunden nach dem letzten Abruf.
create or replace view public.product_best_prices
with (security_invoker = true) as
select distinct on (o.product_id, o.country)
  o.product_id,
  o.country,
  o.currency,
  (o.price_cents + o.shipping_cents) as total_cents,
  o.merchant,
  o.fetched_at
from public.offers o
order by o.product_id, o.country, (o.price_cents + o.shipping_cents) asc, o.fetched_at desc;

-- Stand je Produkt und Land: wann zuletzt abgerufen, läuft gerade ein Abruf, letzter Fehler.
create table public.offer_fetches (
  product_id  uuid not null references public.products (id) on delete cascade,
  country     char(2) not null,
  status      text not null check (status in ('running', 'ok', 'empty', 'error')),
  started_at  timestamptz not null default now(),
  finished_at timestamptz,
  fetched_at  timestamptz,              -- letzter erfolgreicher Abruf
  last_error  text check (char_length(last_error) <= 300),
  primary key (product_id, country)
);
alter table public.offer_fetches enable row level security;

-- Wer wann eine Aktualisierung ausgelöst hat (nur für das Limit, 1 Tag aufbewahrt).
create table public.offer_refresh_requests (
  id         bigint generated always as identity primary key,
  account_id uuid not null references public.accounts (id) on delete cascade,
  product_id uuid not null references public.products (id) on delete cascade,
  created_at timestamptz not null default now()
);
create index offer_refresh_requests_account_idx on public.offer_refresh_requests (account_id, created_at desc);
alter table public.offer_refresh_requests enable row level security;

-- Klicks auf Shop-Links, nur als Tageszähler ohne Personenbezug.
create table public.offer_clicks (
  product_id uuid not null references public.products (id) on delete cascade,
  merchant   text not null,
  country    char(2) not null,
  day        date not null default current_date,
  source     text not null check (source in ('app', 'web')),
  clicks     integer not null default 0 check (clicks >= 0),
  primary key (product_id, merchant, country, day, source)
);
alter table public.offer_clicks enable row level security;

-- Alle drei Tabellen: keine Policies, nur über die Funktionen unten erreichbar.
revoke all on public.offer_fetches, public.offer_refresh_requests, public.offer_clicks from anon, authenticated;

-- -----------------------------------------------------------------------------
-- Aktualisierung anfordern (aufgerufen von der Edge Function im Namen des Nutzers)
-- Ergebnis: fresh   – Cache ist gültig, nichts zu tun
--           busy    – ein anderer Abruf läuft gerade
--           claimed – dieser Aufruf soll abrufen (Sperre gesetzt)
-- Über dem Limit: WL429.
-- -----------------------------------------------------------------------------
create or replace function public.request_offer_refresh(p_product_id uuid, p_country text default 'DE')
returns text
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_account uuid := auth.uid();
  v_country text := upper(coalesce(p_country, 'DE'));
  v_state   public.offer_fetches;
  v_ttl     interval := make_interval(hours => app.setting_int('offers_cache_ttl_hours', 6));
  v_lock    interval := make_interval(secs => app.setting_int('offer_fetch_lock_seconds', 30));
begin
  if v_account is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;
  if v_country !~ '^[A-Z]{2}$' then
    raise exception 'country invalid' using errcode = '22023', hint = 'country';
  end if;
  if not exists (select 1 from public.products where id = p_product_id) then
    raise exception 'product not found' using errcode = 'WL404';
  end if;

  select * into v_state from public.offer_fetches
  where product_id = p_product_id and country = v_country
  for update;

  if v_state.fetched_at is not null and v_state.fetched_at > now() - v_ttl then
    return 'fresh';
  end if;
  if v_state.status = 'running' and v_state.started_at > now() - v_lock then
    return 'busy';
  end if;

  if (select count(*) from public.offer_refresh_requests r
      where r.account_id = v_account and r.created_at > now() - interval '1 hour')
     >= app.setting_int('offer_refreshes_per_hour', 60) then
    raise exception 'too many price refreshes' using errcode = 'WL429';
  end if;

  delete from public.offer_refresh_requests where created_at < now() - interval '1 day';
  insert into public.offer_refresh_requests (account_id, product_id) values (v_account, p_product_id);

  insert into public.offer_fetches as f (product_id, country, status, started_at, finished_at, last_error)
  values (p_product_id, v_country, 'running', now(), null, null)
  on conflict (product_id, country) do update
    set status = 'running', started_at = now(), finished_at = null;
  return 'claimed';
end;
$$;

-- -----------------------------------------------------------------------------
-- Ergebnis eines Abrufs speichern (nur Service-Rolle). Ersetzt die Angebote des
-- Produkts in einem Schritt. Bei Fehler bleiben die alten Angebote stehen.
-- p_offers: [{merchant, price_cents, shipping_cents, currency, delivery_time, url, affiliate_url}]
-- -----------------------------------------------------------------------------
create or replace function public.store_offers(
  p_product_id uuid,
  p_country    text,
  p_source     text,
  p_offers     jsonb,
  p_error      text default null
)
returns integer
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_country text := upper(p_country);
  v_count   int;
  o         jsonb;
begin
  if p_error is not null then
    update public.offer_fetches
       set status = 'error', finished_at = now(), last_error = left(p_error, 300)
     where product_id = p_product_id and country = v_country;
    return 0;
  end if;

  if jsonb_typeof(p_offers) is distinct from 'array' then
    raise exception 'offers must be an array' using errcode = '22023', hint = 'offers';
  end if;
  if jsonb_array_length(p_offers) > app.setting_int('offers_max_per_product', 30) then
    raise exception 'too many offers' using errcode = '22023', hint = 'offers';
  end if;
  for o in select * from jsonb_array_elements(p_offers) loop
    if coalesce(char_length(trim(o ->> 'merchant')), 0) not between 1 and 100
       or (o ->> 'price_cents') !~ '^[0-9]{1,9}$'
       or coalesce(o ->> 'shipping_cents', '0') !~ '^[0-9]{1,7}$'
       or coalesce(o ->> 'currency', 'EUR') !~ '^[A-Z]{3}$'
       or (o ->> 'url') !~ '^https://[^\s]{4,}$' or char_length(o ->> 'url') > 2000
       or (o ->> 'affiliate_url' is not null
           and ((o ->> 'affiliate_url') !~ '^https://[^\s]{4,}$' or char_length(o ->> 'affiliate_url') > 2000))
       or char_length(o ->> 'delivery_time') > 60 then
      raise exception 'offer invalid' using errcode = '22023', hint = 'offers';
    end if;
  end loop;

  delete from public.offers where product_id = p_product_id and country = v_country;
  insert into public.offers (product_id, country, merchant, price_cents, shipping_cents, currency,
                             delivery_time, url, affiliate_url, source, fetched_at)
  select p_product_id, v_country, trim(e ->> 'merchant'), (e ->> 'price_cents')::int,
         coalesce((e ->> 'shipping_cents')::int, 0), coalesce(e ->> 'currency', 'EUR'),
         nullif(trim(e ->> 'delivery_time'), ''), e ->> 'url', e ->> 'affiliate_url', p_source, now()
  from jsonb_array_elements(p_offers) e;
  get diagnostics v_count = row_count;

  insert into public.offer_fetches as f (product_id, country, status, started_at, finished_at, fetched_at)
  values (p_product_id, v_country, case when v_count = 0 then 'empty' else 'ok' end, now(), now(), now())
  on conflict (product_id, country) do update
    set status = excluded.status, finished_at = now(), fetched_at = now(), last_error = null;
  return v_count;
end;
$$;

-- -----------------------------------------------------------------------------
-- Angebote lesen: sortiert nach Gesamtpreis, mit Stand und "veraltet".
-- Links liefert erst open_offer (damit Klicks gezählt werden).
-- -----------------------------------------------------------------------------
create or replace function public.get_offers(p_product_id uuid, p_country text default 'DE')
returns table (
  id             uuid,
  merchant       text,
  price_cents    integer,
  shipping_cents integer,
  total_cents    integer,
  currency       text,
  delivery_time  text,
  fetched_at     timestamptz,
  is_stale       boolean
)
language sql
stable
security definer
set search_path = ''
as $$
  select o.id, o.merchant, o.price_cents, o.shipping_cents, o.price_cents + o.shipping_cents,
         o.currency::text, o.delivery_time, o.fetched_at,
         o.fetched_at < now() - make_interval(hours => app.setting_int('offers_cache_ttl_hours', 6))
  from public.offers o
  where o.product_id = p_product_id and o.country = upper(coalesce(p_country, 'DE'))
  order by o.price_cents + o.shipping_cents, o.merchant;
$$;

-- Klick auf ein Angebot: zählt (ohne Personenbezug) und liefert den Link.
create or replace function public.open_offer(p_offer_id uuid, p_source text default 'app')
returns text
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_offer public.offers;
begin
  if p_source not in ('app', 'web') then
    raise exception 'source invalid' using errcode = '22023', hint = 'source';
  end if;
  select * into v_offer from public.offers where id = p_offer_id;
  if v_offer.id is null then
    -- Angebot wurde inzwischen ersetzt: die App lädt neu
    raise exception 'offer not found' using errcode = 'WL404';
  end if;
  insert into public.offer_clicks as c (product_id, merchant, country, source, clicks)
  values (v_offer.product_id, v_offer.merchant, v_offer.country, p_source, 1)
  on conflict (product_id, merchant, country, day, source) do update set clicks = c.clicks + 1;
  return coalesce(v_offer.affiliate_url, v_offer.url);
end;
$$;

-- -----------------------------------------------------------------------------
-- Web-Ansicht: günstigstes Angebot je Wunsch mitliefern (Händler + Angebots-ID
-- für open_offer). Sonst unverändert gegenüber Meilenstein 5.
-- -----------------------------------------------------------------------------
create or replace function public.get_shared_wishlist(p_token text)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_list    public.wishlists := app.shared_list(p_token);
  v_profile public.profiles;
  -- Angemeldeter Inhaber eines Hauptprofils öffnet den eigenen Link: kein Status
  v_hide    boolean;
begin
  if v_list.id is null then
    return null;
  end if;
  select * into v_profile from public.profiles where id = v_list.profile_id;
  v_hide := v_list.surprise_mode and auth.uid() is not null and app.is_profile_manager(v_profile.id);
  perform app.record_wishlist_view(v_profile.id);

  return jsonb_build_object(
    'wishlist', jsonb_build_object(
      'id', v_list.id,
      'title', v_list.title,
      'kind', v_list.kind,
      'occasion', v_list.occasion,
      'budget_cents', v_list.budget_cents,
      'expires_at', v_list.share_expires_at
    ),
    'profile', jsonb_build_object(
      'name', v_profile.name,
      'avatar_url', v_profile.avatar_url,
      'avatar_preset', v_profile.avatar_preset,
      'type', v_profile.type,
      'age_group', v_profile.age_group,
      'birth_day', v_profile.birth_day,
      'birth_month', v_profile.birth_month
    ),
    'items', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', wi.id,
        'priority', wi.priority,
        'note', wi.note,
        'occasion', wi.occasion,
        'price_from_cents', best.total_cents,
        'currency', coalesce(best.currency, 'EUR'),
        'best_offer', case when best.id is null then null else jsonb_build_object(
          'id', best.id, 'merchant', best.merchant, 'total_cents', best.total_cents) end,
        'product', jsonb_build_object(
          'id', pr.id, 'title', pr.title, 'brand', pr.brand, 'image_url', pr.image_url,
          'category_slug', pr.category_slug
        ),
        'status', case when v_hide then null when r.id is null then 'free' else 'reserved' end,
        'reserved_by_name', case when v_hide or r.id is null then null else app.reserver_name(r) end
      ) order by wi.sort_order, wi.created_at desc)
      from public.wishlist_items wi
      join public.products pr on pr.id = wi.product_id
      left join lateral (
        select o.id, o.merchant, o.currency::text as currency, o.price_cents + o.shipping_cents as total_cents
        from public.offers o
        where o.product_id = pr.id and o.country = 'DE'
        order by o.price_cents + o.shipping_cents, o.merchant
        limit 1
      ) best on true
      left join public.reservations r on r.wishlist_item_id = wi.id
      where wi.wishlist_id = v_list.id and wi.hidden = false
    ), '[]'::jsonb)
  );
end;
$$;

revoke execute on function public.request_offer_refresh(uuid, text) from public, anon;
revoke execute on function public.store_offers(uuid, text, text, jsonb, text) from public, anon, authenticated;
revoke execute on function public.get_offers(uuid, text) from public, anon;
revoke execute on function public.open_offer(uuid, text) from public;

grant execute on function public.request_offer_refresh(uuid, text) to authenticated;
grant execute on function public.store_offers(uuid, text, text, jsonb, text) to service_role;
grant execute on function public.get_offers(uuid, text) to authenticated;
grant execute on function public.open_offer(uuid, text) to anon, authenticated;
grant execute on function public.get_shared_wishlist(text) to anon, authenticated;

-- Seed-/Altdaten: Stand für vorhandene Angebote nachtragen.
insert into public.offer_fetches (product_id, country, status, started_at, finished_at, fetched_at)
select product_id, country, 'ok', max(fetched_at), max(fetched_at), max(fetched_at)
from public.offers group by product_id, country
on conflict do nothing;
