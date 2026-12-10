-- =============================================================================
-- Meilenstein 7: Geschenkgruppen und Zahlung
--
-- Grundsätze
-- - Alles läuft über Funktionen; die App schreibt keine Gruppen-Tabellen direkt.
-- - Der Beschenkte (Inhaber eines Hauptprofils) sieht nie etwas davon (RLS +
--   app.can_read_group); Eltern eines Kindes sehen und koordinieren Gruppen
--   für ihr Kind.
-- - Beträge in Cent. Gebühren und Auszahlungskosten kommen aus
--   payment_fee_config / payout_fee_config, nicht aus dem Code.
-- - Zahlungsstatus setzt nur das Backend (Stripe-Webhook, idempotent über
--   stripe_events).
-- =============================================================================

insert into public.app_settings (key, value) values
  ('gift_groups_per_day', '10'::jsonb),
  ('gift_group_max_members', '50'::jsonb),
  ('gift_group_max_gift_cents', '500000'::jsonb),
  ('gift_group_default_deadline_days', '14'::jsonb),
  ('gift_group_max_deadline_days', '365'::jsonb),
  ('guest_joins_per_hour', '20'::jsonb),
  ('reminder_after_join_days', '2'::jsonb),
  ('reminder_before_deadline_days', '1'::jsonb),
  ('nudge_cooldown_hours', '12'::jsonb),
  ('checkout_session_minutes', '60'::jsonb)
on conflict (key) do update set value = excluded.value;
-- Ersetzt durch die beiden reminder_* Einstellungen
delete from public.app_settings where key = 'gift_group_reminder_days';

-- ---------------------------------------------------------------------------
-- Schema
-- ---------------------------------------------------------------------------
alter table public.gift_groups
  add column invite_token    text unique check (char_length(invite_token) >= 32),
  add column collected_cents integer not null default 0 check (collected_cents >= 0),
  add column keep_buffer     boolean,
  add column funded_at       timestamptz,
  add column paid_out_at     timestamptz,
  add column closed_at       timestamptz,
  add column closed_reason   text check (closed_reason in ('goal_missed', 'cancelled')),
  add column receipt_path    text,
  add column created_by      uuid references public.profiles (id) on delete set null;

alter table public.group_members
  add column guest_secret_hash text,
  add column last_nudged_at    timestamptz;

alter table public.payments
  add column payment_intent text,
  add column processing     boolean not null default false,
  add column refunded_cents integer not null default 0 check (refunded_cents >= 0),
  add column expires_at     timestamptz;
create index payments_member_idx on public.payments (member_id);

-- Wunsch mit Gruppe: die Gruppe "reserviert" den Eintrag (Status "Gruppe sammelt")
alter table public.reservations
  add column gift_group_id uuid unique references public.gift_groups (id) on delete cascade;

-- Stripe-Connect-Konto (Express) je Konto; KYC-Status kommt per Webhook.
create table public.payout_accounts (
  account_id        uuid primary key references public.accounts (id) on delete cascade,
  stripe_account_id text not null unique,
  status            text not null default 'pending' check (status in ('pending', 'verified', 'restricted')),
  created_at        timestamptz not null default now(),
  updated_at        timestamptz not null default now()
);
create trigger payout_accounts_updated_at before update on public.payout_accounts
  for each row execute function app.set_updated_at();

create table public.payouts (
  id                   uuid primary key default gen_random_uuid(),
  group_id             uuid not null references public.gift_groups (id) on delete cascade,
  organizer_profile_id uuid not null references public.profiles (id),
  amount_cents         integer not null check (amount_cents > 0),
  fee_cents            integer not null check (fee_cents >= 0),
  currency             char(3) not null default 'EUR',
  stripe_account_id    text not null,
  provider_ref         text unique,
  status               text not null default 'pending' check (status in ('pending', 'paid', 'failed')),
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now()
);
create unique index payouts_one_per_group on public.payouts (group_id) where status <> 'failed';
create trigger payouts_updated_at before update on public.payouts
  for each row execute function app.set_updated_at();

create table public.refunds (
  id           uuid primary key default gen_random_uuid(),
  payment_id   uuid not null references public.payments (id) on delete cascade,
  group_id     uuid not null references public.gift_groups (id) on delete cascade,
  amount_cents integer not null check (amount_cents > 0),
  reason       text not null check (reason in ('surplus', 'goal_missed', 'cancelled', 'late_payment')),
  provider_ref text unique,
  status       text not null default 'pending' check (status in ('pending', 'succeeded', 'failed')),
  attempts     integer not null default 0,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);
create index refunds_pending_idx on public.refunds (created_at) where status = 'pending';
create index refunds_group_idx on public.refunds (group_id);
create trigger refunds_updated_at before update on public.refunds
  for each row execute function app.set_updated_at();

-- Idempotenz: jedes Stripe-Ereignis genau einmal
create table public.stripe_events (
  id           text primary key,
  type         text not null,
  outcome      text not null,
  received_at  timestamptz not null default now()
);

-- In-App-Hinweise (Push kommt in M8). Nie an die Empfängerseite.
create table public.notifications (
  id         uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles (id) on delete cascade,
  kind       text not null,
  group_id   uuid references public.gift_groups (id) on delete cascade,
  data       jsonb not null default '{}'::jsonb,
  dedupe_key text unique,
  created_at timestamptz not null default now(),
  read_at    timestamptz
);
create index notifications_profile_idx on public.notifications (profile_id, created_at desc);

alter table public.payout_accounts enable row level security;
alter table public.payouts enable row level security;
alter table public.refunds enable row level security;
alter table public.stripe_events enable row level security;
alter table public.notifications enable row level security;

create policy "own payout account" on public.payout_accounts
  for select to authenticated using (account_id = auth.uid());
create policy "payouts visible to group" on public.payouts
  for select to authenticated using (app.can_read_group(group_id));
create policy "refunds visible to group" on public.refunds
  for select to authenticated using (app.can_read_group(group_id));
create policy "own notifications" on public.notifications
  for select to authenticated using (app.is_my_main_profile(profile_id));
revoke all on public.stripe_events from anon, authenticated;
revoke insert, update, delete on public.payout_accounts, public.payouts, public.refunds, public.notifications
  from anon, authenticated;

-- Gruppen und Mitglieder schreibt die App nicht mehr direkt (nur über Funktionen).
drop policy if exists "start gift group" on public.gift_groups;
drop policy if exists "organizer edits gift group" on public.gift_groups;
drop policy if exists "organizer adds members" on public.group_members;
drop policy if exists "organizer edits members" on public.group_members;
drop policy if exists "organizer removes or member leaves" on public.group_members;
revoke insert, update, delete on public.gift_groups, public.group_members, public.payments
  from anon, authenticated;
-- E-Mail und Geheimnis der Gäste nie direkt lesbar (nur ausgewählte Spalten)
revoke select on public.group_members from anon, authenticated;
grant select (id, group_id, profile_id, guest_name, role, share_cents, paid_at, joined_at)
  on public.group_members to authenticated;
-- Einladungslink nur über get_gift_group (Mitglieder), nicht für Eltern ohne Mitgliedschaft
revoke select on public.gift_groups from anon, authenticated;
grant select (id, recipient_profile_id, organizer_profile_id, product_id, wishlist_item_id, title, currency,
              gift_cents, buffer_cents, payout_fee_cents, target_cents, split_mode, deadline, status,
              created_at, updated_at, collected_cents, keep_buffer, funded_at, paid_out_at, closed_at,
              closed_reason, receipt_path)
  on public.gift_groups to authenticated;

-- Realtime: Fortschritt und Zahlungsliste live (RLS gilt auch hier)
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime add table public.gift_groups, public.payments;
  end if;
end;
$$;

-- Belege: privater Bucket, Ordner = Gruppen-ID
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('receipts', 'receipts', false, 10485760, array['image/jpeg', 'image/png', 'image/heic', 'image/webp', 'application/pdf'])
on conflict (id) do nothing;

-- ---------------------------------------------------------------------------
-- Geld (Cent)
-- ---------------------------------------------------------------------------

-- Auszahlungskosten für einen Topf: aktives Konto im Monat + Prozent + fest.
create or replace function app.payout_fee_cents(p_pot_cents integer, p_currency text default 'EUR')
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select c.active_account_month_cents + c.fixed_cents
         + ceil(greatest(p_pot_cents, 0)::numeric * c.percent_bp / 10000)::integer
  from public.payout_fee_config c where c.currency = upper(p_currency);
$$;

-- Zielbetrag so, dass nach Abzug der Auszahlungskosten Geschenk + Puffer übrig
-- bleiben. Die Kosten hängen vom Topf ab -> Fixpunkt (konvergiert in 2–3 Schritten).
create or replace function app.target_for(p_base_cents integer, p_currency text default 'EUR',
                                          out target_cents integer, out fee_cents integer)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_next integer;
begin
  fee_cents := 0;
  for i in 1..20 loop
    v_next := app.payout_fee_cents(p_base_cents + fee_cents, p_currency);
    if v_next is null then
      raise exception 'no payout fee config for %', p_currency using errcode = '22023', hint = 'currency';
    end if;
    exit when v_next = fee_cents;
    fee_cents := v_next;
  end loop;
  target_cents := p_base_cents + fee_cents;
end;
$$;

-- Servicegebühr = Stripe-Gebühr der Zahlungsart auf den Gesamtbetrag (Anteil +
-- Gebühr), damit nach Stripe genau der Anteil im Topf landet. Aufgerundet.
create or replace function app.service_fee_cents(p_share_cents integer, p_method public.payment_method,
                                                 p_currency text default 'EUR')
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_cfg  public.payment_fee_config;
  v_fee  integer := 0;
  v_next integer;
begin
  select * into v_cfg from public.payment_fee_config
  where currency = upper(p_currency) and method = p_method and enabled;
  if not found then
    return null;
  end if;
  for i in 1..20 loop
    v_next := v_cfg.fixed_cents + ceil((p_share_cents + v_fee)::numeric * v_cfg.percent_bp / 10000)::integer;
    exit when v_next = v_fee;
    v_fee := v_next;
  end loop;
  return v_fee;
end;
$$;

-- Gleichmäßig verteilen: wer gezahlt hat (oder dessen Lastschrift läuft),
-- behält seinen Betrag; der Rest wird auf die übrigen verteilt, Restcents an
-- die zuerst Beigetretenen. Summe = Zielbetrag (oder mehr, wenn schon mehr da ist).
create or replace function app.rebalance_shares(p_group_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_group  public.gift_groups;
  v_locked integer;
  v_rest   integer;
  v_n      integer;
begin
  select * into v_group from public.gift_groups where id = p_group_id for update;
  if v_group.target_cents is null then
    update public.group_members set share_cents = null
    where group_id = p_group_id and not app.member_locked(id);
    return;
  end if;
  if v_group.split_mode = 'custom' then
    return;
  end if;
  select coalesce(sum(share_cents), 0) into v_locked
  from public.group_members where group_id = p_group_id and app.member_locked(id);
  v_rest := greatest(v_group.target_cents - v_locked, 0);
  select count(*) into v_n
  from public.group_members where group_id = p_group_id and not app.member_locked(id);
  if v_n = 0 then
    return;
  end if;
  update public.group_members gm set share_cents = s.share
  from (
    select id, v_rest / v_n + case when row_number() over (order by joined_at, id) <= v_rest % v_n then 1 else 0 end as share
    from public.group_members
    where group_id = p_group_id and not app.member_locked(id)
  ) s
  where gm.id = s.id;
end;
$$;

-- Gezahlt oder Zahlung in Bearbeitung (SEPA): Anteil steht fest.
create or replace function app.member_locked(p_member_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.payments p
    where p.member_id = p_member_id
      and (p.status = 'succeeded' or (p.status = 'pending' and p.processing))
  );
$$;

-- Anteiliges Aufteilen eines Betrags auf Zahlungen (größte Reste), Summe exakt.
create or replace function app.split_proportional(p_amount integer, p_weights integer[])
returns integer[]
language plpgsql
immutable
set search_path = ''
as $$
declare
  v_total  bigint := 0;
  v_out    integer[] := '{}';
  v_rem    numeric[] := '{}';
  v_given  integer := 0;
  v_idx    integer;
  v_best   integer;
begin
  for i in 1..coalesce(array_length(p_weights, 1), 0) loop
    v_total := v_total + p_weights[i];
  end loop;
  if v_total = 0 or p_amount <= 0 then
    return array_fill(0, array[coalesce(array_length(p_weights, 1), 0)]);
  end if;
  for i in 1..array_length(p_weights, 1) loop
    v_out := v_out || floor(p_amount::numeric * p_weights[i] / v_total)::integer;
    v_rem := v_rem || (p_amount::numeric * p_weights[i] / v_total - floor(p_amount::numeric * p_weights[i] / v_total));
    v_given := v_given + v_out[i];
  end loop;
  -- Restcents an die größten Reste (bei Gleichstand: frühere Position)
  while v_given < p_amount loop
    v_best := 1;
    for v_idx in 2..array_length(v_rem, 1) loop
      if v_rem[v_idx] > v_rem[v_best] then
        v_best := v_idx;
      end if;
    end loop;
    v_out[v_best] := v_out[v_best] + 1;
    v_rem[v_best] := -1;
    v_given := v_given + 1;
  end loop;
  return v_out;
end;
$$;

-- ---------------------------------------------------------------------------
-- Zugriff
-- ---------------------------------------------------------------------------

-- Gruppe für die Empfängerseite unsichtbar; WL404 für alles andere ebenso.
create or replace function app.require_group(p_group_id uuid, p_organizer boolean default false)
returns public.gift_groups
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_group public.gift_groups;
begin
  if app.my_main_profile_id() is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  select * into v_group from public.gift_groups where id = p_group_id;
  if not found or not app.can_read_group(p_group_id) then
    raise exception 'group not found' using errcode = 'WL404';
  end if;
  if p_organizer and v_group.organizer_profile_id is distinct from app.my_main_profile_id() then
    raise exception 'only the organizer can do this' using errcode = 'insufficient_privilege';
  end if;
  return v_group;
end;
$$;

create or replace function app.notify(p_profile_id uuid, p_kind text, p_group_id uuid,
                                      p_data jsonb default '{}'::jsonb, p_dedupe text default null)
returns void
language sql
volatile
security definer
set search_path = ''
as $$
  -- Sicherheitsnetz: nie an die Empfängerseite (Inhaber des beschenkten Hauptprofils)
  insert into public.notifications (profile_id, kind, group_id, data, dedupe_key)
  select p_profile_id, p_kind, p_group_id, p_data, p_dedupe
  where not exists (
    select 1 from public.gift_groups g
    join public.profiles rp on rp.id = g.recipient_profile_id
    join public.profiles np on np.id = p_profile_id
    where g.id = p_group_id and rp.type = 'main' and rp.account_id = np.account_id
  )
  on conflict (dedupe_key) do nothing;
$$;

create or replace function app.try_uuid(p_text text)
returns uuid
language plpgsql
immutable
set search_path = ''
as $$
begin
  return p_text::uuid;
exception when others then
  return null;
end;
$$;

create or replace function app.random_token()
returns text
language sql
volatile
set search_path = ''
as $$
  select translate(encode(extensions.gen_random_bytes(24), 'base64'), '+/=', '-_');
$$;

-- Status prüfen, wenn sich Topf oder Ziel ändern.
create or replace function app.check_funded(p_group_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_group public.gift_groups;
begin
  select * into v_group from public.gift_groups where id = p_group_id for update;
  if v_group.status = 'open' and v_group.target_cents is not null
     and v_group.collected_cents >= v_group.target_cents then
    update public.gift_groups set status = 'funded', funded_at = now() where id = p_group_id;
    perform app.notify(v_group.organizer_profile_id, 'group_funded', p_group_id,
                       jsonb_build_object('title', v_group.title), 'funded:' || p_group_id);
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Ziel vorrechnen (für die Anzeige vor dem Start / beim Ändern)
-- ---------------------------------------------------------------------------
create or replace function public.quote_gift_group(
  p_gift_cents   integer,
  p_buffer_cents integer default 0,
  p_members      integer default 1,
  p_currency     text default 'EUR'
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_t   record;
  v_per integer;
begin
  if p_gift_cents is null or p_gift_cents <= 0
     or p_gift_cents > app.setting_int('gift_group_max_gift_cents', 500000) then
    raise exception 'invalid gift amount' using errcode = '22023', hint = 'gift';
  end if;
  if coalesce(p_buffer_cents, 0) < 0 or p_buffer_cents > p_gift_cents then
    raise exception 'invalid buffer' using errcode = '22023', hint = 'buffer';
  end if;
  select * into v_t from app.target_for(p_gift_cents + coalesce(p_buffer_cents, 0), p_currency);
  v_per := ceil(v_t.target_cents::numeric / greatest(coalesce(p_members, 1), 1))::integer;
  return jsonb_build_object(
    'gift_cents', p_gift_cents,
    'buffer_cents', coalesce(p_buffer_cents, 0),
    'payout_fee_cents', v_t.fee_cents,
    'target_cents', v_t.target_cents,
    'members', greatest(coalesce(p_members, 1), 1),
    'per_member_cents', v_per,
    'currency', upper(p_currency)
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Gruppe starten
-- ---------------------------------------------------------------------------
create or replace function public.start_gift_group(
  p_recipient_profile_id uuid default null,
  p_item_id              uuid default null,
  p_share_token          text default null,
  p_title                text default null,
  p_gift_cents           integer default null,
  p_buffer_cents         integer default 0,
  p_deadline             timestamptz default null,
  p_split_mode           public.split_mode default 'equal'
)
returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me        uuid := app.my_main_profile_id();
  v_recipient public.profiles;
  v_item      public.wishlist_items;
  v_list      public.wishlists;
  v_product   uuid;
  v_gift      integer := p_gift_cents;
  v_deadline  timestamptz := coalesce(p_deadline, now() + make_interval(days => app.setting_int('gift_group_default_deadline_days', 14)));
  v_t         record;
  v_group     uuid;
  v_res       public.reservations;
begin
  if v_me is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;

  if p_item_id is not null then
    select * into v_item from public.wishlist_items where id = p_item_id and not hidden;
    select * into v_list from public.wishlists where id = v_item.wishlist_id;
    if v_item.id is null
       or not (
         (p_share_token is not null and (app.shared_list(p_share_token)).id = v_list.id)
         or app.can_view_wishlist(v_list.id)
       ) then
      raise exception 'item not found' using errcode = 'WL404';
    end if;
    v_product := v_item.product_id;
    select * into v_recipient from public.profiles where id = v_list.profile_id;
  else
    select * into v_recipient from public.profiles where id = p_recipient_profile_id;
    if v_recipient.id is null or not app.can_view_profile(v_recipient.id) then
      raise exception 'profile not found' using errcode = 'WL404';
    end if;
  end if;

  -- niemand für sich selbst; Kinder: Eltern und Link-Inhaber dürfen
  if v_recipient.type = 'main' and v_recipient.account_id = auth.uid() then
    raise exception 'no gift group for yourself' using errcode = 'insufficient_privilege';
  end if;

  if (select count(*) from public.gift_groups g
      where g.created_by = v_me and g.created_at > now() - interval '1 day')
     >= app.setting_int('gift_groups_per_day', 10) then
    raise exception 'too many groups' using errcode = 'WL429';
  end if;

  if v_gift is null and v_product is not null then
    select bp.total_cents into v_gift from public.product_best_prices bp
    where bp.product_id = v_product and bp.country = 'DE';
  end if;
  if v_gift is null or v_gift <= 0 or v_gift > app.setting_int('gift_group_max_gift_cents', 500000) then
    raise exception 'invalid gift amount' using errcode = '22023', hint = 'gift';
  end if;
  if coalesce(p_buffer_cents, 0) < 0 or p_buffer_cents > v_gift then
    raise exception 'invalid buffer' using errcode = '22023', hint = 'buffer';
  end if;
  if v_deadline < now() + interval '1 hour'
     or v_deadline > now() + make_interval(days => app.setting_int('gift_group_max_deadline_days', 365)) then
    raise exception 'invalid deadline' using errcode = '22023', hint = 'deadline';
  end if;
  if p_title is not null and char_length(btrim(p_title)) not between 1 and 80 then
    raise exception 'invalid title' using errcode = '22023', hint = 'title';
  end if;

  select * into v_t from app.target_for(v_gift + coalesce(p_buffer_cents, 0), 'EUR');

  insert into public.gift_groups (recipient_profile_id, organizer_profile_id, product_id, wishlist_item_id,
                                  title, gift_cents, buffer_cents, payout_fee_cents, target_cents,
                                  split_mode, deadline, invite_token, created_by)
  values (v_recipient.id, v_me, v_product, v_item.id, nullif(btrim(p_title), ''), v_gift,
          coalesce(p_buffer_cents, 0), v_t.fee_cents, v_t.target_cents, coalesce(p_split_mode, 'equal'),
          v_deadline, app.random_token(), v_me)
  returning id into v_group;

  -- Der Wunsch gilt ab jetzt als "Gruppe sammelt"
  if v_item.id is not null then
    select * into v_res from public.reservations where wishlist_item_id = v_item.id for update;
    if v_res.id is null then
      insert into public.reservations (wishlist_item_id, reserved_by_profile_id, gift_group_id)
      values (v_item.id, v_me, v_group);
    elsif v_res.reserved_by_profile_id = v_me and v_res.gift_group_id is null then
      update public.reservations set gift_group_id = v_group where id = v_res.id;
    else
      raise exception 'already reserved' using errcode = 'WL409';
    end if;
  end if;

  perform app.rebalance_shares(v_group);
  return v_group;
end;
$$;

-- ---------------------------------------------------------------------------
-- Lesen
-- ---------------------------------------------------------------------------
create or replace function app.group_summary(g public.gift_groups)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', g.id,
    'title', g.title,
    'status', g.status,
    'currency', g.currency,
    'gift_cents', g.gift_cents,
    'buffer_cents', g.buffer_cents,
    'payout_fee_cents', g.payout_fee_cents,
    'target_cents', g.target_cents,
    'collected_cents', g.collected_cents,
    'split_mode', g.split_mode,
    'deadline', g.deadline,
    'created_at', g.created_at,
    'closed_reason', g.closed_reason,
    'recipient', jsonb_build_object('id', rp.id, 'name', rp.name, 'type', rp.type,
                                    'avatar_url', rp.avatar_url, 'avatar_preset', rp.avatar_preset),
    'product', case when pr.id is null then null else jsonb_build_object(
      'id', pr.id, 'title', pr.title, 'brand', pr.brand, 'image_url', pr.image_url) end,
    'organizer_name', op.name,
    'members_count', (select count(*) from public.group_members gm where gm.group_id = g.id)
  )
  from public.profiles rp
  join public.profiles op on op.id = g.organizer_profile_id
  left join public.products pr on pr.id = g.product_id
  where rp.id = g.recipient_profile_id;
$$;

-- Meine Gruppen (als Mitglied oder als Elternteil des beschenkten Kindes)
create or replace function public.get_gift_groups()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_me uuid := app.my_main_profile_id();
begin
  if v_me is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  return coalesce((
    select jsonb_agg(app.group_summary(g) || jsonb_build_object(
             'role', gm.role,
             'is_member', gm.id is not null,
             'my_share_cents', gm.share_cents,
             'my_paid', gm.paid_at is not null)
           order by (g.status in ('open', 'funded')) desc, g.deadline nulls last, g.created_at desc)
    from public.gift_groups g
    left join public.group_members gm on gm.group_id = g.id and gm.profile_id = v_me
    where app.can_read_group(g.id)
  ), '[]'::jsonb);
end;
$$;

create or replace function public.get_gift_group(p_group_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_me      uuid := app.my_main_profile_id();
  v_group   public.gift_groups := app.require_group(p_group_id);
  v_mine    public.group_members;
  v_account public.payout_accounts;
  v_payout  public.payouts;
begin
  select * into v_mine from public.group_members where group_id = p_group_id and profile_id = v_me;
  select * into v_account from public.payout_accounts where account_id = auth.uid();
  select * into v_payout from public.payouts where group_id = p_group_id and status <> 'failed';
  return app.group_summary(v_group) || jsonb_build_object(
    'is_member', v_mine.id is not null,
    'is_organizer', v_group.organizer_profile_id = v_me,
    'my_member_id', v_mine.id,
    'my_share_cents', v_mine.share_cents,
    'my_paid', v_mine.paid_at is not null,
    'my_processing', v_mine.id is not null and app.member_locked(v_mine.id) and v_mine.paid_at is null,
    'invite_token', case when v_mine.id is not null then v_group.invite_token end,
    'keep_buffer', v_group.keep_buffer,
    'has_receipt', v_group.receipt_path is not null,
    'receipt_path', v_group.receipt_path,
    'payout_account', case when v_group.organizer_profile_id = v_me
                           then coalesce(v_account.status, 'none') end,
    'payout', case when v_payout.id is null then null else jsonb_build_object(
      'amount_cents', v_payout.amount_cents, 'status', v_payout.status, 'created_at', v_payout.created_at) end,
    'my_refunded_cents', coalesce((
      select sum(r.amount_cents) from public.refunds r
      join public.payments p on p.id = r.payment_id
      where p.member_id = v_mine.id and r.status <> 'failed'), 0),
    'methods', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'method', c.method,
               'fee_cents', case when v_mine.share_cents > 0
                                 then app.service_fee_cents(v_mine.share_cents, c.method, v_group.currency) end)
             order by c.method), '[]'::jsonb)
      from public.payment_fee_config c
      where c.currency = v_group.currency and c.enabled and c.method in ('card', 'sepa_debit')),
    'members', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', gm.id,
               'profile_id', gm.profile_id,
               'name', coalesce(p.name, gm.guest_name),
               'avatar_url', p.avatar_url,
               'avatar_preset', p.avatar_preset,
               'is_guest', gm.profile_id is null,
               'is_me', gm.profile_id = v_me,
               'role', gm.role,
               'share_cents', gm.share_cents,
               'paid', gm.paid_at is not null,
               'processing', gm.paid_at is null and app.member_locked(gm.id))
             order by gm.role = 'organizer' desc, gm.joined_at, gm.id), '[]'::jsonb)
      from public.group_members gm
      left join public.profiles p on p.id = gm.profile_id
      where gm.group_id = p_group_id)
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Mitmachen und Einladen
-- ---------------------------------------------------------------------------

-- Beitreten per Einladungslink oder, wer die Liste mit der Gruppe sehen darf
-- (bzw. Eltern des Kindes), über die Gruppen-ID.
create or replace function public.join_gift_group(p_group_id uuid default null, p_invite_token text default null)
returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me    uuid := app.my_main_profile_id();
  v_group public.gift_groups;
begin
  if v_me is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if p_invite_token is not null then
    select * into v_group from public.gift_groups
    where invite_token = p_invite_token and char_length(p_invite_token) >= 32;
  else
    select g.* into v_group from public.gift_groups g
    where g.id = p_group_id
      and (app.is_child_recipient_manager(g.id)
           or exists (select 1 from public.reservations r
                      where r.gift_group_id = g.id and app.can_read_reservation(r.wishlist_item_id)));
  end if;
  -- Empfängerseite bekommt dieselbe Antwort wie bei einem falschen Link
  if v_group.id is null or app.is_recipient_side(v_group.id) then
    raise exception 'group not found' using errcode = 'WL404';
  end if;
  if exists (select 1 from public.group_members where group_id = v_group.id and profile_id = v_me) then
    return v_group.id;
  end if;
  if v_group.status <> 'open' then
    raise exception 'group closed' using errcode = 'WL409', hint = 'closed';
  end if;
  if (select count(*) from public.group_members where group_id = v_group.id)
     >= app.setting_int('gift_group_max_members', 50) then
    raise exception 'group full' using errcode = 'WL409', hint = 'full';
  end if;
  insert into public.group_members (group_id, profile_id, share_cents)
  values (v_group.id, v_me, null::integer);
  perform app.rebalance_shares(v_group.id);
  return v_group.id;
end;
$$;

-- Freunde direkt hinzufügen (jedes Mitglied). Empfängerseite und Nicht-Freunde
-- werden still übergangen; Rückgabe = Anzahl neu hinzugefügter.
create or replace function public.add_group_members(p_group_id uuid, p_profile_ids uuid[])
returns integer
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me    uuid := app.my_main_profile_id();
  v_group public.gift_groups := app.require_group(p_group_id);
  v_added integer := 0;
  v_pid   uuid;
begin
  if not app.is_group_member(p_group_id) then
    raise exception 'only members can invite' using errcode = 'insufficient_privilege';
  end if;
  if v_group.status <> 'open' then
    raise exception 'group closed' using errcode = 'WL409', hint = 'closed';
  end if;
  foreach v_pid in array coalesce(p_profile_ids, '{}') loop
    continue when v_pid = v_me or not app.are_friends(v_me, v_pid);
    continue when exists (
      select 1 from public.profiles rp join public.profiles np on np.id = v_pid
      where rp.id = v_group.recipient_profile_id and rp.type = 'main' and rp.account_id = np.account_id);
    continue when (select count(*) from public.group_members where group_id = p_group_id)
                  >= app.setting_int('gift_group_max_members', 50);
    insert into public.group_members (group_id, profile_id, share_cents)
    select p_group_id, p.id, null::integer from public.profiles p where p.id = v_pid and p.type = 'main'
    on conflict do nothing;
    if found then
      v_added := v_added + 1;
      perform app.notify(v_pid, 'group_invite', p_group_id,
        jsonb_build_object('title', v_group.title,
                           'by', (select name from public.profiles where id = v_me)),
        'invite:' || p_group_id || ':' || v_pid);
    end if;
  end loop;
  perform app.rebalance_shares(p_group_id);
  return v_added;
end;
$$;

create or replace function public.leave_gift_group(p_group_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me     uuid := app.my_main_profile_id();
  v_group  public.gift_groups := app.require_group(p_group_id);
  v_member public.group_members;
begin
  select * into v_member from public.group_members where group_id = p_group_id and profile_id = v_me;
  if v_member.id is null then
    raise exception 'not a member' using errcode = 'WL404';
  end if;
  if v_member.role = 'organizer' then
    raise exception 'organizer must hand over first' using errcode = 'WL409', hint = 'organizer';
  end if;
  if app.member_locked(v_member.id) then
    raise exception 'already paid' using errcode = 'WL409', hint = 'paid';
  end if;
  -- offene Checkouts verwerfen
  update public.payments set status = 'failed' where member_id = v_member.id and status = 'pending';
  delete from public.group_members where id = v_member.id;
  perform app.rebalance_shares(p_group_id);
end;
$$;

-- ---------------------------------------------------------------------------
-- Organisator
-- ---------------------------------------------------------------------------

-- Geschenk/Puffer/Frist/Titel ändern, solange gesammelt wird. Ziel senken ist
-- der Weg, mit dem Vorhandenen zu kaufen; reicht der Topf dann, ist sie "funded".
create or replace function public.update_gift_group(
  p_group_id     uuid,
  p_title        text default null,
  p_gift_cents   integer default null,
  p_buffer_cents integer default null,
  p_deadline     timestamptz default null
)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_group  public.gift_groups := app.require_group(p_group_id, true);
  v_gift   integer := coalesce(p_gift_cents, v_group.gift_cents);
  v_buffer integer := coalesce(p_buffer_cents, v_group.buffer_cents);
  v_t      record;
begin
  if v_group.status <> 'open' then
    raise exception 'group closed' using errcode = 'WL409', hint = 'closed';
  end if;
  if v_gift is null or v_gift <= 0 or v_gift > app.setting_int('gift_group_max_gift_cents', 500000) then
    raise exception 'invalid gift amount' using errcode = '22023', hint = 'gift';
  end if;
  if v_buffer < 0 or v_buffer > v_gift then
    raise exception 'invalid buffer' using errcode = '22023', hint = 'buffer';
  end if;
  if p_deadline is not null and (p_deadline < now() + interval '1 hour'
     or p_deadline > now() + make_interval(days => app.setting_int('gift_group_max_deadline_days', 365))) then
    raise exception 'invalid deadline' using errcode = '22023', hint = 'deadline';
  end if;
  if p_title is not null and char_length(btrim(p_title)) not between 1 and 80 then
    raise exception 'invalid title' using errcode = '22023', hint = 'title';
  end if;
  select * into v_t from app.target_for(v_gift + v_buffer, v_group.currency);
  update public.gift_groups set
    title = coalesce(nullif(btrim(p_title), ''), title),
    gift_cents = v_gift,
    buffer_cents = v_buffer,
    payout_fee_cents = v_t.fee_cents,
    target_cents = v_t.target_cents,
    deadline = coalesce(p_deadline, deadline)
  where id = p_group_id;
  -- Freie Aufteilung passt nicht mehr zum neuen Ziel -> wieder gleichmäßig
  if v_group.split_mode = 'custom' and v_t.target_cents is distinct from v_group.target_cents then
    update public.gift_groups set split_mode = 'equal' where id = p_group_id;
  end if;
  perform app.rebalance_shares(p_group_id);
  perform app.check_funded(p_group_id);
end;
$$;

-- Aufteilung: gleichmäßig oder frei. Frei: Anteile aller noch nicht gezahlten
-- Mitglieder; zusammen mit dem schon Gezahlten genau der Zielbetrag.
create or replace function public.set_group_split(p_group_id uuid, p_mode public.split_mode,
                                                  p_shares jsonb default null)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_group  public.gift_groups := app.require_group(p_group_id, true);
  v_sum    bigint;
  v_locked integer;
begin
  if v_group.status <> 'open' then
    raise exception 'group closed' using errcode = 'WL409', hint = 'closed';
  end if;
  if p_mode = 'equal' then
    update public.gift_groups set split_mode = 'equal' where id = p_group_id;
    perform app.rebalance_shares(p_group_id);
    return;
  end if;
  -- jedes offene Mitglied genau einmal, Beträge >= 0
  if jsonb_typeof(p_shares) is distinct from 'object'
     or exists (select 1 from jsonb_each(p_shares) e
                where jsonb_typeof(e.value) <> 'number' or (e.value)::numeric < 0
                   or (e.value)::numeric <> floor((e.value)::numeric))
     or (select count(*) from jsonb_object_keys(p_shares)) <> (
          select count(*) from public.group_members gm
          where gm.group_id = p_group_id and not app.member_locked(gm.id))
     or exists (
          select 1 from public.group_members gm
          where gm.group_id = p_group_id and not app.member_locked(gm.id)
            and not p_shares ? gm.id::text) then
    raise exception 'invalid shares' using errcode = '22023', hint = 'shares';
  end if;
  select coalesce(sum(share_cents), 0) into v_locked
  from public.group_members where group_id = p_group_id and app.member_locked(id);
  select sum((value)::numeric) into v_sum from jsonb_each(p_shares);
  if v_sum + v_locked <> v_group.target_cents then
    raise exception 'shares must add up to the target' using errcode = '22023', hint = 'sum';
  end if;
  update public.gift_groups set split_mode = 'custom' where id = p_group_id;
  update public.group_members gm set share_cents = (p_shares ->> gm.id::text)::integer
  where gm.group_id = p_group_id and not app.member_locked(gm.id);
end;
$$;

-- Organisator-Rolle übergeben (nur an Mitglieder mit Konto, vor der Auszahlung)
create or replace function public.transfer_group_organizer(p_group_id uuid, p_member_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_group  public.gift_groups := app.require_group(p_group_id, true);
  v_target public.group_members;
begin
  if v_group.status not in ('open', 'funded')
     or exists (select 1 from public.payouts where group_id = p_group_id and status <> 'failed') then
    raise exception 'group closed' using errcode = 'WL409', hint = 'closed';
  end if;
  select * into v_target from public.group_members
  where id = p_member_id and group_id = p_group_id and profile_id is not null and role = 'member';
  if v_target.id is null then
    raise exception 'member not found' using errcode = 'WL404';
  end if;
  update public.group_members set role = 'member' where group_id = p_group_id and role = 'organizer';
  update public.group_members set role = 'organizer' where id = v_target.id;
  update public.gift_groups set organizer_profile_id = v_target.profile_id where id = p_group_id;
  perform app.notify(v_target.profile_id, 'group_organizer', p_group_id,
                     jsonb_build_object('title', v_group.title));
end;
$$;

-- Anstupsen: Hinweis an alle mit Konto, die noch nicht gezahlt haben.
create or replace function public.nudge_group_members(p_group_id uuid)
returns integer
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_group public.gift_groups := app.require_group(p_group_id, true);
  v_count integer;
begin
  if v_group.status <> 'open' then
    raise exception 'group closed' using errcode = 'WL409', hint = 'closed';
  end if;
  if exists (select 1 from public.group_members
             where group_id = p_group_id and role = 'organizer'
               and last_nudged_at > now() - make_interval(hours => app.setting_int('nudge_cooldown_hours', 12))) then
    raise exception 'nudged recently' using errcode = 'WL429';
  end if;
  update public.group_members set last_nudged_at = now() where group_id = p_group_id and role = 'organizer';
  with targets as (
    select gm.profile_id from public.group_members gm
    where gm.group_id = p_group_id and gm.profile_id is not null and gm.role = 'member'
      and gm.paid_at is null and not app.member_locked(gm.id)
  )
  select count(*) into v_count from targets;
  perform app.notify(gm.profile_id, 'group_nudge', p_group_id,
                     jsonb_build_object('title', v_group.title, 'share_cents', gm.share_cents,
                                        'deadline', v_group.deadline))
  from public.group_members gm
  where gm.group_id = p_group_id and gm.profile_id is not null and gm.role = 'member'
    and gm.paid_at is null and not app.member_locked(gm.id);
  return v_count;
end;
$$;

-- Gruppe schließen und Gezahltes erstatten (Abbruch oder Frist verpasst).
create or replace function app.close_group(p_group_id uuid, p_reason text)
returns integer
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_group public.gift_groups;
  v_count integer;
begin
  select * into v_group from public.gift_groups where id = p_group_id for update;
  update public.gift_groups
  set status = case when p_reason = 'cancelled' then 'cancelled'::public.gift_group_status
                    else 'refunded'::public.gift_group_status end,
      closed_reason = p_reason, closed_at = now()
  where id = p_group_id;
  -- offene Checkouts verfallen lassen
  update public.payments set status = 'failed' where group_id = p_group_id and status = 'pending' and not processing;
  insert into public.refunds (payment_id, group_id, amount_cents, reason)
  select p.id, p.group_id, p.amount_cents - p.refunded_cents, p_reason
  from public.payments p
  where p.group_id = p_group_id and p.status = 'succeeded' and p.amount_cents > p.refunded_cents
    and not exists (select 1 from public.refunds r where r.payment_id = p.id and r.status <> 'failed');
  get diagnostics v_count = row_count;
  -- Wunsch wieder frei
  delete from public.reservations where gift_group_id = p_group_id;
  perform app.notify(gm.profile_id, 'group_closed', p_group_id,
                     jsonb_build_object('title', v_group.title, 'reason', p_reason),
                     'closed:' || p_group_id || ':' || gm.profile_id)
  from public.group_members gm where gm.group_id = p_group_id and gm.profile_id is not null;
  return v_count;
end;
$$;

create or replace function public.cancel_gift_group(p_group_id uuid)
returns integer
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_group public.gift_groups := app.require_group(p_group_id, true);
begin
  if v_group.status not in ('open', 'funded')
     or exists (select 1 from public.payouts where group_id = p_group_id and status <> 'failed') then
    raise exception 'group closed' using errcode = 'WL409', hint = 'closed';
  end if;
  return app.close_group(p_group_id, 'cancelled');
end;
$$;

-- Beleg hochgeladen (Datei liegt im Bucket receipts/<gruppe>/...) -> abgeschlossen
create or replace function public.attach_group_receipt(p_group_id uuid, p_path text)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_group public.gift_groups := app.require_group(p_group_id, true);
begin
  if v_group.status not in ('paid_out', 'completed') then
    raise exception 'not paid out yet' using errcode = 'WL409', hint = 'not_paid_out';
  end if;
  if p_path is null or split_part(p_path, '/', 1) <> p_group_id::text or p_path like '%..%'
     or not exists (select 1 from storage.objects o where o.bucket_id = 'receipts' and o.name = p_path) then
    raise exception 'invalid receipt' using errcode = '22023', hint = 'receipt';
  end if;
  update public.gift_groups set receipt_path = p_path, status = 'completed' where id = p_group_id;
  perform app.notify(gm.profile_id, 'group_completed', p_group_id, jsonb_build_object('title', v_group.title))
  from public.group_members gm
  where gm.group_id = p_group_id and gm.profile_id is not null and gm.role = 'member';
end;
$$;

-- Belege: lesen alle, die die Gruppe sehen; hochladen nur der Organisator.
create policy "receipts read by group" on storage.objects
  for select to authenticated using (
    bucket_id = 'receipts' and app.can_read_group(app.try_uuid(split_part(name, '/', 1))));
create policy "receipts upload by organizer" on storage.objects
  for insert to authenticated with check (
    bucket_id = 'receipts' and app.is_group_organizer(app.try_uuid(split_part(name, '/', 1))));

-- ---------------------------------------------------------------------------
-- Hinweise
-- ---------------------------------------------------------------------------
create or replace function public.get_notifications(p_limit integer default 50)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_me uuid := app.my_main_profile_id();
begin
  if v_me is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object('id', n.id, 'kind', n.kind, 'group_id', n.group_id,
                                        'data', n.data, 'created_at', n.created_at, 'read', n.read_at is not null)
                     order by n.created_at desc)
    from (select * from public.notifications
          where profile_id = v_me
          order by created_at desc limit least(greatest(coalesce(p_limit, 50), 1), 200)) n
  ), '[]'::jsonb);
end;
$$;

create or replace function public.mark_notifications_read(p_ids uuid[] default null)
returns void
language sql
volatile
security definer
set search_path = ''
as $$
  update public.notifications set read_at = now()
  where profile_id = app.my_main_profile_id() and read_at is null
    and (p_ids is null or id = any (p_ids));
$$;

-- ---------------------------------------------------------------------------
-- Gäste (ohne Konto, per Einladungslink, Zahlung im Browser)
-- ---------------------------------------------------------------------------
create or replace function app.guest_member(p_invite_token text, p_guest_secret text)
returns public.group_members
language sql
stable
security definer
set search_path = ''
as $$
  select gm.* from public.group_members gm
  join public.gift_groups g on g.id = gm.group_id
  where g.invite_token = p_invite_token and char_length(p_invite_token) >= 32
    and p_guest_secret is not null and char_length(p_guest_secret) >= 24
    and gm.profile_id is null
    and gm.guest_secret_hash = encode(extensions.digest(p_guest_secret, 'sha256'), 'hex');
$$;

-- Vorschau für den Einladungslink. Mit Gast-Geheimnis zusätzlich der eigene Anteil.
create or replace function public.get_group_invite(p_invite_token text, p_guest_secret text default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_group public.gift_groups;
  v_guest public.group_members;
  v_me    uuid := app.my_main_profile_id();
begin
  select * into v_group from public.gift_groups
  where invite_token = p_invite_token and char_length(p_invite_token) >= 32;
  if v_group.id is null or (auth.uid() is not null and app.is_recipient_side(v_group.id)) then
    return null;
  end if;
  v_guest := app.guest_member(p_invite_token, p_guest_secret);
  return jsonb_build_object(
    'id', v_group.id,
    'title', v_group.title,
    'status', v_group.status,
    'currency', v_group.currency,
    'target_cents', v_group.target_cents,
    'collected_cents', v_group.collected_cents,
    'deadline', v_group.deadline,
    'recipient', (select jsonb_build_object('name', p.name, 'type', p.type, 'avatar_url', p.avatar_url,
                                            'avatar_preset', p.avatar_preset)
                  from public.profiles p where p.id = v_group.recipient_profile_id),
    'product', (select jsonb_build_object('title', pr.title, 'image_url', pr.image_url)
                from public.products pr where pr.id = v_group.product_id),
    'organizer_name', (select name from public.profiles where id = v_group.organizer_profile_id),
    'members_count', (select count(*) from public.group_members where group_id = v_group.id),
    'is_member', v_me is not null and exists (
      select 1 from public.group_members where group_id = v_group.id and profile_id = v_me),
    'guest', case when v_guest.id is null then null else jsonb_build_object(
      'name', v_guest.guest_name,
      'share_cents', v_guest.share_cents,
      'paid', v_guest.paid_at is not null,
      'processing', v_guest.paid_at is null and app.member_locked(v_guest.id),
      'refunded_cents', coalesce((select sum(r.amount_cents) from public.refunds r
                                  join public.payments p on p.id = r.payment_id
                                  where p.member_id = v_guest.id and r.status <> 'failed'), 0),
      'methods', (select coalesce(jsonb_agg(jsonb_build_object(
                    'method', c.method,
                    'fee_cents', case when v_guest.share_cents > 0
                                      then app.service_fee_cents(v_guest.share_cents, c.method, v_group.currency) end)
                    order by c.method), '[]'::jsonb)
                  from public.payment_fee_config c
                  where c.currency = v_group.currency and c.enabled and c.method in ('card', 'sepa_debit'))
    ) end
  );
end;
$$;

-- Als Gast beitreten: Name + E-Mail. Gibt ein Geheimnis zurück, das nur der
-- Browser des Gastes kennt (gespeichert wird nur der Hash).
create or replace function public.join_gift_group_as_guest(p_invite_token text, p_name text, p_email text)
returns text
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_group  public.gift_groups;
  v_secret text := app.random_token();
  v_hash   text := encode(extensions.digest(v_secret, 'sha256'), 'hex');
  v_email  extensions.citext := lower(btrim(p_email));
  v_member public.group_members;
begin
  select * into v_group from public.gift_groups
  where invite_token = p_invite_token and char_length(p_invite_token) >= 32;
  if v_group.id is null then
    raise exception 'group not found' using errcode = 'WL404';
  end if;
  if p_name is null or char_length(btrim(p_name)) not between 1 and 80 then
    raise exception 'invalid name' using errcode = '22023', hint = 'name';
  end if;
  if v_email is null or char_length(v_email) > 254
     or v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]{2,}$' then
    raise exception 'invalid email' using errcode = '22023', hint = 'email';
  end if;
  -- Der Beschenkte selbst: dieselbe Antwort wie ein falscher Link
  if exists (select 1 from public.profiles rp join public.accounts a on a.id = rp.account_id
             where rp.id = v_group.recipient_profile_id and rp.type = 'main' and a.email = v_email) then
    raise exception 'group not found' using errcode = 'WL404';
  end if;
  if v_group.status <> 'open' then
    raise exception 'group closed' using errcode = 'WL409', hint = 'closed';
  end if;
  select * into v_member from public.group_members where group_id = v_group.id and guest_email = v_email;
  if v_member.id is not null then
    -- Neues Gerät: neues Geheimnis, solange noch nichts gezahlt ist
    if app.member_locked(v_member.id) then
      raise exception 'already joined' using errcode = 'WL409', hint = 'paid';
    end if;
    update public.group_members set guest_secret_hash = v_hash, guest_name = btrim(p_name)
    where id = v_member.id;
    return v_secret;
  end if;
  if (select count(*) from public.group_members
      where group_id = v_group.id and profile_id is null and joined_at > now() - interval '1 hour')
     >= app.setting_int('guest_joins_per_hour', 20) then
    raise exception 'too many guests' using errcode = 'WL429';
  end if;
  if (select count(*) from public.group_members where group_id = v_group.id)
     >= app.setting_int('gift_group_max_members', 50) then
    raise exception 'group full' using errcode = 'WL409', hint = 'full';
  end if;
  insert into public.group_members (group_id, guest_email, guest_name, guest_secret_hash, share_cents)
  values (v_group.id, v_email, btrim(p_name), v_hash, null::integer);
  perform app.rebalance_shares(v_group.id);
  return v_secret;
end;
$$;

-- ---------------------------------------------------------------------------
-- Zahlung vorbereiten (die Edge Function legt danach den Stripe-Checkout an)
-- ---------------------------------------------------------------------------
create or replace function app.prepare_member_payment(p_member public.group_members, p_method public.payment_method)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_group   public.gift_groups;
  v_fee     integer;
  v_payment public.payments;
begin
  select * into v_group from public.gift_groups where id = p_member.group_id for update;
  if v_group.status <> 'open' then
    raise exception 'group closed' using errcode = 'WL409', hint = 'closed';
  end if;
  if p_member.paid_at is not null or app.member_locked(p_member.id) then
    raise exception 'already paid' using errcode = 'WL409', hint = 'paid';
  end if;
  if p_member.share_cents is null or p_member.share_cents <= 0 then
    raise exception 'no share yet' using errcode = '22023', hint = 'share';
  end if;
  if p_method not in ('card', 'sepa_debit') then
    raise exception 'method not available' using errcode = '22023', hint = 'method';
  end if;
  v_fee := app.service_fee_cents(p_member.share_cents, p_method, v_group.currency);
  if v_fee is null then
    raise exception 'method not available' using errcode = '22023', hint = 'method';
  end if;
  -- frühere, nicht abgeschlossene Checkouts dieses Mitglieds verwerfen
  update public.payments set status = 'failed'
  where member_id = p_member.id and status = 'pending' and not processing;
  insert into public.payments (group_id, member_id, amount_cents, fee_cents, currency, method, expires_at)
  values (v_group.id, p_member.id, p_member.share_cents, v_fee, v_group.currency, p_method,
          now() + make_interval(mins => app.setting_int('checkout_session_minutes', 60)))
  returning * into v_payment;
  return jsonb_build_object(
    'payment_id', v_payment.id,
    'group_id', v_group.id,
    'invite_token', v_group.invite_token,
    'amount_cents', v_payment.amount_cents,
    'fee_cents', v_payment.fee_cents,
    'total_cents', v_payment.amount_cents + v_payment.fee_cents,
    'currency', v_payment.currency,
    'method', v_payment.method,
    'title', coalesce(v_group.title, (select title from public.products where id = v_group.product_id)),
    'recipient_name', (select name from public.profiles where id = v_group.recipient_profile_id),
    'email', coalesce(p_member.guest_email::text,
                      (select a.email::text from public.profiles p join public.accounts a on a.id = p.account_id
                       where p.id = p_member.profile_id))
  );
end;
$$;

create or replace function public.prepare_payment(p_group_id uuid, p_method public.payment_method)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_group  public.gift_groups := app.require_group(p_group_id);
  v_member public.group_members;
begin
  select * into v_member from public.group_members
  where group_id = v_group.id and profile_id = app.my_main_profile_id();
  if v_member.id is null then
    raise exception 'not a member' using errcode = 'WL404';
  end if;
  return app.prepare_member_payment(v_member, p_method);
end;
$$;

create or replace function public.prepare_guest_payment(p_invite_token text, p_guest_secret text,
                                                        p_method public.payment_method)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_member public.group_members := app.guest_member(p_invite_token, p_guest_secret);
begin
  if v_member.id is null then
    raise exception 'guest not found' using errcode = 'WL404';
  end if;
  return app.prepare_member_payment(v_member, p_method);
end;
$$;

-- Checkout-Session der Zahlung zuordnen (Edge Function, Service-Rolle)
create or replace function public.attach_checkout_session(p_payment_id uuid, p_session_id text)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  update public.payments set provider_ref = p_session_id
  where id = p_payment_id and status = 'pending' and provider_ref is null;
  if not found then
    raise exception 'payment not found' using errcode = 'WL404';
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Stripe-Ereignisse (Webhook). Genau einmal je Ereignis-ID, in einer Transaktion.
-- Erwartet die bereits signaturgeprüften Felder von data.object.
-- ---------------------------------------------------------------------------
create or replace function app.payment_succeeded(p_payment public.payments, p_intent text)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_group public.gift_groups;
begin
  update public.payments set status = 'succeeded', processing = false,
                             payment_intent = coalesce(p_intent, payment_intent)
  where id = p_payment.id;
  update public.group_members set paid_at = now() where id = p_payment.member_id;
  update public.gift_groups set collected_cents = collected_cents + p_payment.amount_cents
  where id = p_payment.group_id
  returning * into v_group;
  if v_group.status in ('open', 'funded') then
    perform app.check_funded(v_group.id);
  else
    -- Gruppe schon geschlossen (z. B. SEPA kam nach der Frist): gleich zurück
    insert into public.refunds (payment_id, group_id, amount_cents, reason)
    values (p_payment.id, p_payment.group_id, p_payment.amount_cents, 'late_payment');
  end if;
end;
$$;

create or replace function public.apply_stripe_event(p_event_id text, p_type text, p_object jsonb)
returns text
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_payment public.payments;
  v_outcome text := 'ignored';
  v_ref     text := p_object ->> 'id';
begin
  if p_event_id is null or p_type is null then
    raise exception 'invalid event' using errcode = '22023';
  end if;
  -- Idempotenz: zweites Mal dieselbe ID -> nichts tun
  perform 1 from public.stripe_events where id = p_event_id;
  if found then
    return 'duplicate';
  end if;

  if p_type like 'checkout.session.%' then
    select * into v_payment from public.payments
    where provider_ref = v_ref
       or id = app.try_uuid(p_object -> 'metadata' ->> 'payment_id')
    order by provider_ref = v_ref desc nulls last
    limit 1
    for update;
    if v_payment.id is not null and v_payment.status = 'pending' then
      if p_type in ('checkout.session.completed', 'checkout.session.async_payment_succeeded') then
        if p_type = 'checkout.session.completed' and p_object ->> 'payment_status' = 'unpaid' then
          -- Lastschrift läuft: Anteil steht fest, Geld kommt später
          update public.payments set processing = true, provider_ref = coalesce(provider_ref, v_ref),
                                     payment_intent = coalesce(p_object ->> 'payment_intent', payment_intent)
          where id = v_payment.id;
          v_outcome := 'processing';
        elsif (p_object ->> 'amount_total')::integer is distinct from v_payment.amount_cents + v_payment.fee_cents then
          v_outcome := 'amount_mismatch';
        else
          perform app.payment_succeeded(v_payment, p_object ->> 'payment_intent');
          v_outcome := 'succeeded';
        end if;
      elsif p_type in ('checkout.session.async_payment_failed', 'checkout.session.expired') then
        update public.payments set status = 'failed', processing = false where id = v_payment.id;
        v_outcome := 'failed';
        perform app.rebalance_shares(v_payment.group_id);
      end if;
    end if;
  elsif p_type in ('refund.created', 'refund.updated', 'refund.failed') then
    update public.refunds r set status = case p_object ->> 'status'
                                           when 'succeeded' then 'succeeded'
                                           when 'failed' then 'failed'
                                           when 'canceled' then 'failed'
                                           else r.status end
    where r.provider_ref = v_ref and r.status = 'pending';
    if found then
      perform app.refund_settled(r.id) from public.refunds r where r.provider_ref = v_ref and r.status = 'succeeded';
      v_outcome := 'refund';
    end if;
  elsif p_type = 'account.updated' then
    update public.payout_accounts set status = case
        when (p_object ->> 'payouts_enabled')::boolean and (p_object ->> 'details_submitted')::boolean then 'verified'
        when (p_object -> 'requirements' ->> 'disabled_reason') is not null then 'restricted'
        else 'pending' end
    where stripe_account_id = v_ref;
    if found then
      v_outcome := 'account';
    end if;
  end if;

  insert into public.stripe_events (id, type, outcome) values (p_event_id, p_type, v_outcome);
  return v_outcome;
end;
$$;

-- Erstattung durch: Topf und Zahlung nachführen
create or replace function app.refund_settled(p_refund_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_refund public.refunds;
begin
  select * into v_refund from public.refunds where id = p_refund_id;
  update public.payments p set
    refunded_cents = p.refunded_cents + v_refund.amount_cents,
    status = case when p.refunded_cents + v_refund.amount_cents >= p.amount_cents
                  then 'refunded'::public.payment_status else p.status end
  where p.id = v_refund.payment_id;
  update public.gift_groups set collected_cents = greatest(collected_cents - v_refund.amount_cents, 0)
  where id = v_refund.group_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Auszahlungskonto (Stripe Connect Express, KYC)
-- ---------------------------------------------------------------------------
create or replace function public.get_payout_account()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'account_id', auth.uid(),
    'status', coalesce((select status from public.payout_accounts where account_id = auth.uid()), 'none'),
    'stripe_account_id', (select stripe_account_id from public.payout_accounts where account_id = auth.uid()),
    'email', (select email::text from public.accounts where id = auth.uid()),
    'country', (select country from public.accounts where id = auth.uid())
  );
$$;

create or replace function public.save_payout_account(p_account_id uuid, p_stripe_account_id text, p_status text)
returns void
language sql
volatile
security definer
set search_path = ''
as $$
  insert into public.payout_accounts (account_id, stripe_account_id, status)
  values (p_account_id, p_stripe_account_id, p_status)
  on conflict (account_id) do update set stripe_account_id = excluded.stripe_account_id, status = excluded.status;
$$;

-- ---------------------------------------------------------------------------
-- Auszahlung an den Organisator (+ Überschuss anteilig zurück)
-- ---------------------------------------------------------------------------
create or replace function public.prepare_payout(p_group_id uuid, p_keep_buffer boolean default true)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_group   public.gift_groups := app.require_group(p_group_id, true);
  v_account public.payout_accounts;
  v_payout  public.payouts;
  v_amount  integer;
  v_surplus integer;
  v_ids     uuid[];
  v_weights integer[];
  v_parts   integer[];
begin
  select * into v_group from public.gift_groups where id = p_group_id for update;
  select * into v_payout from public.payouts where group_id = p_group_id and status = 'pending';
  if v_payout.id is not null then
    -- Wiederholung nach Abbruch: dieselbe Auszahlung noch einmal anstoßen
    return jsonb_build_object('payout_id', v_payout.id, 'amount_cents', v_payout.amount_cents,
                              'currency', v_payout.currency, 'stripe_account_id', v_payout.stripe_account_id,
                              'group_id', p_group_id);
  end if;
  if v_group.status <> 'funded' then
    raise exception 'not funded' using errcode = 'WL409', hint = 'not_funded';
  end if;
  select * into v_account from public.payout_accounts where account_id = auth.uid();
  if v_account.status is distinct from 'verified' then
    raise exception 'payout account not verified' using errcode = 'WL409', hint = 'kyc';
  end if;
  if exists (select 1 from public.payments where group_id = p_group_id and status = 'pending' and processing) then
    raise exception 'payments still processing' using errcode = 'WL409', hint = 'processing';
  end if;
  v_amount := v_group.gift_cents + case when coalesce(p_keep_buffer, true) then v_group.buffer_cents else 0 end;
  v_surplus := v_group.collected_cents - v_amount - v_group.payout_fee_cents;

  insert into public.payouts (group_id, organizer_profile_id, amount_cents, fee_cents, currency, stripe_account_id)
  values (p_group_id, v_group.organizer_profile_id, v_amount, v_group.payout_fee_cents, v_group.currency,
          v_account.stripe_account_id)
  returning * into v_payout;
  update public.gift_groups set keep_buffer = coalesce(p_keep_buffer, true) where id = p_group_id;

  if v_surplus > 0 then
    select array_agg(id order by created_at, id), array_agg(amount_cents - refunded_cents order by created_at, id)
    into v_ids, v_weights
    from public.payments where group_id = p_group_id and status = 'succeeded';
    v_parts := app.split_proportional(v_surplus, v_weights);
    insert into public.refunds (payment_id, group_id, amount_cents, reason)
    select v_ids[i], p_group_id, v_parts[i], 'surplus'
    from generate_subscripts(v_ids, 1) i where v_parts[i] > 0;
  end if;

  return jsonb_build_object('payout_id', v_payout.id, 'amount_cents', v_amount, 'currency', v_payout.currency,
                            'stripe_account_id', v_account.stripe_account_id, 'group_id', p_group_id,
                            'surplus_cents', greatest(v_surplus, 0));
end;
$$;

create or replace function public.complete_payout(p_payout_id uuid, p_transfer_id text, p_ok boolean)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_payout public.payouts;
  v_group  public.gift_groups;
begin
  select * into v_payout from public.payouts where id = p_payout_id for update;
  if v_payout.id is null or v_payout.status <> 'pending' then
    return;
  end if;
  if not p_ok then
    update public.payouts set status = 'failed' where id = p_payout_id;
    -- noch nicht ausgeführte Überschuss-Erstattungen zurücknehmen
    delete from public.refunds where group_id = v_payout.group_id and reason = 'surplus' and status = 'pending'
      and provider_ref is null;
    return;
  end if;
  update public.payouts set status = 'paid', provider_ref = p_transfer_id where id = p_payout_id;
  update public.gift_groups set status = 'paid_out', paid_out_at = now() where id = v_payout.group_id
  returning * into v_group;
  perform app.notify(gm.profile_id, 'group_paid_out', v_group.id, jsonb_build_object('title', v_group.title))
  from public.group_members gm where gm.group_id = v_group.id and gm.profile_id is not null and gm.role = 'member';
end;
$$;

-- ---------------------------------------------------------------------------
-- Hintergrund-Jobs (Edge Function group-jobs, Service-Rolle)
-- ---------------------------------------------------------------------------

-- Frist verpasst: alles zurück
create or replace function public.close_expired_gift_groups()
returns integer
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_id    uuid;
  v_count integer := 0;
begin
  for v_id in select id from public.gift_groups where status = 'open' and deadline < now() loop
    perform app.close_group(v_id, 'goal_missed');
    v_count := v_count + 1;
  end loop;
  -- verwaiste Checkouts
  update public.payments set status = 'failed'
  where status = 'pending' and not processing and expires_at < now() - interval '1 day';
  return v_count;
end;
$$;

-- Offene Erstattungen für die Edge Function (mit Sperre gegen Doppelverarbeitung)
create or replace function public.claim_pending_refunds(p_limit integer default 20)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_out jsonb;
begin
  with c as (
    select r.id from public.refunds r
    where r.status = 'pending' and r.provider_ref is null and r.attempts < 5
      and r.updated_at <= now() - make_interval(secs => case when r.attempts = 0 then 0 else 300 end)
    order by r.created_at
    limit least(greatest(coalesce(p_limit, 20), 1), 100)
    for update skip locked
  ), u as (
    update public.refunds r set attempts = r.attempts + 1
    from c where r.id = c.id
    returning r.*
  )
  select jsonb_agg(jsonb_build_object('refund_id', u.id, 'amount_cents', u.amount_cents,
                                      'payment_intent', p.payment_intent, 'reason', u.reason))
  into v_out
  from u join public.payments p on p.id = u.payment_id;
  return coalesce(v_out, '[]'::jsonb);
end;
$$;

create or replace function public.complete_refund(p_refund_id uuid, p_provider_ref text, p_status text)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  if p_status not in ('pending', 'succeeded', 'failed') then
    raise exception 'invalid status' using errcode = '22023';
  end if;
  update public.refunds set provider_ref = coalesce(p_provider_ref, provider_ref),
                            status = case when p_status = 'failed' and attempts < 5 then 'pending' else p_status end
  where id = p_refund_id and status = 'pending';
  if found and p_status = 'succeeded' then
    perform app.refund_settled(p_refund_id);
  end if;
end;
$$;

-- Erinnerungen an Mitglieder mit Konto, die noch nicht gezahlt haben
create or replace function public.create_group_reminders()
returns integer
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_before integer;
  v_after  integer;
begin
  select count(*) into v_before from public.notifications;
  perform app.notify(gm.profile_id, 'group_reminder', g.id,
                     jsonb_build_object('title', g.title, 'share_cents', gm.share_cents, 'deadline', g.deadline),
                     'reminder_join:' || gm.id)
  from public.group_members gm join public.gift_groups g on g.id = gm.group_id
  where g.status = 'open' and gm.profile_id is not null and gm.paid_at is null
    and not app.member_locked(gm.id) and gm.share_cents > 0
    and gm.joined_at < now() - make_interval(days => app.setting_int('reminder_after_join_days', 2));
  perform app.notify(gm.profile_id, 'group_deadline', g.id,
                     jsonb_build_object('title', g.title, 'share_cents', gm.share_cents, 'deadline', g.deadline),
                     'reminder_deadline:' || gm.id)
  from public.group_members gm join public.gift_groups g on g.id = gm.group_id
  where g.status = 'open' and gm.profile_id is not null and gm.paid_at is null
    and not app.member_locked(gm.id) and gm.share_cents > 0
    and g.deadline < now() + make_interval(days => app.setting_int('reminder_before_deadline_days', 1));
  select count(*) into v_after from public.notifications;
  return v_after - v_before;
end;
$$;

-- ---------------------------------------------------------------------------
-- Wunschlisten zeigen "Gruppe sammelt" mit Fortschritt (nie dem Beschenkten)
-- ---------------------------------------------------------------------------
drop function public.get_wishlist_items(uuid, public.price_range, text, public.occasion);
create or replace function public.get_wishlist_items(
  p_wishlist_id  uuid,
  p_price_range  public.price_range default null,
  p_category     text default null,
  p_occasion     public.occasion default null
)
returns table (
  item_id          uuid,
  product_id       uuid,
  title            text,
  brand            text,
  image_url        text,
  category_slug    text,
  price_from_cents integer,
  currency         text,
  priority         smallint,
  note             text,
  occasion         public.occasion,
  hidden           boolean,
  sort_order       integer,
  created_at       timestamptz,
  status           text,
  reserved_by_name text,
  group_id         uuid,
  group_collected_cents integer,
  group_target_cents    integer,
  group_is_member  boolean
)
language plpgsql
volatile
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  v_list    public.wishlists;
  v_me      uuid := app.my_main_profile_id();
  v_manager boolean;
begin
  if v_me is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  select * into v_list from public.wishlists w where w.id = p_wishlist_id;
  if not found or not app.can_view_wishlist(p_wishlist_id) then
    raise exception 'list not found' using errcode = 'WL404';
  end if;
  v_manager := app.is_profile_manager(v_list.profile_id);
  perform app.record_wishlist_view(v_list.profile_id);

  return query
  select wi.id, pr.id, pr.title, pr.brand, pr.image_url, pr.category_slug,
         bp.total_cents, coalesce(bp.currency, 'EUR')::text,
         wi.priority, wi.note, wi.occasion, wi.hidden, wi.sort_order, wi.created_at,
         case
           when not app.can_read_reservation(wi.id) then null
           when r.id is null then 'free'
           when r.gift_group_id is not null then 'group'
           when r.reserved_by_profile_id = v_me then 'reserved_by_me'
           else 'reserved'
         end,
         case when app.can_read_reservation(wi.id) and r.id is not null then app.reserver_name(r) end,
         case when app.can_read_reservation(wi.id) then g.id end,
         case when app.can_read_reservation(wi.id) then g.collected_cents end,
         case when app.can_read_reservation(wi.id) then g.target_cents end,
         case when app.can_read_reservation(wi.id) and g.id is not null then exists (
           select 1 from public.group_members gm where gm.group_id = g.id and gm.profile_id = v_me) end
  from public.wishlist_items wi
  join public.products pr on pr.id = wi.product_id
  left join public.product_best_prices bp on bp.product_id = pr.id and bp.country = 'DE'
  left join public.reservations r on r.wishlist_item_id = wi.id
  left join public.gift_groups g on g.id = r.gift_group_id
  where wi.wishlist_id = p_wishlist_id
    and (v_manager or not wi.hidden)
    and (p_category is null or pr.category_slug = p_category)
    and (p_occasion is null or wi.occasion in (p_occasion, 'any'))
    and (p_price_range is null or app.price_range_for(bp.total_cents) = p_price_range)
  order by wi.sort_order, wi.created_at desc
  limit 500;
end;
$$;

grant execute on function public.get_wishlist_items(uuid, public.price_range, text, public.occasion) to authenticated;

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
  v_me      uuid := app.my_main_profile_id();
  v_full    boolean := auth.uid() is not null and v_me is not null;
  v_manager boolean;
  -- Inhaber eines Hauptprofils sieht auch über den eigenen Link keinen Status
  v_hide    boolean;
begin
  if v_list.id is null then
    return null;
  end if;
  select * into v_profile from public.profiles where id = v_list.profile_id;
  v_manager := v_full and app.is_profile_manager(v_profile.id);
  v_hide := not v_full or (v_list.surprise_mode and v_manager);
  perform app.record_wishlist_view(v_profile.id);

  return jsonb_build_object(
    'preview', not v_full,
    'can_reserve', v_full and not v_manager,
    'wishlist', jsonb_build_object(
      'id', v_list.id,
      'title', v_list.title,
      'kind', v_list.kind,
      'occasion', v_list.occasion,
      'budget_cents', case when v_full then v_list.budget_cents end,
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
      select jsonb_agg(
        jsonb_build_object(
          'id', wi.id,
          'product', jsonb_build_object(
            'id', pr.id, 'title', pr.title, 'brand', pr.brand, 'image_url', pr.image_url,
            'category_slug', pr.category_slug
          )
        )
        || case when not v_full then '{}'::jsonb else jsonb_build_object(
          'created_at', wi.created_at,
          'priority', wi.priority,
          'note', wi.note,
          'occasion', wi.occasion,
          'price_from_cents', best.total_cents,
          'currency', coalesce(best.currency, 'EUR'),
          'best_offer', case when best.id is null then null else jsonb_build_object(
            'id', best.id, 'merchant', best.merchant, 'total_cents', best.total_cents) end,
          'status', case
            when v_hide then null
            when r.id is null then 'free'
            when r.gift_group_id is not null then 'group'
            when r.reserved_by_profile_id = v_me then 'reserved_by_me'
            else 'reserved' end,
          'group', case when v_hide or r.gift_group_id is null then null else (
            select jsonb_build_object('id', g.id, 'collected_cents', g.collected_cents,
                                      'target_cents', g.target_cents, 'status', g.status,
                                      'is_member', exists (select 1 from public.group_members gm
                                                           where gm.group_id = g.id and gm.profile_id = v_me))
            from public.gift_groups g where g.id = r.gift_group_id) end,
          'reserved_by_name', case when v_hide or r.id is null then null else app.reserver_name(r) end
        ) end
        order by wi.sort_order, wi.created_at desc)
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


-- Gruppen-Reservierungen löst nur die Gruppe (Abbruch/Frist), nicht "zurücknehmen"
create or replace function public.cancel_reservation(p_item_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  delete from public.reservations r
  where r.wishlist_item_id = p_item_id and r.reserved_by_profile_id = app.my_main_profile_id()
    and r.gift_group_id is null;
  if not found then
    raise exception 'reservation not found' using errcode = 'WL404';
  end if;
end;
$$;
drop policy "cancel own reservation" on public.reservations;
create policy "cancel own reservation" on public.reservations
  for delete to authenticated using (app.is_my_main_profile(reserved_by_profile_id) and gift_group_id is null);

-- ---------------------------------------------------------------------------
-- Rechte
-- ---------------------------------------------------------------------------
do $$
declare
  f text;
begin
  foreach f in array array[
    'public.quote_gift_group(integer, integer, integer, text)',
    'public.start_gift_group(uuid, uuid, text, text, integer, integer, timestamptz, public.split_mode)',
    'public.get_gift_groups()',
    'public.get_gift_group(uuid)',
    'public.join_gift_group(uuid, text)',
    'public.add_group_members(uuid, uuid[])',
    'public.leave_gift_group(uuid)',
    'public.update_gift_group(uuid, text, integer, integer, timestamptz)',
    'public.set_group_split(uuid, public.split_mode, jsonb)',
    'public.transfer_group_organizer(uuid, uuid)',
    'public.nudge_group_members(uuid)',
    'public.cancel_gift_group(uuid)',
    'public.attach_group_receipt(uuid, text)',
    'public.get_notifications(integer)',
    'public.mark_notifications_read(uuid[])',
    'public.prepare_payment(uuid, public.payment_method)',
    'public.get_payout_account()',
    'public.prepare_payout(uuid, boolean)'
  ] loop
    execute format('revoke execute on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
  foreach f in array array[
    'public.get_group_invite(text, text)',
    'public.join_gift_group_as_guest(text, text, text)',
    'public.prepare_guest_payment(text, text, public.payment_method)'
  ] loop
    execute format('revoke execute on function %s from public', f);
    execute format('grant execute on function %s to anon, authenticated', f);
  end loop;
  -- nur Backend (Edge Functions mit Service-Rolle)
  foreach f in array array[
    'public.attach_checkout_session(uuid, text)',
    'public.apply_stripe_event(text, text, jsonb)',
    'public.save_payout_account(uuid, text, text)',
    'public.complete_payout(uuid, text, boolean)',
    'public.close_expired_gift_groups()',
    'public.claim_pending_refunds(integer)',
    'public.complete_refund(uuid, text, text)',
    'public.create_group_reminders()'
  ] loop
    execute format('revoke execute on function %s from public, anon, authenticated', f);
    execute format('grant execute on function %s to service_role', f);
  end loop;
end;
$$;
grant execute on function app.try_uuid(text) to authenticated, anon, service_role;
