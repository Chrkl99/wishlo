-- =============================================================================
-- Meilenstein 2: Onboarding, Profile, Kinderprofile, Freundschaften, Avatare
-- =============================================================================

create extension if not exists unaccent with schema extensions;

-- ---------------------------------------------------------------------------
-- Profile: Onboarding-Status, gezeichnete Avatare, Regeln für Kinder
-- ---------------------------------------------------------------------------
alter table public.profiles
  add column onboarded_at timestamptz,
  add column avatar_preset text check (avatar_preset ~ '^[a-z0-9_]{1,30}$'),
  -- Kinder: nur gezeichnete Avatare, kein Foto (SPEC: Avatar statt Foto)
  add constraint child_no_photo check (type = 'main' or avatar_url is null),
  -- Kinder: vollständiger Geburtstag, damit die Alterskategorie stimmt
  add constraint child_full_birthday check (
    type = 'main' or (birth_day is not null and birth_month is not null and birth_year is not null)
  );

insert into public.app_settings (key, value) values
  ('friend_requests_per_day', '20'::jsonb),
  ('onboarding_min_interests', '3'::jsonb),
  ('onboarding_max_interests', '5'::jsonb)
on conflict (key) do nothing;

-- Alterskategorie aus dem Geburtstag (0–2, 3–5, 6–9, 10–13, 14–17; sonst null)
create or replace function app.age_group_for(
  p_day smallint, p_month smallint, p_year smallint, p_ref date default current_date
)
returns public.age_group
language plpgsql
immutable
set search_path = ''
as $$
declare
  v_age int;
begin
  if p_day is null or p_month is null or p_year is null then
    return null;
  end if;
  v_age := extract(year from age(p_ref, make_date(p_year, p_month, p_day)))::int;
  return case
    when v_age < 0 then null
    when v_age <= 2 then 'age_0_2'
    when v_age <= 5 then 'age_3_5'
    when v_age <= 9 then 'age_6_9'
    when v_age <= 13 then 'age_10_13'
    when v_age <= 17 then 'age_14_17'
    else null
  end::public.age_group;
end;
$$;

-- age_group wird immer von der Datenbank gesetzt; onboarded_at nur per RPC.
create or replace function app.guard_profile_fields()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.type = 'child' then
    new.age_group := app.age_group_for(new.birth_day, new.birth_month, new.birth_year);
  else
    new.age_group := null;
  end if;
  -- Kinderprofile brauchen kein Onboarding
  if tg_op = 'INSERT' and new.type = 'child' then
    new.onboarded_at := coalesce(new.onboarded_at, now());
  end if;
  if app.is_client_call() then
    if tg_op = 'INSERT' then
      if new.type = 'main' then
        new.onboarded_at := null;
      end if;
    elsif new.onboarded_at is distinct from old.onboarded_at then
      raise exception 'onboarding is completed via complete_onboarding()'
        using errcode = 'insufficient_privilege';
    end if;
  end if;
  return new;
end;
$$;

create trigger profiles_guard_fields
  before insert or update on public.profiles
  for each row execute function app.guard_profile_fields();

-- Bestehende Daten nachziehen
update public.profiles set age_group = age_group where type = 'child';
update public.profiles set onboarded_at = now() where type = 'child' and onboarded_at is null;

-- Täglich Alterskategorien aktualisieren (Kinder werden älter)
create or replace function app.refresh_age_groups()
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  update public.profiles p
     set age_group = app.age_group_for(p.birth_day, p.birth_month, p.birth_year)
   where p.type = 'child'
     and p.age_group is distinct from app.age_group_for(p.birth_day, p.birth_month, p.birth_year);
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

create extension if not exists pg_cron;
select cron.schedule('refresh-age-groups', '15 3 * * *', 'select app.refresh_age_groups()');

-- ---------------------------------------------------------------------------
-- @Benutzername
-- ---------------------------------------------------------------------------
create or replace function app.handle_base(p_name text)
returns text
language plpgsql
stable
set search_path = ''
as $$
declare
  v text;
begin
  v := lower(coalesce(p_name, ''));
  v := replace(replace(replace(replace(v, 'ä', 'ae'), 'ö', 'oe'), 'ü', 'ue'), 'ß', 'ss');
  v := regexp_replace(extensions.unaccent(v), '[^a-z0-9_.]', '', 'g');
  v := left(v, 20);
  if char_length(v) < 3 then
    v := rpad(v, 3, '_');
  end if;
  return v;
end;
$$;

create or replace function app.generate_unique_handle(p_name text)
returns text
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_base text := app.handle_base(p_name);
  v_candidate text := v_base;
  v_try int := 0;
begin
  while exists (select 1 from public.profiles where handle = v_candidate::extensions.citext) loop
    v_try := v_try + 1;
    v_candidate := left(v_base, 20) || (floor(random() * power(10, least(2 + v_try / 5, 6))))::int::text;
    if v_try > 50 then
      raise exception 'could not generate handle';
    end if;
  end loop;
  return v_candidate;
end;
$$;

-- Ist ein @Benutzername gültig und frei (eigener zählt als frei)?
create or replace function public.is_handle_available(p_handle text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select p_handle ~ '^[a-z0-9_.]{3,30}$'
     and not exists (
       select 1 from public.profiles p
       where p.handle = p_handle::extensions.citext
         and p.id is distinct from app.my_main_profile_id()
     );
$$;

-- ---------------------------------------------------------------------------
-- Onboarding: Name, Geburtstag, 3–5 Interessen in einem Schritt
-- ---------------------------------------------------------------------------
create or replace function app.validate_interests(p_interests text[], p_min int, p_max int)
returns text[]
language plpgsql
stable
set search_path = ''
as $$
declare
  v_clean text[];
begin
  select coalesce(array_agg(distinct i), '{}') into v_clean from unnest(coalesce(p_interests, '{}')) i;
  if cardinality(v_clean) < p_min or cardinality(v_clean) > p_max then
    raise exception 'between % and % interests required', p_min, p_max
      using errcode = '22023', hint = 'invalid_interests';
  end if;
  if exists (select 1 from unnest(v_clean) i where not exists (select 1 from public.categories c where c.slug = i)) then
    raise exception 'unknown interest' using errcode = '22023', hint = 'invalid_interests';
  end if;
  return v_clean;
end;
$$;

create or replace function public.complete_onboarding(
  p_name text,
  p_birth_day smallint,
  p_birth_month smallint,
  p_birth_year smallint default null,
  p_interests text[] default '{}'
)
returns public.profiles
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_profile public.profiles;
  v_interests text[];
  v_min int := (select value::int from public.app_settings where key = 'onboarding_min_interests');
  v_max int := (select value::int from public.app_settings where key = 'onboarding_max_interests');
begin
  select * into v_profile from public.profiles where id = app.my_main_profile_id();
  if not found then
    raise exception 'no main profile' using errcode = 'insufficient_privilege';
  end if;
  if p_birth_day is null or p_birth_month is null then
    raise exception 'birthday (day and month) required' using errcode = '22023', hint = 'invalid_birthday';
  end if;
  if p_birth_year is not null
     and make_date(p_birth_year, p_birth_month, 1) > current_date then
    raise exception 'birthday in the future' using errcode = '22023', hint = 'invalid_birthday';
  end if;
  v_interests := app.validate_interests(p_interests, coalesce(v_min, 3), coalesce(v_max, 5));

  update public.profiles
     set name = trim(p_name),
         birth_day = p_birth_day,
         birth_month = p_birth_month,
         birth_year = p_birth_year,
         handle = coalesce(handle, app.generate_unique_handle(p_name)::extensions.citext),
         onboarded_at = coalesce(onboarded_at, now())
   where id = v_profile.id
   returning * into v_profile;

  delete from public.profile_interests where profile_id = v_profile.id;
  insert into public.profile_interests (profile_id, category_slug)
  select v_profile.id, unnest(v_interests);

  return v_profile;
end;
$$;

-- Interessen eines eigenen/verwalteten Profils ersetzen (0–5 für Kinder, 3–5 für Hauptprofile)
create or replace function public.set_profile_interests(p_profile_id uuid, p_interests text[])
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_type public.profile_type;
  v_interests text[];
begin
  if not app.is_profile_manager(p_profile_id) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  select type into v_type from public.profiles where id = p_profile_id;
  v_interests := app.validate_interests(p_interests, case when v_type = 'main' then 3 else 0 end, 5);
  delete from public.profile_interests where profile_id = p_profile_id;
  insert into public.profile_interests (profile_id, category_slug)
  select p_profile_id, unnest(v_interests);
end;
$$;

-- ---------------------------------------------------------------------------
-- Kinderprofil anlegen (atomar mit Interessen)
-- ---------------------------------------------------------------------------
create or replace function public.create_child_profile(
  p_name text,
  p_birth_day smallint,
  p_birth_month smallint,
  p_birth_year smallint,
  p_avatar_preset text default null,
  p_interests text[] default '{}'
)
returns public.profiles
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_profile public.profiles;
  v_interests text[];
begin
  if auth.uid() is null or app.my_main_profile_id() is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if make_date(p_birth_year, p_birth_month, p_birth_day) > current_date
     or app.age_group_for(p_birth_day, p_birth_month, p_birth_year) is null then
    raise exception 'child must be between 0 and 17 years old' using errcode = '22023', hint = 'invalid_birthday';
  end if;
  v_interests := app.validate_interests(p_interests, 0, 5);

  insert into public.profiles (account_id, type, name, birth_day, birth_month, birth_year, visibility, avatar_preset, onboarded_at)
  values (auth.uid(), 'child', trim(p_name), p_birth_day, p_birth_month, p_birth_year, 'link', p_avatar_preset, now())
  returning * into v_profile;

  insert into public.profile_interests (profile_id, category_slug)
  select v_profile.id, unnest(v_interests);

  return v_profile;
end;
$$;

-- ---------------------------------------------------------------------------
-- Freundschaften: Suche, Anfrage (mit Ratenbegrenzung), Antwort, Entfernen
-- Direkte Schreibzugriffe auf friendships gibt es nicht mehr, nur diese RPCs.
-- Fehlercodes: WL404 = nicht gefunden, WL429 = zu viele Anfragen
-- ---------------------------------------------------------------------------
drop policy "send friend request" on public.friendships;
drop policy "update own friendship" on public.friendships;

create or replace function app.is_blocked_between(p_a uuid, p_b uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.blocks b
    where (b.blocker_id = p_a and b.blocked_id = p_b) or (b.blocker_id = p_b and b.blocked_id = p_a)
  ) or exists (
    select 1 from public.friendships f
    where f.status = 'blocked'
      and least(f.profile_a, f.profile_b) = least(p_a, p_b)
      and greatest(f.profile_a, f.profile_b) = greatest(p_a, p_b)
  );
$$;

-- Beziehung aus meiner Sicht: friend / outgoing / incoming / none
create or replace function app.relation_to(p_other uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((
    select case
      when f.status = 'accepted' then 'friend'
      when f.status = 'pending' and f.profile_a = app.my_main_profile_id() then 'outgoing'
      when f.status = 'pending' then 'incoming'
    end
    from public.friendships f
    where least(f.profile_a, f.profile_b) = least(p_other, app.my_main_profile_id())
      and greatest(f.profile_a, f.profile_b) = greatest(p_other, app.my_main_profile_id())
      and f.status <> 'blocked'
  ), 'none');
$$;

-- Suche nach Name oder @Benutzername. Nur Hauptprofile, die nicht "nur per Link"
-- sind; gibt nur öffentliche Basisdaten zurück. Nie Kinder.
create or replace function public.search_profiles(p_query text)
returns table (
  profile_id uuid,
  name text,
  handle text,
  avatar_url text,
  avatar_preset text,
  relation text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_me uuid := app.my_main_profile_id();
  v_q text := lower(trim(both from ltrim(trim(coalesce(p_query, '')), '@')));
begin
  if v_me is null or char_length(v_q) < 2 then
    return;
  end if;
  v_q := replace(replace(replace(v_q, '\', '\\'), '%', '\%'), '_', '\_');
  return query
    select p.id, p.name, p.handle::text, p.avatar_url, p.avatar_preset, app.relation_to(p.id)
    from public.profiles p
    where p.type = 'main'
      and p.id <> v_me
      and p.onboarded_at is not null
      and p.visibility <> 'link'
      and not app.is_blocked_between(p.id, v_me)
      and (p.handle::text like v_q || '%' or lower(p.name) like '%' || v_q || '%')
    order by (p.handle::text = v_q) desc, (p.handle::text like v_q || '%') desc, p.name
    limit 20;
end;
$$;

create or replace function public.send_friend_request(p_profile_id uuid)
returns text
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me uuid := app.my_main_profile_id();
  v_row public.friendships;
  v_limit int := coalesce((select value::int from public.app_settings where key = 'friend_requests_per_day'), 20);
begin
  if v_me is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if p_profile_id is null or p_profile_id = v_me
     or not exists (select 1 from public.profiles where id = p_profile_id and type = 'main')
     or app.is_blocked_between(p_profile_id, v_me) then
    raise exception 'profile not found' using errcode = 'WL404';
  end if;

  select * into v_row from public.friendships f
  where least(f.profile_a, f.profile_b) = least(p_profile_id, v_me)
    and greatest(f.profile_a, f.profile_b) = greatest(p_profile_id, v_me);

  if found then
    if v_row.status = 'pending' and v_row.profile_b = v_me then
      -- Gegenseitige Anfrage = annehmen
      update public.friendships set status = 'accepted'
      where profile_a = v_row.profile_a and profile_b = v_row.profile_b;
      return 'friend';
    end if;
    return app.relation_to(p_profile_id);
  end if;

  if (select count(*) from public.friendships
      where profile_a = v_me and created_at > now() - interval '1 day') >= v_limit then
    raise exception 'too many friend requests' using errcode = 'WL429';
  end if;

  insert into public.friendships (profile_a, profile_b, status) values (v_me, p_profile_id, 'pending');
  return 'outgoing';
end;
$$;

create or replace function public.respond_friend_request(p_profile_id uuid, p_accept boolean)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me uuid := app.my_main_profile_id();
begin
  if p_accept then
    update public.friendships set status = 'accepted'
    where profile_a = p_profile_id and profile_b = v_me and status = 'pending';
  else
    delete from public.friendships
    where profile_a = p_profile_id and profile_b = v_me and status = 'pending';
  end if;
  if not found then
    raise exception 'request not found' using errcode = 'WL404';
  end if;
end;
$$;

-- Freundschaft beenden oder eigene Anfrage zurückziehen
create or replace function public.remove_friend(p_profile_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me uuid := app.my_main_profile_id();
begin
  delete from public.friendships f
  where least(f.profile_a, f.profile_b) = least(p_profile_id, v_me)
    and greatest(f.profile_a, f.profile_b) = greatest(p_profile_id, v_me)
    and f.status in ('accepted', 'pending');
  if not found then
    raise exception 'friendship not found' using errcode = 'WL404';
  end if;
end;
$$;

-- RPC-Rechte: nur angemeldete Nutzer
do $$
declare
  f text;
begin
  foreach f in array array[
    'public.is_handle_available(text)',
    'public.complete_onboarding(text, smallint, smallint, smallint, text[])',
    'public.set_profile_interests(uuid, text[])',
    'public.create_child_profile(text, smallint, smallint, smallint, text, text[])',
    'public.search_profiles(text)',
    'public.send_friend_request(uuid)',
    'public.respond_friend_request(uuid, boolean)',
    'public.remove_friend(uuid)'
  ] loop
    execute format('revoke execute on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end;
$$;
grant execute on all functions in schema app to authenticated, anon, service_role;

-- ---------------------------------------------------------------------------
-- Storage: Profilbilder (nur Hauptprofile; Kinder nutzen gezeichnete Avatare)
-- Pfad: avatars/<account_id>/<datei>. Öffentlich lesbar über nicht erratbare URL.
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', true, 5242880, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy "avatar read own folder" on storage.objects
  for select to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "avatar upload own folder" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "avatar update own folder" on storage.objects
  for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "avatar delete own folder" on storage.objects
  for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);
