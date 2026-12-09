-- =============================================================================
-- 06 Geschenkgruppen und Zahlungen
-- Der Beschenkte (und jeder Manager seines Profils) hat keinen Lesezugriff.
-- Zahlungen schreibt ausschließlich das Backend (Stripe-Webhook).
-- Alle Beträge in Cent.
-- =============================================================================

create table public.gift_groups (
  id                   uuid primary key default gen_random_uuid(),
  recipient_profile_id uuid not null references public.profiles (id) on delete cascade,
  organizer_profile_id uuid not null references public.profiles (id),
  product_id           uuid references public.products (id),
  wishlist_item_id     uuid references public.wishlist_items (id) on delete set null,
  title                text check (char_length(title) <= 80),
  currency             char(3) not null default 'EUR',
  -- Zielbetrag = Geschenk + Puffer + Auszahlungskosten (Berechnung im Backend)
  gift_cents           integer check (gift_cents >= 0),
  buffer_cents         integer not null default 0 check (buffer_cents >= 0),
  payout_fee_cents     integer not null default 0 check (payout_fee_cents >= 0),
  target_cents         integer check (target_cents >= 0),
  split_mode           public.split_mode not null default 'equal',
  deadline             timestamptz,
  status               public.gift_group_status not null default 'open',
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),
  constraint organizer_is_not_recipient check (organizer_profile_id <> recipient_profile_id)
);
create index gift_groups_recipient_idx on public.gift_groups (recipient_profile_id);
create trigger gift_groups_updated_at before update on public.gift_groups
  for each row execute function app.set_updated_at();
create trigger gift_groups_main_organizer before insert or update on public.gift_groups
  for each row execute function app.require_main_profile('organizer_profile_id');

create table public.group_members (
  id          uuid primary key default gen_random_uuid(),
  group_id    uuid not null references public.gift_groups (id) on delete cascade,
  profile_id  uuid references public.profiles (id) on delete cascade,
  guest_email extensions.citext,
  guest_name  text check (char_length(guest_name) <= 80),
  role        public.group_role not null default 'member',
  share_cents integer check (share_cents >= 0),
  paid_at     timestamptz,
  joined_at   timestamptz not null default now(),
  constraint member_is_profile_or_guest check (
    (profile_id is not null and guest_email is null)
    or (profile_id is null and guest_email is not null)
  ),
  constraint guest_is_never_organizer check (role = 'member' or profile_id is not null)
);
create unique index group_members_profile_unique on public.group_members (group_id, profile_id) where profile_id is not null;
create unique index group_members_guest_unique on public.group_members (group_id, guest_email) where guest_email is not null;
create unique index group_members_one_organizer on public.group_members (group_id) where role = 'organizer';
create index group_members_profile_idx on public.group_members (profile_id);
create trigger group_members_main before insert or update on public.group_members
  for each row execute function app.require_main_profile('profile_id');

-- Ein Mitglied darf nie zur Empfängerseite gehören (Empfänger selbst oder
-- ein Konto, das das Empfängerprofil verwaltet, z. B. Eltern eines Kindes).
create or replace function app.check_group_member()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.profile_id is not null and exists (
    select 1
    from public.gift_groups g
    join public.profile_managers pm on pm.profile_id = g.recipient_profile_id
    join public.profiles mp on mp.id = new.profile_id
    where g.id = new.group_id and pm.account_id = mp.account_id
  ) then
    raise exception 'the recipient side cannot be a member of its own gift group'
      using errcode = 'check_violation';
  end if;
  return new;
end;
$$;
create trigger group_members_not_recipient before insert or update on public.group_members
  for each row execute function app.check_group_member();

-- Organisator wird automatisch Mitglied mit Rolle organizer.
create or replace function app.handle_new_gift_group()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.group_members (group_id, profile_id, role)
  values (new.id, new.organizer_profile_id, 'organizer');
  return new;
end;
$$;
create trigger on_gift_group_created after insert on public.gift_groups
  for each row execute function app.handle_new_gift_group();

-- Status, Beträge und Organisator-Wechsel laufen über Backend-Funktionen.
create or replace function app.guard_gift_group_update()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if app.is_client_call() and (
       new.status is distinct from old.status
    or new.recipient_profile_id is distinct from old.recipient_profile_id
    or new.organizer_profile_id is distinct from old.organizer_profile_id
    or new.target_cents is distinct from old.target_cents
    or new.payout_fee_cents is distinct from old.payout_fee_cents
  ) then
    raise exception 'these gift group fields are managed by the backend'
      using errcode = 'insufficient_privilege';
  end if;
  return new;
end;
$$;
create trigger gift_groups_guard before update on public.gift_groups
  for each row execute function app.guard_gift_group_update();

create or replace function app.guard_gift_group_insert()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if app.is_client_call() then
    new.status := 'open';
    new.target_cents := null;
    new.payout_fee_cents := 0;
  end if;
  return new;
end;
$$;
create trigger gift_groups_guard_insert before insert on public.gift_groups
  for each row execute function app.guard_gift_group_insert();

create table public.payments (
  id             uuid primary key default gen_random_uuid(),
  group_id       uuid not null references public.gift_groups (id) on delete cascade,
  member_id      uuid not null references public.group_members (id) on delete cascade,
  amount_cents   integer not null check (amount_cents > 0),   -- Anteil
  fee_cents      integer not null default 0 check (fee_cents >= 0),  -- Servicegebühr = Stripe-Gebühr
  currency       char(3) not null default 'EUR',
  method         public.payment_method,
  provider       text not null default 'stripe',
  provider_ref   text unique,                                 -- Stripe PaymentIntent-ID
  status         public.payment_status not null default 'pending',
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);
create index payments_group_idx on public.payments (group_id);
create trigger payments_updated_at before update on public.payments
  for each row execute function app.set_updated_at();
