-- =============================================================================
-- Creator-Programm, Schritt 6: Affiliate-Links, Klick-Tracking, Creator-Provision
--
-- * Jeder Klick auf "Zum Shop" läuft über die Edge Function `shop-click`:
--   click_resolve (als Nutzer: prüft Sichtbarkeit, wählt den Link) ->
--   Affiliate-Umwandlung in der Edge Function (Klick-ID als SubID) ->
--   click_record (Service: speichert den Klick). Clients schreiben nie direkt.
-- * Ohne Einwilligung wird der Klick ohne Profil gespeichert.
-- * Täglicher Abgleich (`affiliate-sync`): Transaktionen des Netzwerks ->
--   SubID -> Klick -> Video -> Creator. Creator-Anteil (Standard 70 %) der
--   Netto-Provision. Bestätigter Kauf mit Profil -> Wunsch "besorgt".
-- * Amazon: nur Gesamtumsatz (vom Admin je Monat eingetragen), keine Zuordnung.
-- * Monatliche Auszahlung (`creator-payouts`): nur bestätigte Provision nach
--   Ablauf der Rückgabefrist, ab 25 €, per Stripe Connect (Express) –
--   dasselbe Auszahlungskonto wie für Geschenkgruppen.
-- =============================================================================

insert into public.app_settings (key, value) values
  ('affiliate_return_days', '30'::jsonb),        -- Rückgabefrist ab Kaufdatum
  ('creator_payout_min_cents', '2500'::jsonb),   -- Mindestbetrag je Auszahlung
  ('clicks_per_hour', '120'::jsonb)              -- Schutz vor Klick-Spam je Konto
on conflict (key) do nothing;

create type public.affiliate_network as enum ('skimlinks', 'sovrn', 'amazon', 'none', 'mock');
create type public.affiliate_tx_status as enum ('pending', 'confirmed', 'rejected');

-- ---------------------------------------------------------------------------
-- Klicks (id = SubID beim Netzwerk)
-- ---------------------------------------------------------------------------
create table public.clicks (
  id                 uuid primary key,
  created_at         timestamptz not null default now(),
  account_id         uuid references public.accounts (id) on delete set null,
  -- nur mit Einwilligung (Tracking); sonst null
  profile_id         uuid references public.profiles (id) on delete set null,
  video_id           uuid references public.videos (id) on delete set null,
  shop_link_id       uuid references public.shop_links (id) on delete set null,
  product_id         uuid references public.products (id) on delete set null,
  creator_profile_id uuid references public.profiles (id) on delete set null,
  kind               public.video_kind not null,
  network            public.affiliate_network not null,
  host               text not null,
  merchant           text,
  source             text not null default 'app' check (source in ('app', 'web')),
  target_url         text not null check (target_url ~ '^https?://')
);
create index clicks_created_idx on public.clicks (created_at);
create index clicks_video_idx on public.clicks (video_id, created_at);
create index clicks_creator_idx on public.clicks (creator_profile_id, created_at);
create index clicks_account_idx on public.clicks (account_id, created_at);
alter table public.clicks enable row level security;
revoke all on public.clicks from anon, authenticated;

-- ---------------------------------------------------------------------------
-- Auszahlungen an Creator (je Monat höchstens eine erfolgreiche)
-- ---------------------------------------------------------------------------
create table public.creator_payouts (
  id                 uuid primary key default gen_random_uuid(),
  creator_profile_id uuid not null references public.profiles (id) on delete cascade,
  month              date not null check (month = date_trunc('month', month)::date),
  amount_cents       integer not null check (amount_cents > 0),
  currency           char(3) not null default 'EUR',
  stripe_account_id  text not null,
  transfer_id        text unique,
  status             text not null default 'pending' check (status in ('pending', 'paid', 'failed')),
  error              text,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);
create unique index creator_payouts_one_per_month
  on public.creator_payouts (creator_profile_id, month) where status <> 'failed';
create trigger creator_payouts_updated_at before update on public.creator_payouts
  for each row execute function app.set_updated_at();
alter table public.creator_payouts enable row level security;
revoke all on public.creator_payouts from anon, authenticated;

-- ---------------------------------------------------------------------------
-- Transaktionen der Netzwerke (Provision netto, d. h. was Wishlo erhält)
-- ---------------------------------------------------------------------------
create table public.affiliate_transactions (
  id                 uuid primary key default gen_random_uuid(),
  network            public.affiliate_network not null,
  external_id        text not null,
  click_id           uuid references public.clicks (id) on delete set null,
  video_id           uuid references public.videos (id) on delete set null,
  creator_profile_id uuid references public.profiles (id) on delete set null,
  merchant           text,
  order_cents        integer check (order_cents >= 0),
  commission_cents   integer not null check (commission_cents >= 0),
  currency           char(3) not null default 'EUR',
  status             public.affiliate_tx_status not null,
  occurred_at        timestamptz not null,
  status_changed_at  timestamptz not null default now(),
  -- Anteil des Creators in Basispunkten (Stand beim ersten Eintrag)
  creator_bp         integer not null default 0 check (creator_bp between 0 and 10000),
  creator_cents      integer not null default 0 check (creator_cents >= 0),
  -- Ende der Rückgabefrist: ab dann auszahlbar (wenn bestätigt)
  payable_at         timestamptz not null,
  creator_payout_id  uuid references public.creator_payouts (id) on delete set null,
  wish_marked        boolean not null default false,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now(),
  unique (network, external_id)
);
create index affiliate_tx_creator_idx on public.affiliate_transactions (creator_profile_id, status);
create index affiliate_tx_video_idx on public.affiliate_transactions (video_id);
create index affiliate_tx_occurred_idx on public.affiliate_transactions (occurred_at);
create trigger affiliate_transactions_updated_at before update on public.affiliate_transactions
  for each row execute function app.set_updated_at();
alter table public.affiliate_transactions enable row level security;
revoke all on public.affiliate_transactions from anon, authenticated;

-- Amazon: nur Gesamtprovision je Monat (Amazon liefert keine SubIDs je Klick)
create table public.amazon_revenue (
  month            date primary key check (month = date_trunc('month', month)::date),
  commission_cents integer not null check (commission_cents >= 0),
  note             text check (char_length(note) <= 200),
  updated_by       uuid references public.accounts (id) on delete set null,
  updated_at       timestamptz not null default now()
);
alter table public.amazon_revenue enable row level security;
revoke all on public.amazon_revenue from anon, authenticated;

-- Protokoll der Abgleiche (Admin-Ansicht)
create table public.affiliate_sync_log (
  id          bigint generated always as identity primary key,
  network     public.affiliate_network not null,
  started_at  timestamptz not null default now(),
  duration_ms integer,
  fetched     integer not null default 0,
  stored      integer not null default 0,
  error       text
);
alter table public.affiliate_sync_log enable row level security;
revoke all on public.affiliate_sync_log from anon, authenticated;

-- ---------------------------------------------------------------------------
-- Klick: Ziel bestimmen (als angemeldeter Nutzer, nur lesend)
-- p_link_id allein genügt (Preisvergleich der Wunschliste); sonst wählt die
-- Funktion wie in Schritt 5: Wishlo -> niedrigster aktueller Preis, sonst
-- erster Link; gesponsert -> Creator-Link unverändert.
-- p_profile_id wird nur übernommen, wenn das Konto das Profil bedient.
-- ---------------------------------------------------------------------------
create or replace function public.click_resolve(
  p_video_id   uuid default null,
  p_link_id    uuid default null,
  p_profile_id uuid default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_video public.videos;
  v_link  public.shop_links;
begin
  if auth.uid() is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;
  if p_video_id is null and p_link_id is null then
    raise exception 'video or link required' using errcode = '22023', hint = 'video_id';
  end if;
  if p_link_id is not null then
    select * into v_link from public.shop_links where id = p_link_id;
    if v_link.id is null or (p_video_id is not null and v_link.video_id <> p_video_id) then
      raise exception 'link not found' using errcode = 'WL404';
    end if;
    select * into v_video from public.videos where id = v_link.video_id;
  else
    select * into v_video from public.videos where id = p_video_id;
  end if;
  if v_video.id is null or not app.can_view_video(v_video.id) then
    raise exception 'video not found' using errcode = 'WL404';
  end if;

  if v_link.id is null then
    if v_video.kind = 'wishlo' then
      select * into v_link from public.shop_links s
      where s.video_id = v_video.id
      order by app.current_price(s.fetch_status, s.availability, s.price_cents, s.currency, s.fetched_at)
                 asc nulls last,
               s.position
      limit 1;
    else
      select * into v_link from public.shop_links s
      where s.video_id = v_video.id order by s.position limit 1;
    end if;
  end if;
  if v_link.id is null then
    raise exception 'link not found' using errcode = 'WL404';
  end if;

  return jsonb_build_object(
    'account_id', auth.uid(),
    'profile_id', case when p_profile_id is not null and app.is_profile_manager(p_profile_id)
                       then p_profile_id end,
    'video_id', v_video.id,
    'link_id', v_link.id,
    'product_id', v_video.product_id,
    -- Provision nur für Creator (nicht für Wishlos eigene Videos)
    'creator_profile_id', (select c.profile_id from public.creators c
                           where c.profile_id = v_video.creator_profile_id),
    'kind', v_video.kind,
    'url', case when v_video.kind = 'sponsored' then v_link.original_url
                else coalesce(v_link.normalized_url, v_link.original_url) end,
    'host', v_link.host,
    'merchant', coalesce(v_link.merchant, v_link.host),
    'asin', v_link.asin
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Klick speichern (nur Service, aus der Edge Function)
-- ---------------------------------------------------------------------------
create or replace function public.click_record(
  p_click_id   uuid,
  p_resolved   jsonb,
  p_network    public.affiliate_network,
  p_target_url text,
  p_source     text default 'app'
)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_account uuid := (p_resolved ->> 'account_id')::uuid;
begin
  if v_account is not null and
     (select count(*) from public.clicks c
      where c.account_id = v_account and c.created_at > now() - interval '1 hour')
     >= app.setting_int('clicks_per_hour', 120) then
    raise exception 'too many clicks' using errcode = 'WL429';
  end if;
  insert into public.clicks (id, account_id, profile_id, video_id, shop_link_id, product_id,
                             creator_profile_id, kind, network, host, merchant, source, target_url)
  values (p_click_id, v_account, (p_resolved ->> 'profile_id')::uuid, (p_resolved ->> 'video_id')::uuid,
          (p_resolved ->> 'link_id')::uuid, (p_resolved ->> 'product_id')::uuid,
          (p_resolved ->> 'creator_profile_id')::uuid, (p_resolved ->> 'kind')::public.video_kind,
          p_network, p_resolved ->> 'host', p_resolved ->> 'merchant', p_source, p_target_url);
end;
$$;

-- ---------------------------------------------------------------------------
-- Transaktionen übernehmen (nur Service). p_rows: [{external_id, sub_id,
-- merchant, order_cents, commission_cents, currency, status, occurred_at}]
-- Idempotent: erneuter Abgleich aktualisiert Status und Beträge.
-- Bereits ausgezahlte Transaktionen bleiben unverändert.
-- ---------------------------------------------------------------------------
create or replace function public.affiliate_store_transactions(
  p_network public.affiliate_network,
  p_rows    jsonb
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  r          jsonb;
  v_click    public.clicks;
  v_sub      text;
  v_status   public.affiliate_tx_status;
  v_comm     int;
  v_bp       int;
  v_tx       public.affiliate_transactions;
  v_return   int := app.setting_int('affiliate_return_days', 30);
  v_stored   int := 0;
  v_marked   int := 0;
  v_skipped  int := 0;
begin
  if jsonb_typeof(p_rows) is distinct from 'array' then
    raise exception 'rows must be an array' using errcode = '22023', hint = 'rows';
  end if;
  for r in select * from jsonb_array_elements(p_rows) loop
    if coalesce(r ->> 'external_id', '') = '' or (r ->> 'occurred_at') is null then
      v_skipped := v_skipped + 1;
      continue;
    end if;
    v_status := (r ->> 'status')::public.affiliate_tx_status;
    v_comm := greatest(coalesce((r ->> 'commission_cents')::int, 0), 0);

    -- SubID -> Klick (Amazon: keine Zuordnung)
    v_click := null;
    v_sub := r ->> 'sub_id';
    if p_network <> 'amazon' and v_sub ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then
      select * into v_click from public.clicks where id = v_sub::uuid;
    end if;

    select * into v_tx from public.affiliate_transactions
    where network = p_network and external_id = r ->> 'external_id';

    if v_tx.id is not null and v_tx.creator_payout_id is not null then
      -- schon ausgezahlt: nicht mehr anfassen
      v_skipped := v_skipped + 1;
      continue;
    end if;

    v_bp := coalesce(v_tx.creator_bp,
                     (select c.commission_bp from public.creators c
                      where c.profile_id = v_click.creator_profile_id), 0);
    if v_click.creator_profile_id is null or v_click.kind = 'sponsored' then
      v_bp := 0;
    end if;

    insert into public.affiliate_transactions as t
      (network, external_id, click_id, video_id, creator_profile_id, merchant, order_cents,
       commission_cents, currency, status, occurred_at, creator_bp, creator_cents, payable_at)
    values (p_network, r ->> 'external_id', v_click.id, v_click.video_id,
            case when v_bp > 0 then v_click.creator_profile_id end,
            coalesce(r ->> 'merchant', v_click.merchant), (r ->> 'order_cents')::int, v_comm,
            upper(coalesce(r ->> 'currency', 'EUR')), v_status, (r ->> 'occurred_at')::timestamptz,
            v_bp,
            case when v_status = 'rejected' then 0 else (v_comm::bigint * v_bp / 10000)::int end,
            (r ->> 'occurred_at')::timestamptz + make_interval(days => v_return))
    on conflict (network, external_id) do update set
      commission_cents  = excluded.commission_cents,
      order_cents       = excluded.order_cents,
      currency          = excluded.currency,
      status_changed_at = case when t.status <> excluded.status then now() else t.status_changed_at end,
      status            = excluded.status,
      creator_cents     = case when excluded.status = 'rejected' then 0
                               else (excluded.commission_cents::bigint * t.creator_bp / 10000)::int end
    returning * into v_tx;
    v_stored := v_stored + 1;

    -- Bestätigter Kauf mit Profil (Einwilligung): Wunsch als "besorgt" markieren
    if v_tx.status = 'confirmed' and not v_tx.wish_marked and v_click.profile_id is not null
       and v_click.product_id is not null then
      begin
        insert into public.reactions (profile_id, product_id, type, video_id)
        values (v_click.profile_id, v_click.product_id, 'owned', v_click.video_id)
        on conflict do nothing;
        v_marked := v_marked + 1;
      exception when others then
        -- z. B. Produkt passt nicht (mehr) zum Profil: Kauf trotzdem speichern
        null;
      end;
      update public.affiliate_transactions set wish_marked = true where id = v_tx.id;
    end if;
  end loop;
  return jsonb_build_object('stored', v_stored, 'wishes_marked', v_marked, 'skipped', v_skipped);
end;
$$;

create or replace function public.affiliate_log_sync(
  p_network     public.affiliate_network,
  p_duration_ms integer,
  p_fetched     integer,
  p_stored      integer,
  p_error       text default null
)
returns void
language sql
volatile
security definer
set search_path = ''
as $$
  insert into public.affiliate_sync_log (network, duration_ms, fetched, stored, error)
  values (p_network, p_duration_ms, p_fetched, p_stored, left(p_error, 500));
  delete from public.affiliate_sync_log where started_at < now() - interval '90 days';
$$;

-- Nur für das Mock-Netzwerk (lokal): letzte Klicks auf Wishlo-Videos
create or replace function public.affiliate_mock_clicks(p_days integer default 60)
returns table (click_id uuid, created_at timestamptz, merchant text)
language sql
stable
security definer
set search_path = ''
as $$
  select c.id, c.created_at, c.merchant from public.clicks c
  where c.network = 'mock' and c.created_at > now() - make_interval(days => p_days)
  order by c.created_at;
$$;

-- ---------------------------------------------------------------------------
-- Monatliche Auszahlung (nur Service)
-- ---------------------------------------------------------------------------
-- Legt für jeden Creator mit verifiziertem Auszahlungskonto eine Auszahlung an,
-- wenn bestätigte, auszahlbare Provision >= Mindestbetrag. Liefert außerdem
-- noch offene (pending) Auszahlungen zum erneuten Versuch.
create or replace function public.creator_payout_prepare()
returns table (payout_id uuid, creator_profile_id uuid, amount_cents integer, currency char(3),
               stripe_account_id text)
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_month date := date_trunc('month', now() at time zone 'Europe/Berlin')::date;
  v_min   int := app.setting_int('creator_payout_min_cents', 2500);
  c       record;
  v_id    uuid;
begin
  for c in
    select t.creator_profile_id as profile_id, sum(t.creator_cents)::int as total, pa.stripe_account_id
    from public.affiliate_transactions t
    join public.profiles p on p.id = t.creator_profile_id
    join public.payout_accounts pa on pa.account_id = p.account_id and pa.status = 'verified'
    where t.status = 'confirmed' and t.payable_at <= now() and t.creator_payout_id is null
      and t.currency = 'EUR' and t.creator_cents > 0
      and not exists (select 1 from public.creator_payouts cp
                      where cp.creator_profile_id = t.creator_profile_id and cp.month = v_month
                        and cp.status <> 'failed')
    group by t.creator_profile_id, pa.stripe_account_id
    having sum(t.creator_cents) >= v_min
  loop
    insert into public.creator_payouts (creator_profile_id, month, amount_cents, stripe_account_id)
    values (c.profile_id, v_month, c.total, c.stripe_account_id)
    returning id into v_id;
    update public.affiliate_transactions t set creator_payout_id = v_id
    where t.creator_profile_id = c.profile_id and t.status = 'confirmed' and t.payable_at <= now()
      and t.creator_payout_id is null and t.currency = 'EUR' and t.creator_cents > 0;
  end loop;

  return query
  select cp.id, cp.creator_profile_id, cp.amount_cents, cp.currency, cp.stripe_account_id
  from public.creator_payouts cp
  where cp.status = 'pending' and cp.transfer_id is null
  order by cp.created_at;
end;
$$;

-- Ergebnis der Überweisung. Fehlgeschlagen: Transaktionen wieder frei für den nächsten Lauf.
create or replace function public.creator_payout_complete(
  p_payout_id   uuid,
  p_transfer_id text,
  p_ok          boolean,
  p_error       text default null
)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  if p_ok then
    update public.creator_payouts set status = 'paid', transfer_id = p_transfer_id, error = null
    where id = p_payout_id and status = 'pending';
  else
    update public.creator_payouts set status = 'failed', error = left(p_error, 500)
    where id = p_payout_id and status = 'pending';
    update public.affiliate_transactions set creator_payout_id = null where creator_payout_id = p_payout_id;
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Creator-Dashboard: nur eigene Zahlen
-- open      = vom Shop noch nicht bestätigt
-- confirmed = bestätigt (inkl. ausgezahlt); payable = bestätigt, Rückgabefrist
--             vorbei, noch nicht ausgezahlt; paid = ausgezahlt
-- ---------------------------------------------------------------------------
create or replace function public.get_creator_earnings()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_me      uuid := app.my_main_profile_id();
  v_creator public.creators;
begin
  select * into v_creator from public.creators where profile_id = v_me;
  if v_creator.profile_id is null then
    raise exception 'not a creator' using errcode = 'WL404';
  end if;
  return jsonb_build_object(
    'commission_bp', v_creator.commission_bp,
    'min_payout_cents', app.setting_int('creator_payout_min_cents', 2500),
    'return_days', app.setting_int('affiliate_return_days', 30),
    'payout_account', (select pa.status from public.payout_accounts pa
                       join public.profiles p on p.account_id = pa.account_id where p.id = v_me),
    'totals', (
      select jsonb_build_object(
        'clicks', (select count(*) from public.clicks c
                   join public.videos v on v.id = c.video_id where v.creator_profile_id = v_me),
        'purchases', count(*) filter (where t.status <> 'rejected'),
        'open_cents', coalesce(sum(t.creator_cents) filter (where t.status = 'pending'), 0),
        'confirmed_cents', coalesce(sum(t.creator_cents) filter (where t.status = 'confirmed'), 0),
        'payable_cents', coalesce(sum(t.creator_cents) filter (
            where t.status = 'confirmed' and t.payable_at <= now()
              and (t.creator_payout_id is null or exists (
                select 1 from public.creator_payouts cp where cp.id = t.creator_payout_id and cp.status = 'pending'))), 0),
        'paid_cents', coalesce(sum(t.creator_cents) filter (where exists (
            select 1 from public.creator_payouts cp where cp.id = t.creator_payout_id and cp.status = 'paid')), 0))
      from public.affiliate_transactions t where t.creator_profile_id = v_me),
    'videos', coalesce((
      select jsonb_agg(x order by x.published_at desc nulls last)
      from (
        select v.id as video_id, v.caption, v.kind, v.status, v.thumbnail_url, v.published_at,
               pr.title as product_title,
               (select count(*) from public.clicks c where c.video_id = v.id) as clicks,
               (select count(*) from public.affiliate_transactions t
                where t.video_id = v.id and t.creator_profile_id = v_me and t.status <> 'rejected') as purchases,
               (select coalesce(sum(t.creator_cents), 0) from public.affiliate_transactions t
                where t.video_id = v.id and t.creator_profile_id = v_me and t.status = 'pending') as open_cents,
               (select coalesce(sum(t.creator_cents), 0) from public.affiliate_transactions t
                where t.video_id = v.id and t.creator_profile_id = v_me and t.status = 'confirmed') as confirmed_cents
        from public.videos v
        left join public.products pr on pr.id = v.product_id
        where v.creator_profile_id = v_me and v.status <> 'removed'
        limit 200
      ) x), '[]'::jsonb),
    'payouts', coalesce((
      select jsonb_agg(jsonb_build_object('month', cp.month, 'amount_cents', cp.amount_cents,
                                          'status', cp.status) order by cp.month desc)
      from public.creator_payouts cp where cp.creator_profile_id = v_me), '[]'::jsonb)
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Admin: Einnahmen-Übersicht (ersetzt den Platzhalter aus Schritt 2)
-- ---------------------------------------------------------------------------
create or replace function public.admin_get_revenue(p_days integer default 30)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_days  int := least(greatest(coalesce(p_days, 30), 1), 366);
  v_since timestamptz := now() - make_interval(days => v_days);
begin
  perform app.require_admin();
  return jsonb_build_object(
    'days', v_days,
    'tracking_ready', true,
    'clicks', (select count(*) from public.clicks where created_at > v_since),
    'clicks_wishlo', (select count(*) from public.clicks where created_at > v_since and kind = 'wishlo'),
    'clicks_sponsored', (select count(*) from public.clicks where created_at > v_since and kind = 'sponsored'),
    'clicks_amazon', (select count(*) from public.clicks where created_at > v_since and network = 'amazon'),
    'purchases', (select count(*) from public.affiliate_transactions
                  where occurred_at > v_since and status <> 'rejected'),
    'commission_cents', (select coalesce(sum(commission_cents), 0) from public.affiliate_transactions
                         where occurred_at > v_since and status <> 'rejected'),
    'creator_share_cents', (select coalesce(sum(creator_cents), 0) from public.affiliate_transactions
                            where occurred_at > v_since and status <> 'rejected'),
    -- offene Creator-Auszahlungen: bestätigt, noch nicht ausgezahlt (gesamt)
    'open_payouts_cents', (select coalesce(sum(t.creator_cents), 0) from public.affiliate_transactions t
                           where t.status = 'confirmed' and (t.creator_payout_id is null or exists (
                             select 1 from public.creator_payouts cp
                             where cp.id = t.creator_payout_id and cp.status = 'pending'))),
    'amazon_cents', (select coalesce(sum(commission_cents), 0) from public.amazon_revenue
                     where month >= date_trunc('month', v_since)::date),
    'amazon_months', coalesce((select jsonb_agg(jsonb_build_object('month', month, 'commission_cents', commission_cents)
                                                order by month desc)
                               from (select * from public.amazon_revenue order by month desc limit 12) a), '[]'::jsonb),
    'last_sync', (select jsonb_build_object('network', network, 'at', started_at, 'stored', stored, 'error', error)
                  from public.affiliate_sync_log order by started_at desc limit 1)
  );
end;
$$;

-- Amazon-Gesamtprovision eines Monats eintragen (aus dem PartnerNet-Bericht)
create or replace function public.admin_set_amazon_revenue(
  p_month date,
  p_commission_cents integer,
  p_note text default null
)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  if p_commission_cents is null or p_commission_cents < 0 then
    raise exception 'amount invalid' using errcode = '22023', hint = 'commission_cents';
  end if;
  insert into public.amazon_revenue (month, commission_cents, note, updated_by)
  values (date_trunc('month', p_month)::date, p_commission_cents, nullif(btrim(p_note), ''), auth.uid())
  on conflict (month) do update set commission_cents = excluded.commission_cents, note = excluded.note,
    updated_by = excluded.updated_by, updated_at = now();
end;
$$;

-- ---------------------------------------------------------------------------
-- Alte Klickwege schließen: alles läuft über die Edge Function
-- ---------------------------------------------------------------------------
drop function public.open_shop_link(uuid, uuid, text);
revoke execute on function public.open_offer(uuid, text) from anon, authenticated;

-- ---------------------------------------------------------------------------
-- Rechte
-- ---------------------------------------------------------------------------
revoke all on function public.click_resolve(uuid, uuid, uuid) from public, anon;
revoke all on function public.click_record(uuid, jsonb, public.affiliate_network, text, text) from public, anon, authenticated;
revoke all on function public.affiliate_store_transactions(public.affiliate_network, jsonb) from public, anon, authenticated;
revoke all on function public.affiliate_log_sync(public.affiliate_network, integer, integer, integer, text) from public, anon, authenticated;
revoke all on function public.affiliate_mock_clicks(integer) from public, anon, authenticated;
revoke all on function public.creator_payout_prepare() from public, anon, authenticated;
revoke all on function public.creator_payout_complete(uuid, text, boolean, text) from public, anon, authenticated;
revoke all on function public.get_creator_earnings() from public, anon;
revoke all on function public.admin_set_amazon_revenue(date, integer, text) from public, anon;

grant execute on function public.click_resolve(uuid, uuid, uuid) to authenticated;
grant execute on function public.click_record(uuid, jsonb, public.affiliate_network, text, text) to service_role;
grant execute on function public.affiliate_store_transactions(public.affiliate_network, jsonb) to service_role;
grant execute on function public.affiliate_log_sync(public.affiliate_network, integer, integer, integer, text) to service_role;
grant execute on function public.affiliate_mock_clicks(integer) to service_role;
grant execute on function public.creator_payout_prepare() to service_role;
grant execute on function public.creator_payout_complete(uuid, text, boolean, text) to service_role;
grant execute on function public.get_creator_earnings() to authenticated;
grant execute on function public.admin_set_amazon_revenue(date, integer, text) to authenticated;

-- ---------------------------------------------------------------------------
-- Zeitpläne: Abgleich täglich, Auszahlung am 2. jedes Monats
-- ---------------------------------------------------------------------------
select cron.schedule('affiliate-sync', '17 4 * * *', 'select app.invoke_edge_function(''affiliate-sync'')');
select cron.schedule('creator-payouts', '41 7 2 * *', 'select app.invoke_edge_function(''creator-payouts'')');
