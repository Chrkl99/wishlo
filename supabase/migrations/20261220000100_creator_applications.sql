-- =============================================================================
-- Creator-Programm, Schritt 1: Bewerbung, Status, Upload nur für Creator/Admin
-- =============================================================================

create type public.creator_application_status as enum ('pending', 'accepted', 'rejected');

-- Einstellungen: Standard-Provisionsanteil (Basispunkte, 7000 = 70 %) und
-- aktuelle Versionen der Creator-Richtlinien und Nutzungsbedingungen.
insert into public.app_settings (key, value) values
  ('creator_default_commission_bp', '7000'),
  ('creator_guidelines_version', '"2026-12-15"'),
  ('creator_terms_version', '"2026-12-15"')
on conflict (key) do nothing;

-- ---------------------------------------------------------------------------
-- Bewerbungen
-- ---------------------------------------------------------------------------
create table public.creator_applications (
  id                   uuid primary key default gen_random_uuid(),
  profile_id           uuid not null references public.profiles (id) on delete cascade,
  display_name         text not null check (char_length(display_name) between 2 and 50),
  social_url           text not null check (char_length(social_url) <= 300),
  follower_count       integer not null check (follower_count between 0 and 1000000000),
  description          text not null check (char_length(description) between 10 and 500),
  -- Zustimmung (Pflicht): welche Fassung, wann
  guidelines_version   text not null,
  terms_version        text not null,
  accepted_at          timestamptz not null default now(),
  status               public.creator_application_status not null default 'pending',
  reject_reason        text check (char_length(reject_reason) <= 500),
  decided_by           uuid references public.accounts (id) on delete set null,
  decided_at           timestamptz,
  created_at           timestamptz not null default now(),
  constraint rejected_needs_reason check (status <> 'rejected' or nullif(btrim(reject_reason), '') is not null)
);
-- Höchstens eine offene Bewerbung je Profil
create unique index creator_applications_one_pending
  on public.creator_applications (profile_id) where status = 'pending';
create index creator_applications_status_idx on public.creator_applications (status, created_at);
create trigger creator_applications_main before insert or update on public.creator_applications
  for each row execute function app.require_main_profile('profile_id');

-- ---------------------------------------------------------------------------
-- Angenommene Creator (mit eigenem Provisionsanteil)
-- ---------------------------------------------------------------------------
create table public.creators (
  profile_id      uuid primary key references public.profiles (id) on delete cascade,
  display_name    text not null check (char_length(display_name) between 2 and 50),
  commission_bp   integer not null check (commission_bp between 0 and 10000),
  application_id  uuid references public.creator_applications (id) on delete set null,
  approved_at     timestamptz not null default now(),
  -- vorbereitet (Qualitätskontrolle später): Vertrauensstufe, freigegebene Videos ohne Probleme
  trust_level     smallint not null default 0,
  approved_videos integer not null default 0
);

alter table public.creator_applications enable row level security;
alter table public.creators enable row level security;

-- Lesen: eigenes Hauptprofil oder Admin. Schreiben nur über die Funktionen unten.
create policy "creator applications own or admin" on public.creator_applications
  for select to authenticated
  using (profile_id = app.my_main_profile_id() or app.is_admin());
create policy "creators own or admin" on public.creators
  for select to authenticated
  using (profile_id = app.my_main_profile_id() or app.is_admin());

revoke all on public.creator_applications, public.creators from anon, authenticated;
grant select on public.creator_applications, public.creators to authenticated;

-- ---------------------------------------------------------------------------
-- Darf dieses Profil hochladen? Angenommener Creator oder Admin-Konto.
-- ---------------------------------------------------------------------------
create or replace function app.can_upload(p_profile_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.creators c where c.profile_id = p_profile_id)
      or exists (
        select 1 from public.profiles p join public.accounts a on a.id = p.account_id
        where p.id = p_profile_id and p.type = 'main' and a.is_admin and a.banned_at is null
      );
$$;
grant execute on function app.can_upload(uuid) to authenticated, service_role;

-- Sperre im Backend: Videos von Nutzern (mit Login) nur für Creator/Admin.
-- Läuft auch innerhalb von begin_video_upload (security definer), weil auth.uid() gesetzt bleibt.
create or replace function app.guard_video_creator()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if auth.uid() is not null and not app.can_upload(new.creator_profile_id) then
    raise exception 'creators only' using errcode = 'insufficient_privilege', hint = 'creator_required';
  end if;
  return new;
end;
$$;
create trigger videos_creator_only before insert on public.videos
  for each row execute function app.guard_video_creator();

-- ---------------------------------------------------------------------------
-- Bewerben
-- ---------------------------------------------------------------------------
create or replace function app.normalize_social_url(p_url text)
returns text
language plpgsql
immutable
set search_path = ''
as $$
declare
  v text := btrim(coalesce(p_url, ''));
begin
  if v !~* '^https?://' then
    v := 'https://' || v;
  end if;
  v := regexp_replace(v, '^http://', 'https://', 'i');
  -- nur Instagram- oder TikTok-Profile
  if v !~* '^https://((www|m)\.)?(instagram\.com|tiktok\.com)/[^\s]+$' then
    return null;
  end if;
  return v;
end;
$$;

create or replace function public.apply_as_creator(
  p_display_name      text,
  p_social_url        text,
  p_follower_count    integer,
  p_description       text,
  p_accept_guidelines boolean,
  p_accept_terms      boolean
)
returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me   uuid := app.my_main_profile_id();
  v_url  text := app.normalize_social_url(p_social_url);
  v_name text := btrim(coalesce(p_display_name, ''));
  v_desc text := btrim(coalesce(p_description, ''));
  v_id   uuid;
begin
  if v_me is null or not exists (
    select 1 from public.profiles where id = v_me and onboarded_at is not null and deleted_at is null
  ) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if app.can_upload(v_me) then
    raise exception 'already creator' using errcode = 'WL409', hint = 'already_creator';
  end if;
  if exists (select 1 from public.creator_applications where profile_id = v_me and status = 'pending') then
    raise exception 'application pending' using errcode = 'WL409', hint = 'pending';
  end if;
  if not coalesce(p_accept_guidelines, false) or not coalesce(p_accept_terms, false) then
    raise exception 'consent required' using errcode = '22023', hint = 'consent';
  end if;
  if char_length(v_name) not between 2 and 50 then
    raise exception 'invalid name' using errcode = '22023', hint = 'display_name';
  end if;
  if v_url is null then
    raise exception 'invalid social url' using errcode = '22023', hint = 'social_url';
  end if;
  if p_follower_count is null or p_follower_count < 0 or p_follower_count > 1000000000 then
    raise exception 'invalid follower count' using errcode = '22023', hint = 'follower_count';
  end if;
  if char_length(v_desc) not between 10 and 500 then
    raise exception 'invalid description' using errcode = '22023', hint = 'description';
  end if;

  insert into public.creator_applications (
    profile_id, display_name, social_url, follower_count, description,
    guidelines_version, terms_version
  ) values (
    v_me, v_name, v_url, p_follower_count, v_desc,
    coalesce((select value #>> '{}' from public.app_settings where key = 'creator_guidelines_version'), '1'),
    coalesce((select value #>> '{}' from public.app_settings where key = 'creator_terms_version'), '1')
  ) returning id into v_id;
  return v_id;
end;
$$;

-- Eigener Status: none | pending | accepted | rejected, dazu can_upload (Creator oder Admin).
create or replace function public.get_my_creator_status()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with me as (select app.my_main_profile_id() as id),
  last_app as (
    select a.* from public.creator_applications a, me
    where a.profile_id = me.id
    order by a.created_at desc limit 1
  )
  select jsonb_build_object(
    'status', case
                when exists (select 1 from public.creators c, me where c.profile_id = me.id) then 'accepted'
                else coalesce((select status::text from last_app), 'none')
              end,
    'is_admin', app.is_admin(),
    'can_upload', coalesce(app.can_upload((select id from me)), false),
    'display_name', coalesce((select c.display_name from public.creators c, me where c.profile_id = me.id),
                             (select display_name from last_app)),
    'reject_reason', (select reject_reason from last_app where status = 'rejected'),
    'applied_at', (select created_at from last_app),
    'decided_at', (select decided_at from last_app),
    'commission_bp', (select c.commission_bp from public.creators c, me where c.profile_id = me.id),
    'guidelines_version', (select value #>> '{}' from public.app_settings where key = 'creator_guidelines_version'),
    'terms_version', (select value #>> '{}' from public.app_settings where key = 'creator_terms_version')
  );
$$;

-- ---------------------------------------------------------------------------
-- Admin: Bewerbungen ansehen und entscheiden, Provisionsanteil ändern
-- (Oberfläche folgt in Schritt 2 im Web-Admin)
-- ---------------------------------------------------------------------------
create or replace function public.admin_list_creator_applications(
  p_status public.creator_application_status default 'pending'
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'id', a.id,
      'profile_id', a.profile_id,
      'handle', p.handle,
      'profile_name', p.name,
      'display_name', a.display_name,
      'social_url', a.social_url,
      'follower_count', a.follower_count,
      'description', a.description,
      'guidelines_version', a.guidelines_version,
      'terms_version', a.terms_version,
      'status', a.status,
      'reject_reason', a.reject_reason,
      'created_at', a.created_at,
      'decided_at', a.decided_at
    ) order by a.created_at)
    from public.creator_applications a
    join public.profiles p on p.id = a.profile_id
    where p_status is null or a.status = p_status
  ), '[]'::jsonb);
end;
$$;

create or replace function public.admin_decide_creator_application(
  p_application_id uuid,
  p_accept         boolean,
  p_reason         text default null,
  p_commission_bp  integer default null
)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_app    public.creator_applications;
  v_reason text := nullif(btrim(coalesce(p_reason, '')), '');
  v_bp     int := coalesce(p_commission_bp, app.setting_int('creator_default_commission_bp', 7000));
begin
  perform app.require_admin();
  select * into v_app from public.creator_applications where id = p_application_id for update;
  if not found then
    raise exception 'application not found' using errcode = 'WL404';
  end if;
  if v_app.status <> 'pending' then
    raise exception 'already decided' using errcode = 'WL409', hint = 'decided';
  end if;
  if not p_accept and v_reason is null then
    raise exception 'reason required' using errcode = '22023', hint = 'reason';
  end if;
  if v_bp not between 0 and 10000 then
    raise exception 'invalid commission' using errcode = '22023', hint = 'commission';
  end if;

  update public.creator_applications
     set status = case when p_accept then 'accepted' else 'rejected' end::public.creator_application_status,
         reject_reason = case when p_accept then null else v_reason end,
         decided_by = auth.uid(),
         decided_at = now()
   where id = p_application_id;

  if p_accept then
    insert into public.creators (profile_id, display_name, commission_bp, application_id)
    values (v_app.profile_id, v_app.display_name, v_bp, v_app.id)
    on conflict (profile_id) do update
      set display_name = excluded.display_name, application_id = excluded.application_id;
  end if;
end;
$$;

create or replace function public.admin_set_creator_commission(p_profile_id uuid, p_commission_bp integer)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  if p_commission_bp is null or p_commission_bp not between 0 and 10000 then
    raise exception 'invalid commission' using errcode = '22023', hint = 'commission';
  end if;
  update public.creators set commission_bp = p_commission_bp where profile_id = p_profile_id;
  if not found then
    raise exception 'creator not found' using errcode = 'WL404';
  end if;
end;
$$;

revoke all on function public.apply_as_creator(text, text, integer, text, boolean, boolean) from public, anon;
revoke all on function public.get_my_creator_status() from public, anon;
revoke all on function public.admin_list_creator_applications(public.creator_application_status) from public, anon;
revoke all on function public.admin_decide_creator_application(uuid, boolean, text, integer) from public, anon;
revoke all on function public.admin_set_creator_commission(uuid, integer) from public, anon;
grant execute on function public.apply_as_creator(text, text, integer, text, boolean, boolean) to authenticated;
grant execute on function public.get_my_creator_status() to authenticated;
grant execute on function public.admin_list_creator_applications(public.creator_application_status) to authenticated;
grant execute on function public.admin_decide_creator_application(uuid, boolean, text, integer) to authenticated;
grant execute on function public.admin_set_creator_commission(uuid, integer) to authenticated;

-- ---------------------------------------------------------------------------
-- Datenexport (DSGVO) um Creator-Daten ergänzen
-- ---------------------------------------------------------------------------
alter function public.export_my_data() rename to export_my_data_v1;
alter function public.export_my_data_v1() set schema app;
revoke all on function app.export_my_data_v1() from public, anon, authenticated;

create or replace function public.export_my_data()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_main uuid := app.my_main_profile_id();
begin
  return app.export_my_data_v1() || jsonb_build_object(
    'creator_applications', (select coalesce(jsonb_agg(to_jsonb(a) - 'decided_by' order by a.created_at), '[]'::jsonb)
                             from public.creator_applications a where a.profile_id = v_main),
    'creator', (select to_jsonb(c) from public.creators c where c.profile_id = v_main)
  );
end;
$$;
revoke all on function public.export_my_data() from public, anon;
grant execute on function public.export_my_data() to authenticated;
