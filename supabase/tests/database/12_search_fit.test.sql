-- Suche, Produktseite, Freunde-Feed pro Person, Vormerkungen mit Profil,
-- Einschätzung "Könnte das passen?" und Zufriedenheit bei "Hab ich".
begin;
create extension if not exists pgtap with schema extensions;
select plan(67);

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

create temp table v (k text primary key, val text);
grant all on v to authenticated, anon, service_role;
create function pg_temp.put(p_k text, p_v text) returns void language sql as $$
  insert into v values (p_k, p_v) on conflict (k) do update set val = excluded.val
$$;
create function pg_temp.put(p_k text, p_v uuid) returns void language sql as $$
  insert into v values (p_k, p_v::text) on conflict (k) do update set val = excluded.val
$$;
create function pg_temp.get(p_k text) returns text language sql as $$ select val from v where k = p_k $$;
create function pg_temp.gid(p_k text) returns uuid language sql as $$ select val::uuid from v where k = p_k $$;

select pg_temp.logout();
select pg_temp.put('anna', pg_temp.pid('anna'));
select pg_temp.put('carla', pg_temp.pid('carla'));
select pg_temp.put('david', pg_temp.pid('david'));
select pg_temp.put('eva', pg_temp.pid('eva'));
select pg_temp.put('ben', (select id from public.profiles where type = 'child' and name = 'Ben'));

-- Produkte: c…01 Espresso (Anna liked), c…03 Rucksack (Anna hat), c…10 Waffeleisen (Küche),
-- c…14 Sofortbildkamera (Technik), c…11 Stapelturm (3–5 J.), c…12 Detektiv-Set (6–9 J.)

-- ---------------------------------------------------------------------------
-- Zufriedenheit bei "Hab ich"
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select lives_ok($$ select public.rate_owned(pg_temp.gid('anna'), 'c0000000-0000-4000-8000-000000000003', 'happy') $$,
  'Anna bewertet ihren Rucksack');
select throws_ok($$ select public.rate_owned(pg_temp.gid('anna'), 'c0000000-0000-4000-8000-000000000001', 'happy') $$,
  'WL404', null, 'nur was man hat, lässt sich bewerten');
select throws_ok($$ select public.rate_owned(pg_temp.gid('anna'), 'c0000000-0000-4000-8000-000000000003', 'super') $$,
  '22023', null, 'nur happy/okay/unhappy');
select lives_ok($$ select public.rate_owned(pg_temp.gid('anna'), 'c0000000-0000-4000-8000-000000000003', null) $$,
  'Bewertung lässt sich zurücknehmen');
select public.rate_owned(pg_temp.gid('anna'), 'c0000000-0000-4000-8000-000000000003', 'happy');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select throws_ok($$ select public.rate_owned(pg_temp.gid('anna'), 'c0000000-0000-4000-8000-000000000003', 'unhappy') $$,
  '42501', null, 'fremde Bewertung ändern geht nicht');
select is((select satisfaction from public.get_owned_products(pg_temp.gid('anna'))
           where product_id = 'c0000000-0000-4000-8000-000000000003'),
  'happy', 'Freundin sieht Annas Bewertung bei "Hab ich"');
update public.reactions set satisfaction = 'unhappy' where type = 'owned';
select is((select satisfaction from public.get_owned_products(pg_temp.gid('anna'))
           where product_id = 'c0000000-0000-4000-8000-000000000003'),
  'happy', 'Reaktionen lassen sich nicht direkt ändern');

select pg_temp.logout();
select throws_ok($$ update public.reactions set satisfaction = 'happy'
                    where profile_id = pg_temp.gid('anna') and type = 'like' $$,
  '23514', null, 'Bewertung gibt es nur bei "Hab ich"');

-- ---------------------------------------------------------------------------
-- Einschätzung "Könnte das passen?"
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000001', pg_temp.gid('anna')) ->> 'verdict',
  'wished', 'Espresso: steht auf Annas Wunschliste');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000003', pg_temp.gid('anna')) ->> 'verdict',
  'owned', 'Rucksack: hat Anna schon');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000010', pg_temp.gid('anna')) ->> 'verdict',
  'good', 'Waffeleisen: Küche ist Annas Interesse und sie mag Küchensachen');
select ok(public.get_gift_fit('c0000000-0000-4000-8000-000000000010', pg_temp.gid('anna')) -> 'reasons'
          @> '[{"code": "interest", "category": "kitchen"}, {"code": "similar_likes", "count": 1}]',
  'Gründe werden mitgeliefert');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000014', pg_temp.gid('anna')) ->> 'verdict',
  'unlikely', 'Sofortbildkamera: nichts deutet darauf hin');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000014', pg_temp.gid('anna')) ->> 'name',
  'Anna', 'Name für die Anzeige');
select throws_ok($$ select public.get_gift_fit('c0000000-0000-4000-8000-000000000004', pg_temp.gid('ben')) $$,
  'WL404', null, 'Kinder anderer bleiben unsichtbar');
select throws_ok($$ select public.get_gift_fit('c0000000-0000-4000-8000-000000000004', pg_temp.gid('carla')) $$,
  'WL404', null, 'nicht für sich selbst');
select throws_ok($$ select public.get_gift_fit('c0000000-0000-4000-8000-000000000099', pg_temp.gid('anna')) $$,
  'WL404', null, 'unbekanntes Produkt');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000014', pg_temp.gid('eva')) ->> 'verdict',
  'unknown', 'Eva hat noch zu wenig gelikt');

-- "Nicht mein Ding" ist privat und darf die Einschätzung nicht verraten
select pg_temp.logout();
insert into public.reactions (profile_id, product_id, type) values
  (pg_temp.gid('anna'), 'c0000000-0000-4000-8000-000000000014', 'not_interested');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000014', pg_temp.gid('anna')),
  (select public.get_gift_fit('c0000000-0000-4000-8000-000000000014', pg_temp.gid('anna'))),
  'gleiches Ergebnis');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000014', pg_temp.gid('anna')) -> 'reasons',
  '[]'::jsonb, '"nicht mein Ding" fließt nicht ein');

-- Zufriedene Besitzer heben die Einschätzung (anonym, ab 3 Bewertungen)
select pg_temp.logout();
insert into public.reactions (profile_id, product_id, type, satisfaction) values
  (pg_temp.gid('carla'), 'c0000000-0000-4000-8000-000000000014', 'owned', 'happy'),
  (pg_temp.gid('david'), 'c0000000-0000-4000-8000-000000000014', 'owned', 'happy'),
  (pg_temp.gid('eva'),   'c0000000-0000-4000-8000-000000000014', 'owned', 'okay');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000014', pg_temp.gid('anna')) -> 'reasons',
  '[]'::jsonb, '2 von 3 zufrieden reicht nicht für "zufrieden"');
select pg_temp.logout();
update public.reactions set satisfaction = 'happy'
where profile_id = pg_temp.gid('eva') and product_id = 'c0000000-0000-4000-8000-000000000014';
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000014', pg_temp.gid('anna')) ->> 'verdict',
  'maybe', 'alle Besitzer zufrieden: vielleicht');

-- Eltern fürs eigene Kind: Altersgruppe zählt
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000011', pg_temp.gid('ben')) ->> 'verdict',
  'unlikely', 'Stapelturm (3–5 J.) passt nicht zu Ben (6–9 J.)');
select ok(public.get_gift_fit('c0000000-0000-4000-8000-000000000011', pg_temp.gid('ben')) -> 'reasons'
          @> '[{"code": "age_mismatch"}]', 'Grund: Altersgruppe');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000012', pg_temp.gid('ben')) ->> 'verdict',
  'maybe', 'Detektiv-Set: Spiele sind Bens Interesse');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000005', pg_temp.gid('ben')) ->> 'verdict',
  'wished', 'Fernglas steht auf Bens Liste');

-- ---------------------------------------------------------------------------
-- Vormerkungen mit Profil
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select lives_ok($$ insert into public.earmarks (profile_id, product_id, for_profile_id)
                   values (pg_temp.gid('carla'), 'c0000000-0000-4000-8000-000000000009', pg_temp.gid('eva')) $$,
  'für öffentliches Profil vormerken');
select throws_ok($$ insert into public.earmarks (profile_id, product_id, for_profile_id)
                    values (pg_temp.gid('carla'), 'c0000000-0000-4000-8000-000000000004', pg_temp.gid('ben')) $$,
  'WL404', null, 'nicht für fremde Kinder');
select throws_ok($$ insert into public.earmarks (profile_id, product_id, for_profile_id)
                    values (pg_temp.gid('carla'), 'c0000000-0000-4000-8000-000000000004', pg_temp.gid('carla')) $$,
  'WL404', null, 'nicht für sich selbst');
insert into public.earmarks (profile_id, product_id, for_label)
values (pg_temp.gid('carla'), 'c0000000-0000-4000-8000-000000000010', 'Anni');
select pg_temp.put('anni', (select id from public.earmarks where for_label = 'Anni'));
insert into public.earmarks (profile_id, product_id, for_label)
values (pg_temp.gid('carla'), 'c0000000-0000-4000-8000-000000000002', 'Anni (Buch)');
select pg_temp.put('anni2', (select id from public.earmarks where for_label = 'Anni (Buch)'));

select is(jsonb_array_length(public.get_my_earmarks()), 4, 'Carla sieht ihre 4 Vormerkungen');
select is((select e ->> 'for_name' from jsonb_array_elements(public.get_my_earmarks()) e
           where e ->> 'id' = pg_temp.get('anni')), 'Anni', 'freier Name');

select lives_ok($$ select public.link_earmark(pg_temp.gid('anni'), pg_temp.gid('anna')) $$,
  '"Anni" mit Annas Profil verknüpfen');
select is((select e ->> 'for_profile_id' from jsonb_array_elements(public.get_my_earmarks()) e
           where e ->> 'id' = pg_temp.get('anni')), pg_temp.get('anna'), 'jetzt mit Profil');
select public.link_earmark(pg_temp.gid('anni2'), pg_temp.gid('anna'));
select is((select count(*)::int from public.earmarks
           where product_id = 'c0000000-0000-4000-8000-000000000002' and for_profile_id = pg_temp.gid('anna')),
  1, 'doppelte Vormerkung wird zusammengelegt');
select throws_ok($$ select public.link_earmark(pg_temp.gid('anni'), pg_temp.gid('ben')) $$,
  'WL404', null, 'nicht mit fremdem Kind verknüpfen');
select throws_ok($$ update public.earmarks set for_profile_id = pg_temp.gid('ben') where id = pg_temp.gid('anni') $$,
  'WL404', null, 'auch nicht direkt');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is(jsonb_array_length(public.get_my_earmarks()), 0, 'Anna sieht Carlas Vormerkungen nie');
select throws_ok($$ select public.link_earmark(pg_temp.gid('anni'), pg_temp.gid('david')) $$,
  'WL404', null, 'fremde Vormerkung nicht verknüpfbar');
select lives_ok($$ insert into public.earmarks (profile_id, product_id, for_profile_id)
                   values (pg_temp.gid('anna'), 'c0000000-0000-4000-8000-000000000012', pg_temp.gid('ben')) $$,
  'für das eigene Kind vormerken');

-- ---------------------------------------------------------------------------
-- Suche: Personen
-- ---------------------------------------------------------------------------
select is((select relation from public.search_people('car') where profile_id = pg_temp.gid('carla')),
  'friend', 'Anna findet Freundin Carla');
select is((select relation from public.search_people('ben')), 'own_child', 'Anna findet ihr Kind');
select is((select count(*)::int from public.search_people('e')), 0, 'mindestens 2 Zeichen');
select is((select count(*)::int from public.search_people('@eva')), 1, 'mit @ geht auch');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select is((select count(*)::int from public.search_people('ben')), 0, 'Carla findet Ben nicht');

-- ---------------------------------------------------------------------------
-- Suche: Geschenke und Videos
-- ---------------------------------------------------------------------------
select is((select product_id from public.search_gifts('espresso')),
  'c0000000-0000-4000-8000-000000000001'::uuid, 'nach Titel');
select ok(exists (select 1 from public.search_gifts('kaffee') where product_id = 'c0000000-0000-4000-8000-000000000001'),
  'nach Video-Tag');
select is((select product_id from public.search_gifts('4000000000020')),
  'c0000000-0000-4000-8000-000000000002'::uuid, 'nach GTIN');
select is((select price_from_cents from public.search_gifts('espresso')), 12499, 'mit niedrigstem aktuellen Preis');
select is((select video_count from public.search_gifts('Kinder-Fernglas')), 0, 'Video in Prüfung zählt nicht');
select is((select count(*)::int from public.search_gifts('Frühstuck')), 1, 'ohne Umlaute');

select is((select video_id from public.search_videos('wandern')),
  'd0000000-0000-4000-8000-000000000003'::uuid, 'Video nach Tag');
select is((select count(*)::int from public.search_videos('natur')), 0, 'Videos in Prüfung bleiben verborgen');

select pg_temp.anon();
select throws_ok($$ select * from public.search_gifts('espresso') $$, '42501', null, 'ohne Login keine Suche');

-- ---------------------------------------------------------------------------
-- Produktseite
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((public.get_product_page('c0000000-0000-4000-8000-000000000001', pg_temp.gid('anna')) ->> 'liked')::boolean,
  true, 'Anna hat den Espresso gelikt');
select is(jsonb_array_length(public.get_product_page('c0000000-0000-4000-8000-000000000001', pg_temp.gid('anna')) -> 'videos'),
  1, 'ein Video zum Produkt');
select is(public.get_product_page('c0000000-0000-4000-8000-000000000003', pg_temp.gid('anna')) ->> 'my_satisfaction',
  'happy', 'eigene Bewertung');
select is(public.get_product_page('c0000000-0000-4000-8000-000000000003', pg_temp.gid('anna')) ->> 'satisfaction',
  null, 'Zufriedenheit erst ab 3 Bewertungen');
select is(public.get_product_page('c0000000-0000-4000-8000-000000000014', pg_temp.gid('anna')) -> 'satisfaction',
  '{"happy": 3, "okay": 0, "unhappy": 0}'::jsonb, 'Zufriedenheit anonym gezählt');
select is(jsonb_array_length(public.get_product_page('c0000000-0000-4000-8000-000000000006', pg_temp.gid('ben')) -> 'videos'),
  0, 'im Kinderprofil nur Videos der Altersgruppe');
select throws_ok($$ select public.get_product_page('c0000000-0000-4000-8000-000000000001', pg_temp.gid('carla')) $$,
  '42501', null, 'nur für eigene Profile');

-- ---------------------------------------------------------------------------
-- Freunde-Feed für einen bestimmten Freund
-- ---------------------------------------------------------------------------
select ok((select bool_and(friend_profile_id = pg_temp.gid('carla'))
           from public.get_feed(pg_temp.gid('anna'), 'friends', 30, '{}', pg_temp.gid('carla'))),
  'nur Carla');
select ok(exists (select 1 from public.get_feed(pg_temp.gid('anna'), 'friends', 30, '{}', pg_temp.gid('carla'))
                  where video_id = 'd0000000-0000-4000-8000-000000000010' and friend_activity = 'liked'),
  'was Carla gefällt');
select ok(exists (select 1 from public.get_feed(pg_temp.gid('anna'), 'friends', 30, '{}', pg_temp.gid('carla'))
                  where video_id = 'd0000000-0000-4000-8000-000000000003' and friend_activity = 'created'),
  'Carlas Video, auch wenn Anna das Produkt schon hat');
select ok(not exists (select 1 from public.get_feed(pg_temp.gid('anna'), 'friends', 30, '{}', pg_temp.gid('david'))
                      where friend_profile_id <> pg_temp.gid('david')),
  'nur David');
select throws_ok($$ select * from public.get_feed(pg_temp.gid('anna'), 'friends', 10, '{}', pg_temp.gid('eva')) $$,
  'WL404', null, 'nur Freunde');
select throws_ok($$ select * from public.get_feed(pg_temp.gid('anna'), 'for_you', 10, '{}', pg_temp.gid('carla')) $$,
  'WL404', null, 'nur im Tab Freunde');
select ok((select count(*) from public.get_feed(pg_temp.gid('anna'), 'friends', 30)) > 0,
  'ohne Auswahl wie bisher');

select * from finish();
rollback;
