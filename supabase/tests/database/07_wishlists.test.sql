-- Meilenstein 5: Wunschprofil, Kinderlisten, Reservieren, Teilen-Link
begin;
create extension if not exists pgtap with schema extensions;
select plan(51);

create function pg_temp.login(p_account uuid) returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', p_account, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';
end $$;
create function pg_temp.as_anon() returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('role', 'anon')::text, true);
  execute 'set local role anon';
end $$;
create function pg_temp.logout() returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', '', true);
end $$;
create function pg_temp.pid(p_handle text) returns uuid language sql security definer as $$
  select id from public.profiles where handle = p_handle
$$;


create function pg_temp.default_list(p_handle text) returns uuid language sql security definer as $$
  select w.id from public.wishlists w join public.profiles p on p.id = w.profile_id
  where p.handle = p_handle and w.kind = 'default'
$$;
create function pg_temp.item(p_list uuid, p_product text) returns uuid language sql security definer as $$
  select id from public.wishlist_items where wishlist_id = p_list and product_id = p_product::uuid
$$;

-- ---------------------------------------------------------------------------
-- Inhaberin sieht ihre Wünsche, aber nie den Status
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
create temp table anna_own as select * from public.get_wishlist_items(pg_temp.default_list('anna'));
select is((select count(*)::int from anna_own), 2, 'Anna sieht ihre zwei Wünsche');
select is((select count(*)::int from anna_own where status is not null or reserved_by_name is not null), 0,
  'Anna sieht bei keinem Wunsch, ob er reserviert ist');
select is((select priority from anna_own where product_id = 'c0000000-0000-4000-8000-000000000001'), 2::smallint,
  'Priorität "wünsche ich mir sehr" kommt mit');
select is((public.get_profile_overview(pg_temp.pid('anna')) ->> 'views_30d')::int, 0,
  'Noch niemand hat Annas Wünsche angesehen');

-- Überraschung lässt sich für Hauptprofile nicht abschalten
update public.wishlists set surprise_mode = false where id = pg_temp.default_list('anna');
select pg_temp.logout();
select is((select surprise_mode from public.wishlists where id = pg_temp.default_list('anna')), true,
  'Hauptprofil bleibt immer im Überraschungsmodus');

-- ---------------------------------------------------------------------------
-- Carla schaut Annas Wünsche an und reserviert
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
create temp table carla_view as select * from public.get_wishlist_items(pg_temp.default_list('anna'));
select is((select status from carla_view where product_id = 'c0000000-0000-4000-8000-000000000002'), 'reserved_by_me',
  'Carla sieht ihre eigene Reservierung');
select is((select status from carla_view where product_id = 'c0000000-0000-4000-8000-000000000001'), 'free',
  'Die Espressomaschine ist frei');
select is((select price_from_cents from carla_view where product_id = 'c0000000-0000-4000-8000-000000000001'), 12499,
  'Preis ab = niedrigster aktueller Preis der Links (ohne Versand)');
select is((public.get_profile_overview(pg_temp.pid('anna')) ->> 'views_30d'), null,
  'Besucher sehen den Aufrufzähler nicht');

-- Filter
select is((select count(*)::int from public.get_wishlist_items(pg_temp.default_list('anna'), p_category => 'books')), 1,
  'Filter Kategorie');
select is((select count(*)::int from public.get_wishlist_items(pg_temp.default_list('anna'), p_price_range => 'r100_250')), 1,
  'Filter Preisspanne (Espressomaschine 124,99 €)');
select is((select count(*)::int from public.get_wishlist_items(pg_temp.default_list('anna'), p_occasion => 'christmas')), 2,
  'Anlass "egal" passt zu jedem Filter');

select lives_ok(
  format('select public.reserve_wishlist_item(%L)', pg_temp.item(pg_temp.default_list('anna'), 'c0000000-0000-4000-8000-000000000001')),
  'Carla reserviert die Espressomaschine');
select throws_ok(
  format('select public.reserve_wishlist_item(%L)', pg_temp.item(pg_temp.default_list('anna'), 'c0000000-0000-4000-8000-000000000001')),
  'WL409', null, 'Doppelt reservieren geht nicht');

select pg_temp.login('a0000000-0000-4000-8000-000000000003');  -- David
select is((select reserved_by_name from public.get_wishlist_items(pg_temp.default_list('anna'))
           where product_id = 'c0000000-0000-4000-8000-000000000001'), 'Carla',
  'Andere Schenkende sehen, wer reserviert hat');
select throws_ok(
  format('select public.cancel_reservation(%L)', pg_temp.item(pg_temp.default_list('anna'), 'c0000000-0000-4000-8000-000000000001')),
  'WL404', null, 'David kann Carlas Reservierung nicht zurücknehmen');
select throws_ok(
  $$ select * from public.get_wishlist_items('e0000000-0000-4000-8000-000000000001') $$,
  'WL404', null, 'Bens Liste ist ohne Link für David unsichtbar');

select pg_temp.login('a0000000-0000-4000-8000-000000000004');  -- Eva
select throws_ok(
  format('select * from public.get_wishlist_items(%L)', pg_temp.default_list('anna')),
  'WL404', null, 'Eva (keine Freundin) sieht Annas Wünsche nicht');
select throws_ok(
  format('select public.get_profile_overview(%L)', pg_temp.pid('anna')),
  'WL404', null, 'und auch ihr Profil nicht');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
select is((public.get_profile_overview(pg_temp.pid('anna')) ->> 'views_30d')::int, 2,
  'Anna sieht, dass zwei Personen hineingeschaut haben');
select is((select count(*)::int from public.get_wishlist_items(pg_temp.default_list('anna')) where status is not null), 0,
  'auch nach neuen Reservierungen keinen Status');
select throws_ok(
  format('select public.reserve_wishlist_item(%L)', pg_temp.item(pg_temp.default_list('anna'), 'c0000000-0000-4000-8000-000000000001')),
  'WL404', null, 'Eigene Wünsche kann man nicht reservieren');

-- ---------------------------------------------------------------------------
-- Eltern: Kinderliste mit Status und Namen
-- ---------------------------------------------------------------------------
create temp table ben_view as select * from public.get_wishlist_items('e0000000-0000-4000-8000-000000000001');
select is((select reserved_by_name from ben_view where product_id = 'c0000000-0000-4000-8000-000000000004'), 'Oma Gerda',
  'Anna sieht auf Bens Liste, dass Oma Gerda die Feuerwehr kauft');
select lives_ok(
  format('select public.reserve_wishlist_item(%L)', pg_temp.item('e0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000005')),
  'Eltern dürfen auf der Kinderliste selbst reservieren');
select is((select count(*)::int from public.get_owned_products(pg_temp.pid('anna'))), 1,
  '"Hab ich schon" listet den Rucksack');

-- Einstellungen am Wunsch, ausblenden, Reihenfolge
update public.wishlist_items set note = '  in Blau  ', occasion = 'birthday', hidden = true
where id = pg_temp.item(pg_temp.default_list('anna'), 'c0000000-0000-4000-8000-000000000002');
select is((select note from public.wishlist_items
           where id = pg_temp.item(pg_temp.default_list('anna'), 'c0000000-0000-4000-8000-000000000002')), 'in Blau',
  'Notiz wird bereinigt gespeichert');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
select is((select count(*)::int from public.get_wishlist_items(pg_temp.default_list('anna'))), 1,
  'Ausgeblendete Wünsche sehen Besucher nicht');
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((select count(*)::int from public.get_wishlist_items(pg_temp.default_list('anna'))), 2,
  'Anna sieht sie weiterhin');

select lives_ok(
  format('select public.reorder_wishlist(%L, array[%L, %L]::uuid[])', pg_temp.default_list('anna'),
    pg_temp.item(pg_temp.default_list('anna'), 'c0000000-0000-4000-8000-000000000002'),
    pg_temp.item(pg_temp.default_list('anna'), 'c0000000-0000-4000-8000-000000000001')),
  'Reihenfolge ändern');
select is((select product_id from public.get_wishlist_items(pg_temp.default_list('anna')) limit 1),
  'c0000000-0000-4000-8000-000000000002'::uuid, 'Neue Reihenfolge gilt');

-- Wunsch löschen = Reaktion "wish" zurücknehmen (das Like bleibt)
delete from public.wishlist_items where id = pg_temp.item(pg_temp.default_list('anna'), 'c0000000-0000-4000-8000-000000000002');
select is((select count(*)::int from public.reactions
           where profile_id = pg_temp.pid('anna') and product_id = 'c0000000-0000-4000-8000-000000000002' and type = 'wish'), 0,
  'Gelöschter Wunsch nimmt auch die Reaktion "wish" zurück');

-- Eigene Listen
select throws_ok(
  format($$ insert into public.wishlists (profile_id, kind, title) values (%L, 'custom', '  ') $$, pg_temp.pid('anna')),
  '22023', null, 'Eigene Liste braucht einen Titel');
create temp table xmas as
  select public.create_wishlist('b0000000-0000-4000-8000-0000000000b1', 'Weihnachten', 'christmas', 2500) as id;
select is(public.add_to_wishlist((select id from xmas),
            array['c0000000-0000-4000-8000-000000000004', 'c0000000-0000-4000-8000-000000000005']::uuid[]), 2,
  'Zweite Liste für Ben mit zwei Wünschen');
select is((select count(*)::int from public.get_wishlists('b0000000-0000-4000-8000-0000000000b1')), 3,
  'Ben hat jetzt drei Listen (Standard, Geburtstag, Weihnachten)');
select throws_ok(
  $$ update public.wishlists set kind = 'default' where id = (select id from xmas) $$,
  '42501', null, 'Art der Liste ist fest');

-- ---------------------------------------------------------------------------
-- Teilen-Link: ohne Konto nur Vorschau, mit Konto alles und Reservieren
-- ---------------------------------------------------------------------------
select pg_temp.as_anon();
create temp table preview as select public.get_shared_wishlist('seed-share-token-ben-birthday-2027-0123456789abcdef') as j;
select is((select (j ->> 'preview')::boolean from preview), true, 'Ohne Konto: Vorschau');
select is((select count(*)::int from preview, jsonb_array_elements(j -> 'items') i
           where i ? 'status' or i ? 'price_from_cents' or i ? 'note' or i ? 'best_offer'), 0,
  'Vorschau ohne Status, Preise, Notizen und Shop-Links');
select is((select count(*)::int from preview, jsonb_array_elements(j -> 'items') i
           where i -> 'product' ->> 'title' is not null), 2, 'Vorschau zeigt Titel (und Bilder) aller Wünsche');
select is((select j -> 'wishlist' ->> 'budget_cents' from preview), null, 'Kein Budget in der Vorschau');
select throws_ok(
  format($$ select public.reserve_shared_list_item('seed-share-token-ben-birthday-2027-0123456789abcdef', %L) $$,
    pg_temp.item('e0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000005')),
  '42501', null, 'Ohne Konto kein Reservieren');

-- David ist nicht mit Anna befreundet, hat aber den Link
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
create temp table full_view as select public.get_shared_wishlist('seed-share-token-ben-birthday-2027-0123456789abcdef') as j;
select is((select (j ->> 'preview')::boolean from full_view), false, 'Mit Konto: volle Ansicht');
select is((select (j ->> 'can_reserve')::boolean from full_view), true, 'David darf reservieren');
select is((select i ->> 'reserved_by_name' from full_view, jsonb_array_elements(j -> 'items') i
           where i -> 'product' ->> 'id' = 'c0000000-0000-4000-8000-000000000004'), 'Oma Gerda',
  'David sieht, wer schon reserviert hat');
select ok((select (i ->> 'price_from_cents') is not null from full_view, jsonb_array_elements(j -> 'items') i
           where i -> 'product' ->> 'id' = 'c0000000-0000-4000-8000-000000000004'), 'Mit Konto gibt es Preise');
select throws_ok(
  format($$ select public.reserve_shared_list_item('seed-share-token-ben-birthday-2027-0123456789abcdef', %L) $$,
    pg_temp.item('e0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000005')),
  'WL409', null, 'Schon reserviert (von Anna)');

select pg_temp.logout();
delete from public.reservations where wishlist_item_id = pg_temp.item('e0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000005');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select lives_ok(
  format($$ select public.reserve_shared_list_item('seed-share-token-ben-birthday-2027-0123456789abcdef', %L) $$,
    pg_temp.item('e0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000005')),
  'David reserviert per Link');
select is((select i ->> 'status' from jsonb_array_elements(public.get_shared_wishlist('seed-share-token-ben-birthday-2027-0123456789abcdef') -> 'items') i
           where i -> 'product' ->> 'id' = 'c0000000-0000-4000-8000-000000000005'), 'reserved_by_me',
  'David sieht seine Reservierung');

-- Anna (Mutter) sieht Davids Namen, reserviert aber nicht über den Link
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((select i ->> 'reserved_by_name' from jsonb_array_elements(public.get_shared_wishlist('seed-share-token-ben-birthday-2027-0123456789abcdef') -> 'items') i
           where i -> 'product' ->> 'id' = 'c0000000-0000-4000-8000-000000000005'), 'David',
  'Eltern sehen, dass David es kauft');
select is((public.get_shared_wishlist('seed-share-token-ben-birthday-2027-0123456789abcdef') ->> 'can_reserve')::boolean, false, 'Eltern reservieren nicht per Link');

select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select lives_ok(
  format($$ select public.cancel_reservation(%L) $$,
    pg_temp.item('e0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000005')),
  'David nimmt seine Reservierung zurück');

select pg_temp.logout();
update public.wishlists set share_expires_at = now() - interval '1 minute'
where id = 'e0000000-0000-4000-8000-000000000001';
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select throws_ok(
  format($$ select public.reserve_shared_list_item('seed-share-token-ben-birthday-2027-0123456789abcdef', %L) $$,
    pg_temp.item('e0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000005')),
  'WL404', null, 'Abgelaufener Link: kein Reservieren mehr');

select * from finish();
rollback;
