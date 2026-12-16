-- Woher kommt ein Wunsch? (Profile ohne App)
begin;
create extension if not exists pgtap with schema extensions;
select plan(14);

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
create function pg_temp.item(p_title text) returns table (source text, source_name text, added_by_name text, added_by_me boolean)
language sql as $$
  select i.source, i.source_name, i.added_by_name, i.added_by_me
  from public.get_wishlist_items((select id from public.get_wishlists(pg_temp.id('mama')) limit 1)) i
  where i.title = p_title
$$;

select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
insert into ids (k, id) select 'mama', (public.create_contact_profile('Mama')).id;
select public.add_custom_wish((select id from public.get_wishlists(pg_temp.id('mama')) limit 1), 'Gartenschere');
insert into ids (k, id) select 'item', id from public.wishlist_items
  where wishlist_id = (select id from public.get_wishlists(pg_temp.id('mama')) limit 1);

select is((select added_by_name || '|' || added_by_me::text from pg_temp.item('Gartenschere')), 'Anna|true',
  'wer eingetragen hat, wird automatisch gemerkt');
select is((select source from pg_temp.item('Gartenschere')), null, 'Herkunft noch offen');
select lives_ok(format('select public.set_wish_source(%L, %L)', pg_temp.id('item'), 'said'),
  'Anna: "Mama hat es mir gesagt"');
select is((select source from pg_temp.item('Gartenschere')), 'said', 'Herkunft gespeichert');
select throws_ok(format('select public.set_wish_source(%L, %L)', pg_temp.id('item'), 'other'),
  '22023', null, 'bei "jemand anderes" ist der Name Pflicht');
select throws_ok(format('select public.set_wish_source(%L, %L)', pg_temp.id('item'), 'geraten'),
  '22023', null, 'nur bekannte Herkunft');
select throws_ok(format('select public.set_wish_source(%L, %L, %L)', pg_temp.id('item'), 'other', repeat('x', 61)),
  '22023', null, 'Name höchstens 60 Zeichen');

-- Mitpflegerin David sieht, dass Anna es eingetragen hat, und kann ändern
update ids set t = public.create_profile_invite(pg_temp.id('mama')) where k = 'mama';
select pg_temp.login('a0000000-0000-4000-8000-000000000003');  -- David
select public.accept_profile_invite(pg_temp.tok('mama'));
select is((select added_by_name || '|' || added_by_me::text || '|' || source from pg_temp.item('Gartenschere')),
  'Anna|false|said', 'David sieht: "Mama hat es Anna gesagt"');
select lives_ok(format('select public.set_wish_source(%L, %L, %L)', pg_temp.id('item'), 'other', ' Sybille '),
  'David korrigiert: Sybille hat es gesagt');
select is((select source || '|' || source_name from pg_temp.item('Gartenschere')), 'other|Sybille',
  '"Sybille hat es Anna gesagt"');
select lives_ok(format('select public.set_wish_source(%L, %L, %L)', pg_temp.id('item'), 'noticed', 'egal'),
  'mitbekommen braucht keinen Namen');
select is((select source || '|' || coalesce(source_name, '-') from pg_temp.item('Gartenschere')), 'noticed|-',
  'Name wird dabei verworfen');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
select throws_ok(format('select public.set_wish_source(%L, %L)', pg_temp.id('item'), 'said'),
  'WL404', null, 'andere können nichts ändern');

-- Eigene Liste: Besucher sehen keine Herkunft
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select public.set_wish_source((select wi.id from public.wishlist_items wi
                               join public.wishlists wl on wl.id = wi.wishlist_id
                               where wl.profile_id = pg_temp.pid('anna') limit 1), 'noticed');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select is((select count(*)::int from public.get_wishlist_items(
             (select wl.id from public.wishlists wl join public.wishlist_items wi on wi.wishlist_id = wl.id
              where wl.profile_id = pg_temp.pid('anna') and wi.source is not null limit 1)) i
           where i.source is not null or i.added_by_name is not null), 0,
  'Besucher sehen weder Herkunft noch wer eingetragen hat');

select pg_temp.logout();
select * from finish();
rollback;
