-- =============================================================================
-- Creator-Programm, Schritt 4: Preise aus den Shop-Links
--   - täglicher Abruf (Edge Function price-refresh, per pg_cron + pg_net)
--   - je Link höchstens ein Abruf pro Tag, Fehler im Protokoll price_fetch_log
--   - Fehlschlag oder nicht lieferbar: Preis wird ausgeblendet (nie ein alter Preis)
--   - Preisband (4 Stufen) je Video automatisch für den Budget-Filter
--   - idealo-Quelle entfällt: "offers" ist jetzt eine Sicht auf die aktuellen
--     Shop-Link-Preise, damit Wunschliste, Gruppen, Chat und Web unverändert lesen
-- Preise ohne Versand (die App zeigt "zzgl. Versand").
-- =============================================================================

insert into public.app_settings (key, value) values
  ('price_max_age_hours', '36'::jsonb),        -- älter: Preis wird nicht mehr gezeigt
  ('price_refresh_batch', '60'::jsonb),        -- Links je Lauf (Lauf alle 15 min nachts)
  ('price_fetch_log_days', '30'::jsonb)        -- Aufbewahrung des Abrufprotokolls
on conflict (key) do nothing;

-- ---------------------------------------------------------------------------
-- Preisband
-- ---------------------------------------------------------------------------
create type public.price_band as enum ('lt_25', 'r25_50', 'r50_100', 'gte_100');

create or replace function app.price_band_for(p_cents integer)
returns public.price_band
language sql
immutable
set search_path = ''
as $$
  select case
    when p_cents is null or p_cents < 0 then null
    when p_cents < 2500 then 'lt_25'
    when p_cents < 5000 then 'r25_50'
    when p_cents < 10000 then 'r50_100'
    else 'gte_100'
  end::public.price_band;
$$;

alter table public.videos add column price_band public.price_band;
create index videos_price_band_idx on public.videos (price_band) where status = 'live';

-- Heute in Deutschland (für "Preis von heute" und "einmal pro Tag")
create or replace function app.berlin_today()
returns date
language sql
stable
set search_path = ''
as $$ select (now() at time zone 'Europe/Berlin')::date $$;

-- ---------------------------------------------------------------------------
-- Shop-Links: Abrufstand
-- ---------------------------------------------------------------------------
alter table public.shop_links
  add column last_attempt_at timestamptz,
  add column failures integer not null default 0 check (failures >= 0);
update public.shop_links set last_attempt_at = fetched_at;
create index shop_links_url_idx on public.shop_links (normalized_url);

-- Aktueller Preis eines Links: nur bei erfolgreichem, nicht zu altem Abruf
create or replace function app.current_price(
  p_status public.link_fetch_status, p_availability public.link_availability,
  p_price integer, p_currency text, p_fetched_at timestamptz
)
returns integer
language sql
stable
set search_path = ''
as $$
  select case
    when p_status = 'ok' and p_availability <> 'out_of_stock' and p_price is not null and p_currency is not null
         and p_fetched_at > now() - make_interval(hours => app.setting_int('price_max_age_hours', 36))
    then p_price
  end;
$$;

-- Preisband eines Videos aus seinen Links (nur Wishlo-Videos)
create or replace function app.refresh_video_price_band(p_video_id uuid)
returns void
language sql
volatile
security definer
set search_path = ''
as $$
  update public.videos v set price_band = (
    select app.price_band_for(min(app.current_price(s.fetch_status, s.availability, s.price_cents,
                                                    s.currency, s.fetched_at)))
    from public.shop_links s where s.video_id = v.id and v.kind = 'wishlo'
  )
  where v.id = p_video_id;
$$;

create or replace function app.shop_links_price_band()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform app.refresh_video_price_band(coalesce(new.video_id, old.video_id));
  return null;
end;
$$;
create trigger shop_links_price_band
  after insert or update of price_cents, currency, availability, fetch_status, fetched_at or delete
  on public.shop_links
  for each row execute function app.shop_links_price_band();

-- ---------------------------------------------------------------------------
-- Abrufprotokoll (schonender Abruf, Fehlersuche). Nur Backend schreibt, Admin liest.
-- ---------------------------------------------------------------------------
create table public.price_fetch_log (
  id           bigint generated always as identity primary key,
  url          text not null,
  host         text not null,
  source       text not null check (source in ('page', 'amazon', 'mock')),
  started_at   timestamptz not null default now(),
  duration_ms  integer check (duration_ms >= 0),
  outcome      public.link_fetch_status not null,
  error        text,
  links        integer not null default 0
);
create index price_fetch_log_time_idx on public.price_fetch_log (started_at desc);
alter table public.price_fetch_log enable row level security;
create policy "admins read price log" on public.price_fetch_log
  for select to authenticated using (app.is_admin());
revoke all on public.price_fetch_log from anon, authenticated;
grant select on public.price_fetch_log to authenticated;

-- ---------------------------------------------------------------------------
-- Abruf (Service-Rolle): fällige Links holen und Ergebnis speichern
-- ---------------------------------------------------------------------------
-- Fällig: Links von Live-Wishlo-Videos, heute noch nicht versucht. Jede Adresse
-- nur einmal (auch wenn mehrere Videos sie nutzen). Markiert sie als versucht.
create or replace function public.price_refresh_claim(p_limit integer default null)
returns table (url text, host text, asin text)
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_limit int := least(greatest(coalesce(p_limit, app.setting_int('price_refresh_batch', 60)), 1), 500);
begin
  -- Protokoll klein halten
  delete from public.price_fetch_log
  where started_at < now() - make_interval(days => app.setting_int('price_fetch_log_days', 30));

  return query
  with due as (
    select s.normalized_url, min(s.host) as host, min(s.asin) as asin
    from public.shop_links s
    join public.videos v on v.id = s.video_id
    where v.status = 'live' and v.kind = 'wishlo'
      and (s.last_attempt_at is null
           or (s.last_attempt_at at time zone 'Europe/Berlin')::date < app.berlin_today())
    group by s.normalized_url
    order by min(s.last_attempt_at) nulls first, s.normalized_url
    limit v_limit
  ),
  marked as (
    update public.shop_links s set last_attempt_at = now()
    from due d
    where s.normalized_url = d.normalized_url
    returning s.normalized_url
  )
  select d.normalized_url, d.host, d.asin from due d;
end;
$$;

-- Nicht mehr geschaffte Links wieder freigeben (nächster Lauf nimmt sie)
create or replace function public.price_refresh_release(p_urls text[])
returns integer
language sql
volatile
security definer
set search_path = ''
as $$
  with r as (
    update public.shop_links set last_attempt_at = null
    where normalized_url = any (coalesce(p_urls, '{}')) returning 1
  )
  select count(*)::int from r;
$$;

-- Ergebnis eines Abrufs für alle Links mit dieser Adresse. Fehler oder nicht
-- lieferbar: Preis wird gelöscht, damit nie ein alter Preis erscheint.
create or replace function public.price_refresh_store(
  p_url          text,
  p_status       public.link_fetch_status,
  p_price_cents  integer default null,
  p_currency     text default null,
  p_availability public.link_availability default 'unknown',
  p_error        text default null,
  p_source       text default 'page',
  p_duration_ms  integer default null
)
returns integer
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_ok    boolean := p_status = 'ok' and p_price_cents is not null and p_price_cents >= 0
                     and p_currency ~ '^[A-Z]{3}$';
  v_count int;
  v_host  text;
begin
  if p_url is null then
    raise exception 'url required' using errcode = '22023', hint = 'url';
  end if;
  update public.shop_links s set
    price_cents     = case when v_ok then p_price_cents end,
    currency        = case when v_ok then p_currency end,
    availability    = coalesce(p_availability, 'unknown'),
    fetch_status    = case when v_ok then 'ok'
                           when p_status = 'unavailable' then 'unavailable'
                           else 'failed' end::public.link_fetch_status,
    fetch_error     = case when v_ok then null else left(coalesce(p_error, 'no_price'), 200) end,
    failures        = case when v_ok then 0 else s.failures + 1 end,
    fetched_at      = now(),
    last_attempt_at = now()
  from public.videos v
  where s.normalized_url = p_url and v.id = s.video_id and v.kind = 'wishlo';
  get diagnostics v_count = row_count;

  select host into v_host from public.shop_links where normalized_url = p_url limit 1;
  insert into public.price_fetch_log (url, host, source, duration_ms, outcome, error, links)
  values (p_url, coalesce(v_host, '-'),
          case when p_source in ('page', 'amazon', 'mock') then p_source else 'page' end,
          p_duration_ms,
          (case when v_ok then 'ok' when p_status = 'unavailable' then 'unavailable' else 'failed' end)::public.link_fetch_status,
          case when v_ok then null else left(coalesce(p_error, 'no_price'), 200) end,
          v_count);
  return v_count;
end;
$$;

revoke all on function public.price_refresh_claim(integer) from public, anon, authenticated;
revoke all on function public.price_refresh_release(text[]) from public, anon, authenticated;
revoke all on function public.price_refresh_store(text, public.link_fetch_status, integer, text,
  public.link_availability, text, text, integer) from public, anon, authenticated;
grant execute on function public.price_refresh_claim(integer) to service_role;
grant execute on function public.price_refresh_release(text[]) to service_role;
grant execute on function public.price_refresh_store(text, public.link_fetch_status, integer, text,
  public.link_availability, text, text, integer) to service_role;

-- ---------------------------------------------------------------------------
-- Zeitplan: nachts alle 15 Minuten (je Lauf ein Stapel; was heute schon
-- versucht wurde, bleibt bis morgen liegen). Ruft die Edge Function über
-- pg_net auf; Adresse und Secret liegen im Vault (siehe docs/TODO-keys.md).
-- ---------------------------------------------------------------------------
create or replace function app.invoke_edge_function(p_name text)
returns boolean
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_url    text;
  v_secret text;
begin
  if to_regnamespace('net') is null or to_regclass('vault.decrypted_secrets') is null then
    raise notice 'pg_net oder Vault fehlt – % wurde nicht aufgerufen', p_name;
    return false;
  end if;
  execute 'select decrypted_secret from vault.decrypted_secrets where name = $1' into v_url using 'project_url';
  execute 'select decrypted_secret from vault.decrypted_secrets where name = $1' into v_secret using 'cron_secret';
  if v_url is null or v_secret is null then
    raise notice 'project_url/cron_secret fehlen im Vault – % wurde nicht aufgerufen', p_name;
    return false;
  end if;
  execute 'select net.http_post(url := $1, headers := $2, body := $3, timeout_milliseconds := 150000)'
    using rtrim(v_url, '/') || '/functions/v1/' || p_name,
          jsonb_build_object('Authorization', 'Bearer ' || v_secret, 'Content-Type', 'application/json'),
          '{}'::jsonb;
  return true;
end;
$$;
revoke all on function app.invoke_edge_function(text) from public, anon, authenticated;

select cron.schedule('price-refresh', '*/15 1-5 * * *', 'select app.invoke_edge_function(''price-refresh'')');

-- ---------------------------------------------------------------------------
-- idealo entfällt: Zwischenspeicher und Abrufsteuerung weg; "offers" wird eine
-- Sicht auf die aktuellen Shop-Link-Preise (gleiche Spalten wie vorher).
-- ---------------------------------------------------------------------------
drop function public.request_offer_refresh(uuid, text);
drop function public.store_offers(uuid, text, text, jsonb, text);
drop table public.offer_refresh_requests;
drop table public.offer_fetches;
drop view public.product_best_prices;
drop table public.offers;

create view public.offers with (security_barrier = true) as
select distinct on (v.product_id, s.normalized_url)
  s.id,
  v.product_id,
  'DE'::char(2)                 as country,
  coalesce(s.merchant, s.host)  as merchant,
  s.price_cents,
  0                             as shipping_cents,
  s.currency,
  null::text                    as delivery_time,
  s.normalized_url              as url,
  null::text                    as affiliate_url,   -- Provisionslinks: Schritt 6
  s.fetched_at,
  'shop_link'::text             as source,
  s.video_id
from public.shop_links s
join public.videos v on v.id = s.video_id
where v.status = 'live' and v.kind = 'wishlo'
  and app.current_price(s.fetch_status, s.availability, s.price_cents, s.currency, s.fetched_at) is not null
order by v.product_id, s.normalized_url, s.fetched_at desc;
revoke all on public.offers from anon, authenticated;
grant select on public.offers to authenticated;

-- "Preis ab" je Produkt: niedrigster aktueller Preis der Links (ohne Versand)
create view public.product_best_prices
with (security_invoker = true) as
select distinct on (o.product_id, o.country)
  o.product_id,
  o.country,
  o.currency,
  o.price_cents as total_cents,
  o.merchant,
  o.fetched_at
from public.offers o
order by o.product_id, o.country, o.price_cents asc, o.fetched_at desc;
grant select on public.product_best_prices to authenticated;

-- Angebotsliste: "veraltet" heißt jetzt "nicht von heute" (die App zeigt "Stand: …")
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
  select o.id, o.merchant, o.price_cents, o.shipping_cents, o.price_cents,
         o.currency::text, o.delivery_time, o.fetched_at,
         (o.fetched_at at time zone 'Europe/Berlin')::date < app.berlin_today()
  from public.offers o
  where o.product_id = p_product_id and o.country = upper(coalesce(p_country, 'DE'))
  order by o.price_cents, o.merchant;
$$;

-- Preise je Video (für das Overlay in Schritt 5 und "Weitere Shops"):
-- alle Links in Reihenfolge, Preis nur wenn aktuell, mit Stand.
create or replace function public.get_video_prices(p_video_id uuid)
returns table (
  shop_link_id uuid,
  link_position smallint,
  merchant     text,
  title        text,
  price_cents  integer,
  currency     text,
  fetched_at   timestamptz,
  is_today     boolean,
  available    boolean
)
language sql
stable
security definer
set search_path = ''
as $$
  select s.id, s.position, coalesce(s.merchant, s.host), s.title,
         case when v.kind = 'wishlo' then p.price end,
         case when v.kind = 'wishlo' and p.price is not null then s.currency::text end,
         case when p.price is not null then s.fetched_at end,
         p.price is not null and (s.fetched_at at time zone 'Europe/Berlin')::date = app.berlin_today(),
         s.availability <> 'out_of_stock' and s.fetch_status <> 'unavailable'
  from public.shop_links s
  join public.videos v on v.id = s.video_id
  cross join lateral (
    select app.current_price(s.fetch_status, s.availability, s.price_cents, s.currency, s.fetched_at) as price
  ) p
  where s.video_id = p_video_id and app.can_view_video(v.id)
  order by s.position;
$$;
revoke all on function public.get_video_prices(uuid) from public, anon;
grant execute on function public.get_video_prices(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Feed: Preis aus den eigenen Links des Videos (mit Shop und Stand),
-- Preisband statt getaggter Preisspanne, Budget-Filter, Videoart für das Overlay
-- ---------------------------------------------------------------------------
drop function public.get_feed(uuid, text, int, uuid[], uuid);

create or replace function public.get_feed(
  p_profile_id uuid,
  p_tab        text default 'for_you',
  p_limit      int default 10,
  p_exclude    uuid[] default '{}',
  p_friend_id  uuid default null,
  p_budget     public.price_band[] default null
)
returns table (
  video_id              uuid,
  playback_id           text,
  thumbnail_url         text,
  duration_ms           integer,
  caption               text,
  overlay_text          text,
  is_ad                 boolean,
  category_slug         text,
  price_range           public.price_range,
  published_at          timestamptz,
  creator_profile_id    uuid,
  creator_name          text,
  creator_handle        text,
  creator_avatar_url    text,
  creator_avatar_preset text,
  product_id            uuid,
  product_title         text,
  product_brand         text,
  product_image_url     text,
  price_from_cents      integer,
  currency              text,
  like_count            integer,
  comment_count         integer,
  liked                 boolean,
  owned                 boolean,
  saved                 boolean,
  earmarked             boolean,
  friend_profile_id     uuid,
  friend_name           text,
  friend_activity       text,
  score                 double precision,
  price_band            public.price_band,
  price_merchant        text,
  price_fetched_at      timestamptz,
  price_is_today        boolean,
  kind                  public.video_kind,
  brand                 text,
  discount_code         text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  v_profile public.profiles;
  v_main    uuid := app.my_main_profile_id();
  w         jsonb := coalesce((select value from public.app_settings where key = 'feed_weights'), '{}');
  v_limit   int := least(greatest(coalesce(p_limit, 10), 1), 30);
begin
  if v_main is null or not app.is_profile_manager(p_profile_id) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if p_tab is null or p_tab not in ('for_you', 'friends') then
    raise exception 'unknown tab' using errcode = '22023', hint = 'tab';
  end if;
  if p_friend_id is not null and (p_tab <> 'friends' or not app.are_friends(v_main, p_friend_id)
                                  or not app.can_view_profile(p_friend_id)) then
    raise exception 'profile not found' using errcode = 'WL404';
  end if;
  select * into v_profile from public.profiles where id = p_profile_id;

  return query
  with cand as (
    select v.*
    from public.videos v
    where v.status = 'live'
      and v.creator_profile_id <> v_main
      and not (v.id = any (coalesce(p_exclude, '{}')))
      and not app.is_blocked_between(v_main, v.creator_profile_id)
      and (v_profile.type = 'main'
           or (v_profile.age_group is not null and v_profile.age_group = any (v.age_groups) and not v.is_ad))
      -- bei einem bestimmten Freund auch zeigen, was man selbst schon hat
      and (p_friend_id is not null or not exists (
        select 1 from public.reactions r
        where r.profile_id = p_profile_id and r.product_id = v.product_id
          and r.type in ('owned', 'not_interested')))
      and not exists (
        select 1 from public.reports rp
        where rp.reporter_profile_id = v_main and rp.target_type = 'video' and rp.target_id = v.id)
      -- Budget-Filter (Preisband aus den aktuellen Preisen der Links)
      and (p_budget is null or cardinality(p_budget) = 0 or v.price_band = any (p_budget))
  ),
  signals as (
    select coalesce(v.category_slug, pr.category_slug) as cat, v.price_band as pr_range,
           v.creator_profile_id as creator,
           case r.type when 'like' then 1.0 when 'owned' then 0.5 else -2.0 end as val
    from public.reactions r
    join public.products pr on pr.id = r.product_id
    left join public.videos v on v.id = r.video_id
    where r.profile_id = p_profile_id
    union all
    select v.category_slug, v.price_band, v.creator_profile_id, 1.0
    from public.saves s join public.videos v on v.id = s.video_id
    where s.profile_id = p_profile_id
    union all
    select v.category_slug, v.price_band, v.creator_profile_id, 1.0
    from public.video_shares sh join public.videos v on v.id = sh.video_id
    where sh.profile_id = p_profile_id
    union all
    select v.category_slug, v.price_band, v.creator_profile_id,
           0.5 * least(vv.watch_ms::float / greatest(coalesce(v.duration_ms, 30000), 1), 1.0)
    from public.video_views vv join public.videos v on v.id = vv.video_id
    where vv.profile_id = p_profile_id
  ),
  aff_cat as (
    select cat, greatest(least(sum(val), 5), -5) as a from signals where cat is not null group by cat
  ),
  aff_price as (
    select pr_range, greatest(least(sum(val), 5), -5) as a from signals where pr_range is not null group by pr_range
  ),
  aff_creator as (
    select creator, greatest(least(sum(val), 5), -5) as a from signals group by creator
  ),
  friends as (
    select f.id from (select app.friend_ids(v_main) as id) f
    where p_friend_id is null or f.id = p_friend_id
  ),
  for_you as (
    select c.id,
      (case when exists (select 1 from public.profile_interests pi
                         where pi.profile_id = p_profile_id and pi.category_slug = c.category_slug)
            then (w ->> 'interest')::float else 0 end)
      + coalesce((select a from aff_cat where cat = c.category_slug), 0) * (w ->> 'category_affinity')::float
      + coalesce((select a from aff_price where pr_range = c.price_band), 0) * (w ->> 'price_affinity')::float
      + coalesce((select a from aff_creator where creator = c.creator_profile_id), 0) * (w ->> 'creator_affinity')::float
      + case when c.creator_profile_id in (select id from friends) then (w ->> 'friend_creator')::float else 0 end
      + ln(1 + (select count(*) from public.reactions r
                where r.video_id = c.id and r.type = 'like'
                  and r.created_at > now() - interval '30 days'))
        * (w ->> 'popularity')::float
      + exp(- extract(epoch from (now() - coalesce(c.published_at, c.created_at))) / 86400.0
            / greatest((w ->> 'freshness_days')::float, 1))
        * (w ->> 'freshness')::float
      - case when exists (select 1 from public.video_views vv
                          where vv.profile_id = p_profile_id and vv.video_id = c.id)
               or exists (select 1 from public.reactions r
                          where r.profile_id = p_profile_id and r.product_id = c.product_id and r.type = 'like')
             then (w ->> 'seen_penalty')::float else 0 end
      as score,
      null::uuid as friend_id,
      null::text as activity
    from cand c
    where p_tab = 'for_you'
  ),
  friend_act as (
    select c.id, c.creator_profile_id as friend_id, coalesce(c.published_at, c.created_at) as at,
           'created'::text as activity
    from cand c join friends f on f.id = c.creator_profile_id
    where p_tab = 'friends'
    union all
    select c.id, r.profile_id, r.created_at, 'liked'
    from cand c
    join public.reactions r on r.video_id = c.id and r.type = 'like'
    join friends f on f.id = r.profile_id
    where p_tab = 'friends' and app.can_view_profile(r.profile_id)
    union all
    -- Bei einem bestimmten Freund: auch Wünsche, die er nicht über dieses
    -- Video geliked hat (neuestes Video zum Produkt)
    select x.id, x.profile_id, x.created_at, x.activity from (
      select distinct on (r.product_id) c.id, r.profile_id, r.created_at, 'liked'::text as activity
      from public.reactions r
      join cand c on c.product_id = r.product_id
      where p_tab = 'friends' and p_friend_id is not null
        and r.profile_id = p_friend_id and r.type = 'like'
      order by r.product_id, c.published_at desc nulls last
    ) x
  ),
  friends_tab as (
    select distinct on (fa.id) fa.id, extract(epoch from fa.at)::float as score, fa.friend_id, fa.activity
    from friend_act fa
    order by fa.id, fa.at desc
  ),
  picked as (
    select * from for_you
    union all
    select * from friends_tab
    order by score desc, id
    limit v_limit
  )
  select
    v.id, v.playback_id, v.thumbnail_url, v.duration_ms, v.caption, v.overlay_text, v.is_ad, v.category_slug,
    v.price_range, v.published_at,
    cp.id, cp.name, cp.handle::text, cp.avatar_url, cp.avatar_preset,
    pr.id, pr.title, pr.brand, pr.image_url,
    bp.total_cents, bp.currency::text,
    (select count(*) from public.reactions r where r.video_id = v.id and r.type = 'like')::int,
    (select count(*) from public.comments cm where cm.video_id = v.id and cm.status = 'visible')::int,
    exists (select 1 from public.reactions r
            where r.profile_id = p_profile_id and r.product_id = v.product_id and r.type = 'like'),
    exists (select 1 from public.reactions r
            where r.profile_id = p_profile_id and r.product_id = v.product_id and r.type = 'owned'),
    exists (select 1 from public.saves s where s.profile_id = p_profile_id and s.video_id = v.id),
    exists (select 1 from public.earmarks e where e.profile_id = v_main and e.product_id = v.product_id),
    fp.id, fp.name, p.activity,
    p.score,
    v.price_band, bp.merchant, bp.fetched_at,
    bp.fetched_at is not null and (bp.fetched_at at time zone 'Europe/Berlin')::date = app.berlin_today(),
    v.kind, v.brand, v.discount_code
  from picked p
  join public.videos v on v.id = p.id
  join public.profiles cp on cp.id = v.creator_profile_id
  join public.products pr on pr.id = v.product_id
  -- "ab": niedrigster aktueller Preis der eigenen Links (nur Wishlo-Videos)
  left join lateral (
    select x.price as total_cents, s.currency, coalesce(s.merchant, s.host) as merchant, s.fetched_at
    from public.shop_links s
    cross join lateral (
      select app.current_price(s.fetch_status, s.availability, s.price_cents, s.currency, s.fetched_at) as price
    ) x
    where s.video_id = v.id and v.kind = 'wishlo' and x.price is not null
    order by x.price, s.position
    limit 1
  ) bp on true
  left join public.profiles fp on fp.id = p.friend_id
  order by p.score desc, v.id;
end;
$$;

revoke all on function public.get_feed(uuid, text, int, uuid[], uuid, public.price_band[]) from public, anon;
grant execute on function public.get_feed(uuid, text, int, uuid[], uuid, public.price_band[]) to authenticated;
