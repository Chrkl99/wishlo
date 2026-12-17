-- Gemeinsame Listen mit Datum, eigene Einträge ohne Link, Folgen, Profilkopf.
begin;
create extension if not exists pgtap with schema extensions;
select plan(31);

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


create temp table ids (k text primary key, id uuid);
grant all on ids to authenticated, anon, service_role;
create function pg_temp.id(p_k text) returns uuid language sql as $$ select id from ids where k = p_k $$;

-- ---------------------------------------------------------------------------
-- Gemeinsame Liste mit Datum und Partnerin
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
insert into ids select 'hochzeit', public.create_wishlist(pg_temp.pid('anna'), 'Hochzeit', null, 50000,
                                                           '2027-06-12', array[pg_temp.pid('carla')]);
select is((select event_date from public.get_wishlists(pg_temp.pid('anna')) where id = pg_temp.id('hochzeit')),
  '2027-06-12'::date, 'Datum gespeichert');
select is((select partners -> 0 ->> 'name' from public.get_wishlists(pg_temp.pid('anna')) where id = pg_temp.id('hochzeit')),
  'Carla', 'Partnerin gespeichert');
select throws_ok(format('select public.create_wishlist(%L, %L, null, null, null, array[%L]::uuid[])',
                        pg_temp.pid('anna'), 'Mit Eva', pg_temp.pid('eva')),
  'WL404', null, 'Partner nur aus dem Freundeskreis');
select throws_ok(format('select public.create_wishlist(%L, %L, null, null, null, array[%L]::uuid[])',
                        pg_temp.pid('anna'), 'Mit mir', pg_temp.pid('anna')),
  'WL404', null, 'nicht mit sich selbst');
select throws_ok($$ insert into public.wishlist_partners (wishlist_id, profile_id)
                    values (pg_temp.id('hochzeit'), pg_temp.pid('david')) $$,
  '42501', null, 'Partner nur über die Backend-Funktion');

-- Eigener Wunsch ohne Link
insert into ids select 'kino', public.add_custom_wish(pg_temp.id('hochzeit'), '  Kinogutschein  ', 'für zwei', 2500);
select is((select title || '|' || price_from_cents || '|' || is_custom from public.get_wishlist_items(pg_temp.id('hochzeit'))
           where item_id = pg_temp.id('kino')), 'Kinogutschein|2500|true', 'eigener Wunsch mit geschätztem Preis');
select throws_ok(format('select public.add_custom_wish(%L, %L)', pg_temp.id('hochzeit'), '   '),
  '22023', null, 'Titel ist Pflicht');
insert into ids select 'kino_product', product_id from public.wishlist_items where id = pg_temp.id('kino');
select throws_ok(format('insert into public.wishlist_items (wishlist_id, product_id) values (%L, %L)',
                        'e0000000-0000-4000-8000-000000000001', pg_temp.id('kino_product')),
  'WL404', null, 'eigener Eintrag nur in Listen des eigenen Profils');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla (Partnerin)
select ok(exists (select 1 from public.get_wishlists(pg_temp.pid('carla')) where id = pg_temp.id('hochzeit')),
  'gemeinsame Liste erscheint auch bei der Partnerin');
select throws_ok(format('select public.update_wishlist(%L, %L)', pg_temp.id('hochzeit'), 'Umbenannt'),
  '42501', null, 'bearbeiten nur über das Profil der Liste');

-- David reserviert, die Partnerin sieht es nicht (Empfängerseite)
select pg_temp.login('a0000000-0000-4000-8000-000000000003');  -- David
select lives_ok(format('select public.reserve_wishlist_item(%L)', pg_temp.id('kino')), 'David reserviert');
select is((select status from public.get_wishlist_items(pg_temp.id('hochzeit')) where item_id = pg_temp.id('kino')),
  'reserved_by_me', 'David sieht seine Reservierung');
select ok((select count(*) from public.products where id = pg_temp.id('kino_product')) = 1,
  'Freund sieht das eigene Produkt');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
select is((select status from public.get_wishlist_items(pg_temp.id('hochzeit')) where item_id = pg_temp.id('kino')),
  null, 'Partnerin sieht keine Reservierung');
select is((select count(*)::int from public.reservations r join public.wishlist_items wi on wi.id = r.wishlist_item_id
           where wi.wishlist_id = pg_temp.id('hochzeit')), 0, 'auch nicht direkt in der Tabelle');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');  -- Eva (fremd)
select is((select count(*)::int from public.products where id = pg_temp.id('kino_product')), 0,
  'Fremde sehen eigene Produkte privater Profile nicht');

-- Bearbeiten: Datum ändern, Partnerin entfernen
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select lives_ok(format('select public.update_wishlist(%L, %L, null, 40000, %L, %L::uuid[])',
                       pg_temp.id('hochzeit'), 'Hochzeit 2027', '2027-07-01', '{}'),
  'Liste bearbeiten');
select is((select title || '|' || budget_cents || '|' || event_date || '|' || jsonb_array_length(partners)
           from public.get_wishlists(pg_temp.pid('anna')) where id = pg_temp.id('hochzeit')),
  'Hochzeit 2027|40000|2027-07-01|0', 'Änderungen übernommen');

-- Eintrag löschen räumt das eigene Produkt auf
select pg_temp.logout();
delete from public.wishlist_items where id = pg_temp.id('kino');
select is((select count(*)::int from public.products where id = pg_temp.id('kino_product')), 0,
  'eigenes Produkt verschwindet mit dem letzten Eintrag');

-- ---------------------------------------------------------------------------
-- Eigener Eintrag bei "Hab ich schon"
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
insert into ids select 'nudel', public.add_custom_owned(pg_temp.pid('anna'), 'Nudelmaschine von Oma');
select is((select is_custom from public.get_owned_products(pg_temp.pid('anna')) where product_id = pg_temp.id('nudel')),
  true, 'erscheint unter "Hab ich schon"');
select throws_ok(format('select public.add_custom_owned(%L, %L)', pg_temp.pid('carla'), 'Fremd'),
  '42501', null, 'nur für eigene Profile');

-- ---------------------------------------------------------------------------
-- Folgen und Profilkopf
-- ---------------------------------------------------------------------------
select lives_ok(format('select public.set_follow(%L, false)', pg_temp.pid('eva')), 'Entfolgen');
select is((public.get_profile_overview(pg_temp.pid('eva')) ->> 'is_following')::boolean, false, 'folgt nicht mehr');
select lives_ok(format('select public.set_follow(%L, true)', pg_temp.pid('eva')), 'Folgen');
select is((public.get_profile_overview(pg_temp.pid('eva')) ->> 'is_following')::boolean, true, 'folgt wieder');
select is((public.get_profile_overview(pg_temp.pid('eva')) ->> 'follower_count')::int, 2, 'Anna und Carla folgen Eva');
select throws_ok(format('select public.set_follow(%L, true)', pg_temp.pid('anna')), 'WL404', null, 'sich selbst nicht');
select throws_ok(format('select public.set_follow(%L, true)', 'b0000000-0000-4000-8000-0000000000b1'),
  'WL404', null, 'Kinderprofilen kann man nicht folgen');
select is((public.get_profile_overview(pg_temp.pid('anna')) ->> 'friend_count')::int, 2, 'Anna hat 2 Freunde');
select is(public.get_profile_overview('b0000000-0000-4000-8000-0000000000b1') -> 'manager_names', '["Anna"]'::jsonb,
  'Eltern sehen, wer Ben mitpflegt');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select is(public.get_profile_overview(pg_temp.pid('anna')) -> 'manager_names', 'null'::jsonb,
  'bei Hauptprofilen keine Liste');

select * from finish();
rollback;
