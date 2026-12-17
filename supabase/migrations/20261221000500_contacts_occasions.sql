-- =============================================================================
-- Profile ohne App (Kontakte) mit Mitpflegen per Link, eigene Anlässe und
-- Anlassliste (Geburtstage der Freunde, eigene Anlässe, Listen mit Datum).
-- =============================================================================

-- ---------------------------------------------------------------------------
-- 1. Kontakte: wie Kinderprofile ohne Login, nur für ihre Pfleger sichtbar,
--    nie öffentlich, kein Handle (bestehende Constraints greifen).
-- ---------------------------------------------------------------------------
create or replace function app.check_profile_manager()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.role = 'co_parent' and not exists (
    select 1 from public.profiles where id = new.profile_id and type in ('child', 'contact')
  ) then
    raise exception 'co_parent is only allowed for child and contact profiles' using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

drop policy "owner deletes child profile" on public.profiles;
create policy "owner deletes child profile" on public.profiles
  for delete to authenticated using (type in ('child', 'contact') and account_id = auth.uid());

create or replace function public.create_contact_profile(
  p_name          text,
  p_birth_day     smallint default null,
  p_birth_month   smallint default null,
  p_avatar_preset text default null
)
returns public.profiles
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_profile public.profiles;
begin
  if auth.uid() is null or app.my_main_profile_id() is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if char_length(btrim(coalesce(p_name, ''))) not between 1 and 80 then
    raise exception 'name required' using errcode = '22023', hint = 'name';
  end if;
  if (select count(*) from public.profiles where account_id = auth.uid() and type = 'contact') >= 50 then
    raise exception 'too many contacts' using errcode = 'WL429';
  end if;
  insert into public.profiles (account_id, type, name, birth_day, birth_month, visibility, avatar_preset, onboarded_at)
  values (auth.uid(), 'contact', btrim(p_name), p_birth_day, p_birth_month, 'link', p_avatar_preset, now())
  returning * into v_profile;
  return v_profile;
end;
$$;

-- Mitpflegen per Link: Token wird nur als Hash gespeichert, 14 Tage gültig,
-- einmal einlösbar.
create table public.profile_invites (
  id          uuid primary key default gen_random_uuid(),
  profile_id  uuid not null references public.profiles (id) on delete cascade,
  created_by  uuid not null references public.accounts (id) on delete cascade,
  token_hash  text not null unique,
  expires_at  timestamptz not null default now() + interval '14 days',
  used_by     uuid references public.accounts (id) on delete set null,
  used_at     timestamptz,
  created_at  timestamptz not null default now()
);
create index profile_invites_profile_idx on public.profile_invites (profile_id);
alter table public.profile_invites enable row level security;
-- Pfleger sehen offene Einladungen (ohne Token); Schreiben nur über die Funktionen
create policy "managers see invites" on public.profile_invites for select to authenticated
  using (app.is_profile_manager(profile_id));
revoke all on public.profile_invites from anon;
revoke insert, update, delete on public.profile_invites from authenticated;

create or replace function public.create_profile_invite(p_profile_id uuid)
returns text
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_token text := replace(replace(rtrim(encode(extensions.gen_random_bytes(24), 'base64'), '='), '+', '-'), '/', '_');
begin
  if not app.is_profile_manager(p_profile_id)
     or not exists (select 1 from public.profiles where id = p_profile_id and type in ('child', 'contact')) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if (select count(*) from public.profile_invites
      where created_by = auth.uid() and created_at > now() - interval '1 day') >= 20 then
    raise exception 'too many invites' using errcode = 'WL429';
  end if;
  insert into public.profile_invites (profile_id, created_by, token_hash)
  values (p_profile_id, auth.uid(), encode(extensions.digest(v_token, 'sha256'), 'hex'));
  return v_token;
end;
$$;

create or replace function public.accept_profile_invite(p_token text)
returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_inv public.profile_invites;
begin
  if auth.uid() is null or app.my_main_profile_id() is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  select * into v_inv from public.profile_invites
  where token_hash = encode(extensions.digest(coalesce(p_token, ''), 'sha256'), 'hex')
  for update;
  if not found or v_inv.expires_at < now()
     or (v_inv.used_at is not null and v_inv.used_by is distinct from auth.uid()) then
    raise exception 'invite not found' using errcode = 'WL404';
  end if;
  if not app.is_profile_manager(v_inv.profile_id) then
    insert into public.profile_managers (profile_id, account_id, role)
    values (v_inv.profile_id, auth.uid(), 'co_parent');
  end if;
  update public.profile_invites set used_by = auth.uid(), used_at = coalesce(used_at, now()) where id = v_inv.id;
  return v_inv.profile_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- 2. Eigene Anlässe (z. B. Hochzeitstag der Eltern), privat für ihr Konto
-- ---------------------------------------------------------------------------
create table public.occasions (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid not null references public.profiles (id) on delete cascade,  -- Hauptprofil
  profile_id  uuid references public.profiles (id) on delete cascade,           -- für wen (optional)
  name        text not null check (char_length(name) between 1 and 80),
  title       text not null check (char_length(title) between 1 and 80),
  day         smallint not null check (day between 1 and 31),
  month       smallint not null check (month between 1 and 12),
  yearly      boolean not null default true,
  year        smallint check (year between 1900 and 2200),
  created_at  timestamptz not null default now(),
  constraint once_needs_year check (yearly or year is not null),
  constraint valid_date check (make_date(coalesce(year, 2000), month, day) is not null)
);
create index occasions_owner_idx on public.occasions (owner_id);
create trigger occasions_main_owner before insert or update on public.occasions
  for each row execute function app.require_main_profile('owner_id');
alter table public.occasions enable row level security;
create policy "own occasions" on public.occasions for select to authenticated
  using (app.is_my_main_profile(owner_id));
create policy "add occasion" on public.occasions for insert to authenticated
  with check (app.is_my_main_profile(owner_id) and (profile_id is null or app.can_view_profile(profile_id)));
create policy "remove occasion" on public.occasions for delete to authenticated
  using (app.is_my_main_profile(owner_id));
revoke all on public.occasions from anon;
revoke update on public.occasions from authenticated;

create or replace function app.clean_occasion()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.name := btrim(new.name);
  new.title := btrim(new.title);
  if (select count(*) from public.occasions where owner_id = new.owner_id) >= 200 then
    raise exception 'too many occasions' using errcode = 'WL429';
  end if;
  return new;
end;
$$;
create trigger occasions_clean before insert on public.occasions
  for each row execute function app.clean_occasion();

create or replace function public.add_occasion(p_name text, p_title text, p_day smallint, p_month smallint,
                                               p_profile_id uuid default null, p_yearly boolean default true,
                                               p_year smallint default null)
returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  if app.my_main_profile_id() is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if p_profile_id is not null and not app.can_view_profile(p_profile_id) then
    raise exception 'profile not found' using errcode = 'WL404';
  end if;
  insert into public.occasions (owner_id, profile_id, name, title, day, month, yearly, year)
  values (app.my_main_profile_id(), p_profile_id, p_name, p_title, p_day, p_month,
          coalesce(p_yearly, true), p_year)
  returning id into v_id;
  return v_id;
end;
$$;

-- Anlassliste: Geburtstage von Freunden und meinen Profilen (Kinder,
-- Kontakte), eigene Anlässe und Listen mit Datum von Freunden.
create or replace function public.get_occasions()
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
    select jsonb_agg(x.j) from (
      -- Geburtstage: Freunde und Profile, die ich pflege (ohne mich selbst)
      select jsonb_build_object('id', 'bday-' || p.id, 'kind', 'birthday', 'name', p.name,
                                'profile_id', p.id, 'avatar_preset', p.avatar_preset,
                                'day', p.birth_day, 'month', p.birth_month, 'yearly', true) as j
      from public.profiles p
      where p.birth_day is not null and p.id <> v_me
        and (p.id in (select app.friend_ids(v_me)) or app.is_profile_manager(p.id))
        and app.can_view_profile(p.id)
      union all
      select jsonb_build_object('id', o.id, 'kind', 'custom', 'is_custom', true, 'name', o.name,
                                'title', o.title, 'profile_id', o.profile_id,
                                'avatar_preset', (select avatar_preset from public.profiles where id = o.profile_id),
                                'day', o.day, 'month', o.month, 'yearly', o.yearly, 'year', o.year)
      from public.occasions o
      where o.owner_id = v_me
        and (o.yearly or make_date(o.year, o.month, o.day) >= current_date)
      union all
      -- Listen mit Datum (z. B. Hochzeit) von Freunden, die ich sehen darf
      select jsonb_build_object('id', 'list-' || w.id, 'kind', 'list', 'name',
                                p.name || coalesce((select string_agg(' & ' || pp.name, '' order by wp.created_at)
                                                    from public.wishlist_partners wp
                                                    join public.profiles pp on pp.id = wp.profile_id
                                                    where wp.wishlist_id = w.id), ''),
                                'title', w.title, 'profile_id', p.id, 'avatar_preset', p.avatar_preset,
                                'day', extract(day from w.event_date)::int, 'month', extract(month from w.event_date)::int,
                                'yearly', false, 'year', extract(year from w.event_date)::int, 'list_id', w.id)
      from public.wishlists w
      join public.profiles p on p.id = w.profile_id
      where w.event_date >= current_date and p.id <> v_me
        and not exists (select 1 from public.wishlist_partners wp where wp.wishlist_id = w.id and wp.profile_id = v_me)
        and app.can_view_wishlist(w.id)
        and (p.id in (select app.friend_ids(v_me)) or app.is_profile_manager(p.id))
    ) x
  ), '[]'::jsonb);
end;
$$;


-- ---------------------------------------------------------------------------
-- 3. Bestehende Regeln für Kontakte anpassen
-- ---------------------------------------------------------------------------
-- Vollständiger Geburtstag ist nur bei Kindern Pflicht (Altersgruppe)
alter table public.profiles drop constraint child_full_birthday;
alter table public.profiles
  add constraint child_full_birthday check (
    type <> 'child' or deleted_at is not null
    or (birth_day is not null and birth_month is not null and birth_year is not null));

-- Vorschläge auch für Kontakte (Erwachsene ohne Altersgruppe)
create or replace function app.suggestions_for(p_target uuid, p_limit int default 10)
returns table (product_id uuid, score int, reason jsonb)
language sql
stable
security definer
set search_path = ''
as $$
  with t as (select * from public.profiles where id = p_target),
  mine as (
    select r.product_id, r.type, r.satisfaction,
           coalesce(p.category_slug, (select v.category_slug from public.videos v where v.id = r.video_id)) as cat,
           lower(p.brand) as brand
    from public.reactions r join public.products p on p.id = r.product_id
    where r.profile_id = p_target and r.type in ('like', 'wish', 'owned')
  ),
  cand as (
    select distinct on (pr.id) pr.id, coalesce(pr.category_slug, v.category_slug) as cat, lower(pr.brand) as brand
    from public.products pr
    join public.videos v on v.product_id = pr.id and v.status = 'live' and not v.is_ad
    cross join t
    where pr.id not in (select m.product_id from mine m)
      and (t.type <> 'child' or (t.age_group is not null and t.age_group = any (v.age_groups)))
    order by pr.id, v.published_at desc nulls last
  ),
  scored as (
    select c.id,
      (select count(distinct m.product_id)::int from mine m
       where m.cat = c.cat and (m.type <> 'owned' or not app.is_unhappy(m.satisfaction))) as same,
      exists (select 1 from public.profile_interests pi where pi.profile_id = p_target and pi.category_slug = c.cat)
        as interest,
      c.brand is not null and exists (select 1 from mine m where m.brand = c.brand) as brand_match,
      c.cat, c.brand
    from cand c
  )
  select s.id,
    (case when s.interest then 2 else 0 end) + least(s.same, 3) + (case when s.brand_match then 1 else 0 end),
    case
      when s.same > 0 then jsonb_build_object('code', 'similar_likes', 'count', s.same, 'category', s.cat)
      when s.interest then jsonb_build_object('code', 'interest', 'category', s.cat)
      else jsonb_build_object('code', 'brand', 'brand',
                              (select p.brand from public.products p where p.id = s.id))
    end
  from scored s
  where (case when s.interest then 2 else 0 end) + least(s.same, 3) + (case when s.brand_match then 1 else 0 end) >= 2
  order by 2 desc, s.id
  limit least(greatest(coalesce(p_limit, 10), 1), 50);
$$;

-- Kontoloeschung: Kontakte gehen wie Kinderprofile an einen weiteren Pfleger
create or replace function public.delete_account(p_account_id uuid)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_blockers jsonb;
  v_child    record;
  v_co       uuid;
  v_group    record;
  v_profile  record;
  v_first    bigint;
begin
  if not exists (select 1 from public.accounts where id = p_account_id) then
    raise exception 'account not found' using errcode = 'WL404';
  end if;
  v_blockers := app.deletion_blockers(p_account_id);
  if jsonb_array_length(v_blockers) > 0 then
    raise exception 'account has active gift groups' using errcode = 'WL409', hint = 'blocked';
  end if;

  -- 1. Dateien vormerken (Avatare, eigene Chat-Medien, Videos bei Mux)
  select coalesce(max(id), 0) into v_first from public.media_cleanup;
  insert into public.media_cleanup (bucket, path)
  select o.bucket_id, o.name
  from storage.objects o
  where (o.bucket_id = 'avatars' and (storage.foldername(o.name))[1] = p_account_id::text)
     or (o.bucket_id = 'chat-media' and o.owner_id = p_account_id::text);
  insert into public.media_cleanup (mux_asset_id)
  select v.stream_id
  from public.videos v
  join public.profiles p on p.id = v.creator_profile_id
  where p.account_id = p_account_id and v.stream_id is not null;

  -- 2. Kinderprofile und Kontakte mit weiterem Pfleger an diesen übergeben
  for v_child in
    select p.id from public.profiles p where p.account_id = p_account_id and p.type in ('child', 'contact')
  loop
    select pm.account_id into v_co
    from public.profile_managers pm
    where pm.profile_id = v_child.id and pm.account_id <> p_account_id
    order by pm.created_at
    limit 1;
    if v_co is not null then
      update public.profiles set account_id = v_co where id = v_child.id;
      delete from public.profile_managers where profile_id = v_child.id and account_id = p_account_id;
      update public.profile_managers set role = 'owner' where profile_id = v_child.id and account_id = v_co;
    end if;
  end loop;

  -- 3. Eigene Nachrichten für alle leeren
  update public.messages m
  set deleted_at = coalesce(m.deleted_at, now()), body = null, media_path = null,
      shared_video_id = null, shared_product_id = null
  from public.profiles p
  where p.account_id = p_account_id and m.sender_profile_id = p.id
    and (m.deleted_at is null or m.body is not null or m.media_path is not null);

  -- 4. Organisierte Gruppen ohne Geld abbrechen (Mitglieder werden benachrichtigt)
  for v_group in
    select g.id from public.gift_groups g
    join public.profiles op on op.id = g.organizer_profile_id
    where op.account_id = p_account_id and g.status in ('open', 'funded')
  loop
    perform app.close_group(v_group.id, 'cancelled');
  end loop;

  -- 5. Mitgliedschaften ohne Zahlung verlassen
  delete from public.group_members gm
  using public.profiles p
  where p.account_id = p_account_id and gm.profile_id = p.id and gm.role = 'member'
    and not exists (select 1 from public.payments pa where pa.member_id = gm.id);

  -- 6. Profile mit Geldspuren als Platzhalter behalten, den Rest löschen
  for v_profile in
    select p.id from public.profiles p
    where p.account_id = p_account_id
      and (exists (select 1 from public.gift_groups g
                   where g.recipient_profile_id = p.id or g.organizer_profile_id = p.id)
           or exists (select 1 from public.group_members gm where gm.profile_id = p.id)
           or exists (select 1 from public.payouts po where po.organizer_profile_id = p.id))
  loop
    perform app.tombstone_profile(v_profile.id);
  end loop;
  delete from public.profiles where account_id = p_account_id;

  -- 7. Login entfernen (löscht accounts und alles Übrige per Kaskade)
  delete from auth.users where id = p_account_id;

  return jsonb_build_object(
    'cleanup', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'bucket', c.bucket, 'path', c.path,
                                                           'mux_asset_id', c.mux_asset_id) order by c.id), '[]'::jsonb)
                from public.media_cleanup c where c.id > v_first));
end;
$$;

revoke all on function public.create_contact_profile(text, smallint, smallint, text) from public, anon;
revoke all on function public.create_profile_invite(uuid) from public, anon;
revoke all on function public.accept_profile_invite(text) from public, anon;
revoke all on function public.get_occasions() from public, anon;
revoke all on function public.add_occasion(text, text, smallint, smallint, uuid, boolean, smallint) from public, anon;
grant execute on function public.create_contact_profile(text, smallint, smallint, text) to authenticated;
grant execute on function public.create_profile_invite(uuid) to authenticated;
grant execute on function public.accept_profile_invite(text) to authenticated;
grant execute on function public.get_occasions() to authenticated;
grant execute on function public.add_occasion(text, text, smallint, smallint, uuid, boolean, smallint) to authenticated;
