-- Profile ohne App (mitpflegen per Link) und Anlässe.
begin;
create extension if not exists pgtap with schema extensions;
select plan(27);

create function pg_temp.login(p_account uuid) returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', p_account, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';
end $$;
create function pg_temp.anon() returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('role', 'anon')::text, true);
  execute 'set local role anon';
end $$;
create function pg_temp.service() returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('role', 'service_role')::text, true);
  execute 'set local role service_role';
end $$;
create function pg_temp.logout() returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', '', true);
end $$;
create function pg_temp.pid(p_handle text) returns uuid language sql security definer as $$
  select id from public.profiles where handle = p_handle
$$;


create temp table ids (k text primary key, id uuid, t text);
grant all on ids to authenticated, anon, service_role;
create function pg_temp.id(p_k text) returns uuid language sql as $$ select id from ids where k = p_k $$;
create function pg_temp.tok(p_k text) returns text language sql as $$ select t from ids where k = p_k $$;

-- ---------------------------------------------------------------------------
-- Profil ohne App
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
insert into ids (k, id) select 'mama', (public.create_contact_profile('Mama', 14::smallint, 3::smallint, 'tulip')).id;
select is((select type::text || '|' || visibility::text from public.profiles where id = pg_temp.id('mama')),
  'contact|link', 'Kontakt: eigener Typ, nie öffentlich');
select ok(exists (select 1 from public.get_wishlists(pg_temp.id('mama')) where kind = 'default'),
  'mit eigener Wunschliste');
select lives_ok(format('select public.add_custom_wish((select id from public.get_wishlists(%L) limit 1), %L)',
                       pg_temp.id('mama'), 'Neue Gartenschere'),
  'Anna trägt einen Wunsch für Mama ein');
select throws_ok($$ select public.create_contact_profile('   ') $$, '22023', null, 'Name ist Pflicht');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
select is((select count(*)::int from public.profiles where id = pg_temp.id('mama')), 0,
  'andere sehen den Kontakt nicht');
select throws_ok(format('select public.create_profile_invite(%L)', pg_temp.id('mama')),
  '42501', null, 'nur Pfleger laden ein');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');
update ids set t = public.create_profile_invite(pg_temp.id('mama')) where k = 'mama';
select ok(length(pg_temp.tok('mama')) >= 30, 'Einladungslink-Token');
select throws_ok(format('select public.create_profile_invite(%L)', pg_temp.pid('anna')),
  '42501', null, 'Hauptprofile lassen sich nicht mitpflegen');
select is((select count(*)::int from public.profile_invites where token_hash = pg_temp.tok('mama')), 0,
  'Token wird nur als Hash gespeichert');

select pg_temp.login('a0000000-0000-4000-8000-000000000003');  -- David löst ein
select is(public.accept_profile_invite(pg_temp.tok('mama')), pg_temp.id('mama'), 'David pflegt jetzt mit');
select is((select name from public.profiles where id = pg_temp.id('mama')), 'Mama', 'und sieht das Profil');
select is((public.get_profile_overview(pg_temp.id('mama')) ->> 'is_manager')::boolean, true, 'als Pfleger');
select lives_ok(format('select public.accept_profile_invite(%L)', pg_temp.tok('mama')), 'erneut einlösen schadet nicht');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
select throws_ok(format('select public.accept_profile_invite(%L)', pg_temp.tok('mama')),
  'WL404', null, 'eingelöster Link gilt nicht für andere');
select throws_ok($$ select public.accept_profile_invite('falsch') $$, 'WL404', null, 'falscher Link');
select pg_temp.logout();
update public.profile_invites set expires_at = now() - interval '1 minute';
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
update ids set t = public.create_profile_invite(pg_temp.id('mama')) where k = 'mama';
select pg_temp.logout();
update public.profile_invites set expires_at = now() - interval '1 minute' where used_at is null;
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select throws_ok(format('select public.accept_profile_invite(%L)', pg_temp.tok('mama')),
  'WL404', null, 'abgelaufener Link');

-- ---------------------------------------------------------------------------
-- Anlässe
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
insert into public.occasions (owner_id, profile_id, name, title, day, month)
values (pg_temp.pid('anna'), pg_temp.id('mama'), 'Mama', 'Hochzeitstag', 20, 8);
select throws_ok(format($$ insert into public.occasions (owner_id, name, title, day, month)
                           values (%L, 'X', 'Y', 31, 2) $$, pg_temp.pid('anna')),
  '22008', null, 'ungültiges Datum');
select throws_ok(format($$ insert into public.occasions (owner_id, name, title, day, month)
                           values (%L, 'X', 'Y', 1, 2) $$, pg_temp.pid('carla')),
  '42501', null, 'nur eigene Anlässe');
select lives_ok($$ select public.add_occasion('Ben', 'Einschulung', 15::smallint, 8::smallint,
                                               'b0000000-0000-4000-8000-0000000000b1', false, 2027::smallint) $$,
  'einmaliger Anlass per Funktion');
select throws_ok(format($$ insert into public.occasions (owner_id, name, title, day, month, yearly)
                           values (%L, 'X', 'Y', 1, 2, false) $$, pg_temp.pid('anna')),
  '23514', null, 'einmalige Anlässe brauchen ein Jahr');

select ok(exists (select 1 from jsonb_array_elements(public.get_occasions()) o
                  where o ->> 'kind' = 'custom' and o ->> 'title' = 'Hochzeitstag'), 'eigener Anlass');
select ok(exists (select 1 from jsonb_array_elements(public.get_occasions()) o
                  where o ->> 'kind' = 'birthday' and o ->> 'name' = 'Mama'), 'Geburtstag des Kontakts');
select ok(exists (select 1 from jsonb_array_elements(public.get_occasions()) o
                  where o ->> 'kind' = 'birthday' and o ->> 'name' = 'Carla'), 'Geburtstag einer Freundin');
select ok(not exists (select 1 from jsonb_array_elements(public.get_occasions()) o
                      where o ->> 'profile_id' = pg_temp.pid('anna')::text and o ->> 'kind' = 'birthday'),
  'nicht der eigene');

-- Liste mit Datum einer Freundin erscheint als Anlass
select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
insert into ids (k, id) select 'feier', public.create_wishlist(pg_temp.pid('carla'), 'Einweihung', null, null,
                                                                (current_date + 30), array[pg_temp.pid('david')]);
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((select o ->> 'name' from jsonb_array_elements(public.get_occasions()) o
           where o ->> 'list_id' = pg_temp.id('feier')::text), 'Carla & David', 'Liste mit Datum als Anlass');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');  -- David ist Partner
select ok(not exists (select 1 from jsonb_array_elements(public.get_occasions()) o
                      where o ->> 'list_id' = pg_temp.id('feier')::text), 'nicht beim Partner selbst');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla sieht Annas Anlässe nicht
select is((select count(*)::int from public.occasions), 0, 'Anlässe sind privat');

select * from finish();
rollback;
