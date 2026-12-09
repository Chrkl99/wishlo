-- =============================================================================
-- 05 Wunschlisten und Reservierungen
-- Jedes Profil hat eine Standardliste ("Wünsche"), die aus Likes entsteht.
-- Weitere Listen (z. B. Kinder: "Geburtstag 2027", "Weihnachten") sind möglich.
-- Reservierungen liegen in einer eigenen Tabelle, damit RLS sie vor dem
-- Inhaber verbergen kann (Zeilen-, nicht Spaltenrechte).
-- =============================================================================

create table public.wishlists (
  id               uuid primary key default gen_random_uuid(),
  profile_id       uuid not null references public.profiles (id) on delete cascade,
  kind             public.wishlist_kind not null default 'custom',
  title            text check (char_length(title) <= 80),  -- null = Standardtitel aus i18n
  occasion         public.occasion,
  budget_cents     integer check (budget_cents >= 0),
  -- Überraschung: Inhaber/Eltern sehen keine Reservierungen.
  -- Für Hauptprofile immer true (erzwungen), für Kinderlisten abschaltbar.
  surprise_mode    boolean not null default true,
  share_token      text unique check (char_length(share_token) >= 32),
  share_expires_at timestamptz,
  sort_order       integer not null default 0,
  created_at       timestamptz not null default now()
);
create unique index wishlists_one_default_per_profile
  on public.wishlists (profile_id) where kind = 'default';
create index wishlists_profile_idx on public.wishlists (profile_id);

create or replace function app.check_wishlist()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if exists (select 1 from public.profiles p where p.id = new.profile_id and p.type = 'main') then
    new.surprise_mode := true;
  end if;
  -- Token setzt nur create_wishlist_share() (lange Zufallstoken)
  if app.is_client_call() and tg_op = 'UPDATE'
     and new.share_token is distinct from old.share_token
     and new.share_token is not null then
    raise exception 'use create_wishlist_share() to create share links' using errcode = 'insufficient_privilege';
  end if;
  if app.is_client_call() and tg_op = 'INSERT' and new.share_token is not null then
    raise exception 'use create_wishlist_share() to create share links' using errcode = 'insufficient_privilege';
  end if;
  return new;
end;
$$;
create trigger wishlists_check before insert or update on public.wishlists
  for each row execute function app.check_wishlist();

create table public.wishlist_items (
  id          uuid primary key default gen_random_uuid(),
  wishlist_id uuid not null references public.wishlists (id) on delete cascade,
  product_id  uuid not null references public.products (id) on delete cascade,
  priority    smallint not null default 0 check (priority between 0 and 2),  -- 2 = "wünsche ich mir sehr"
  note        text check (char_length(note) <= 300),
  occasion    public.occasion not null default 'any',
  hidden      boolean not null default false,
  sort_order  integer not null default 0,
  created_at  timestamptz not null default now(),
  unique (wishlist_id, product_id)
);
create index wishlist_items_product_idx on public.wishlist_items (product_id);

create table public.reservations (
  id                     uuid primary key default gen_random_uuid(),
  wishlist_item_id       uuid not null unique references public.wishlist_items (id) on delete cascade,
  reserved_by_profile_id uuid references public.profiles (id) on delete cascade,
  guest_name             text check (char_length(guest_name) <= 80),
  guest_email            extensions.citext,
  created_at             timestamptz not null default now(),
  constraint reservation_by_someone check (
    (reserved_by_profile_id is not null and guest_email is null)
    or (reserved_by_profile_id is null and guest_email is not null)
  )
);
create trigger reservations_main before insert or update on public.reservations
  for each row execute function app.require_main_profile('reserved_by_profile_id');

-- Neues Profil -> Standard-Wunschliste
create or replace function app.create_default_wishlist()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.wishlists (profile_id, kind) values (new.id, 'default');
  return new;
end;
$$;
create trigger on_profile_created_wishlist
  after insert on public.profiles
  for each row execute function app.create_default_wishlist();

-- Like -> Eintrag in der Standardliste; Unlike -> Eintrag entfernen
create or replace function app.sync_like_to_wishlist()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' and new.type = 'like' then
    insert into public.wishlist_items (wishlist_id, product_id)
    select w.id, new.product_id
    from public.wishlists w
    where w.profile_id = new.profile_id and w.kind = 'default'
    on conflict (wishlist_id, product_id) do nothing;
  elsif tg_op = 'DELETE' and old.type = 'like' then
    delete from public.wishlist_items wi
    using public.wishlists w
    where wi.wishlist_id = w.id
      and w.profile_id = old.profile_id
      and w.kind = 'default'
      and wi.product_id = old.product_id;
  end if;
  return null;
end;
$$;
create trigger reactions_sync_wishlist
  after insert or delete on public.reactions
  for each row execute function app.sync_like_to_wishlist();
