-- =============================================================================
-- 02 Konten und Profile
-- Das Profil ist der zentrale Akteur. Ein Konto hat genau ein Hauptprofil und
-- beliebig viele Kinder-Unterprofile (ohne eigenes Login).
-- =============================================================================

-- Länder-/Währungskonfiguration (für späteren US-Start ohne Umbau)
create table public.country_config (
  country        char(2) primary key,
  currency       char(3) not null,
  default_locale text    not null,
  enabled        boolean not null default true
);

create table public.accounts (
  id         uuid primary key references auth.users (id) on delete cascade,
  email      extensions.citext,
  phone      text,
  country    char(2) not null default 'DE' references public.country_config (country),
  locale     text    not null default 'de',
  created_at timestamptz not null default now()
);

create table public.profiles (
  id           uuid primary key default gen_random_uuid(),
  account_id   uuid not null references public.accounts (id) on delete cascade,
  type         public.profile_type not null,
  name         text not null check (char_length(name) between 1 and 80),
  handle       extensions.citext unique
               check (handle ~ '^[a-z0-9_.]{3,30}$'),
  avatar_url   text,
  bio          text check (char_length(bio) <= 300),
  -- Geburtstag: Tag + Monat Pflicht für Countdown, Jahr optional
  birth_day    smallint check (birth_day between 1 and 31),
  birth_month  smallint check (birth_month between 1 and 12),
  birth_year   smallint check (birth_year between 1900 and 2100),
  visibility   public.profile_visibility not null,
  age_group    public.age_group,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now(),
  -- Kinderprofile: nie öffentlich, nie durchsuchbar, kein Handle
  constraint child_only_by_link check (type = 'main' or visibility = 'link'),
  constraint child_has_no_handle check (type = 'main' or handle is null),
  constraint birthday_day_month_together check ((birth_day is null) = (birth_month is null))
);

create unique index profiles_one_main_per_account
  on public.profiles (account_id) where type = 'main';
create index profiles_account_idx on public.profiles (account_id);

create trigger profiles_updated_at
  before update on public.profiles
  for each row execute function app.set_updated_at();

-- Wer ein Profil bedienen darf: Eigentümer (owner) und z. B. zweites Elternteil.
create table public.profile_managers (
  profile_id uuid not null references public.profiles (id) on delete cascade,
  account_id uuid not null references public.accounts (id) on delete cascade,
  role       public.manager_role not null,
  created_at timestamptz not null default now(),
  primary key (profile_id, account_id)
);
create index profile_managers_account_idx on public.profile_managers (account_id);
create unique index profile_managers_one_owner on public.profile_managers (profile_id) where role = 'owner';

-- Größen und Vorlieben (optional)
create table public.profile_details (
  profile_id      uuid primary key references public.profiles (id) on delete cascade,
  clothing_size   text,
  shoe_size       text,
  ring_size       text,
  favorite_colors text[] not null default '{}',
  dislikes        text[] not null default '{}',
  updated_at      timestamptz not null default now()
);

-- Lieferadresse: nur für Gruppen sichtbar, die für diese Person sammeln
create table public.profile_addresses (
  profile_id  uuid primary key references public.profiles (id) on delete cascade,
  recipient   text not null,
  street      text not null,
  postal_code text not null,
  city        text not null,
  country     char(2) not null default 'DE',
  updated_at  timestamptz not null default now()
);

-- Kategorien = Interessen im Onboarding = Kategorien der Produkte/Videos.
-- Anzeigename kommt aus der App-i18n über den slug.
create table public.categories (
  slug       text primary key check (slug ~ '^[a-z0-9_]+$'),
  sort_order smallint not null default 0
);

create table public.profile_interests (
  profile_id    uuid not null references public.profiles (id) on delete cascade,
  category_slug text not null references public.categories (slug) on delete cascade,
  primary key (profile_id, category_slug)
);

-- =============================================================================
-- Hilfsfunktionen für RLS (security definer, umgehen RLS -> keine Rekursion)
-- =============================================================================

-- Darf das aktuelle Konto dieses Profil bedienen?
create or replace function app.is_profile_manager(p_profile_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profile_managers pm
    where pm.profile_id = p_profile_id
      and pm.account_id = auth.uid()
  );
$$;

-- Alle Profile, die das aktuelle Konto bedienen darf (Haupt- und Kinderprofile).
create or replace function app.managed_profile_ids()
returns setof uuid
language sql
stable
security definer
set search_path = ''
as $$
  select pm.profile_id from public.profile_managers pm where pm.account_id = auth.uid();
$$;

-- Hauptprofil des aktuellen Kontos.
create or replace function app.my_main_profile_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select p.id from public.profiles p
  where p.account_id = auth.uid() and p.type = 'main';
$$;

-- Ist p_profile_id das Hauptprofil des aktuellen Kontos?
-- Für alles, was Kinderprofile nicht dürfen (kommentieren, hochladen, chatten, ...).
create or replace function app.is_my_main_profile(p_profile_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_profile_id is not null and p_profile_id = app.my_main_profile_id();
$$;

-- Wirft einen Fehler, wenn das Profil kein Hauptprofil ist.
-- Datenbank-Garantie zusätzlich zur RLS: gilt auch für service_role.
create or replace function app.require_main_profile()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_profile_id uuid;
  v_type public.profile_type;
begin
  execute format('select ($1).%I', tg_argv[0]) using new into v_profile_id;
  if v_profile_id is null then
    return new;
  end if;
  select type into v_type from public.profiles where id = v_profile_id;
  if v_type is distinct from 'main' then
    raise exception 'child profiles cannot perform this action (% on %)', tg_argv[0], tg_table_name
      using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

-- =============================================================================
-- Signup: Konto + Hauptprofil automatisch anlegen
-- =============================================================================
create or replace function app.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text;
begin
  v_name := coalesce(
    nullif(trim(new.raw_user_meta_data ->> 'name'), ''),
    split_part(coalesce(new.email, ''), '@', 1),
    'Wishlo'
  );
  if v_name = '' then v_name := 'Wishlo'; end if;

  insert into public.accounts (id, email, phone, locale)
  values (new.id, new.email, new.phone, coalesce(new.raw_user_meta_data ->> 'locale', 'de'));

  insert into public.profiles (account_id, type, name, handle, visibility)
  values (new.id, 'main', v_name, nullif(new.raw_user_meta_data ->> 'handle', ''), 'friends');

  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function app.handle_new_user();

-- Neues Profil: Eigentümer als Manager eintragen.
create or replace function app.handle_new_profile()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profile_managers (profile_id, account_id, role)
  values (new.id, new.account_id, 'owner');
  return new;
end;
$$;

create trigger on_profile_created
  after insert on public.profiles
  for each row execute function app.handle_new_profile();

-- Zweites Elternteil nur für Kinderprofile.
create or replace function app.check_profile_manager()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.role = 'co_parent' and not exists (
    select 1 from public.profiles where id = new.profile_id and type = 'child'
  ) then
    raise exception 'co_parent is only allowed for child profiles' using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

create trigger profile_managers_check
  before insert or update on public.profile_managers
  for each row execute function app.check_profile_manager();

-- Typ und Konto eines Profils sind unveränderlich.
create or replace function app.protect_profile_identity()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.type is distinct from old.type or new.account_id is distinct from old.account_id then
    raise exception 'profile type and account cannot be changed' using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

create trigger profiles_protect_identity
  before update on public.profiles
  for each row execute function app.protect_profile_identity();
