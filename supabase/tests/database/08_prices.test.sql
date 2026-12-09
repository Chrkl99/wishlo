-- Meilenstein 6: Preisvergleich (Cache, Abrufsperre, Limit, Klicks, Rechte)
begin;
create extension if not exists pgtap with schema extensions;
select plan(35);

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

create function pg_temp.as_service() returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('role', 'service_role')::text, true);
  execute 'set local role service_role';
end $$;
-- Cache eines Produkts künstlich altern lassen
create function pg_temp.age(p_product uuid, p_hours int) returns void language sql security definer as $$
  update public.offers set fetched_at = now() - make_interval(hours => p_hours) where product_id = p_product;
  update public.offer_fetches set fetched_at = now() - make_interval(hours => p_hours),
                                  started_at = now() - make_interval(hours => p_hours)
  where product_id = p_product;
$$;
create function pg_temp.fetch_state(p_product uuid) returns text language sql security definer as $$
  select status from public.offer_fetches where product_id = p_product and country = 'DE'
$$;

-- ---------------------------------------------------------------------------
-- Lesen: sortiert nach Gesamtpreis inkl. Versand, ohne Links
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
create temp table espresso as select * from public.get_offers('c0000000-0000-4000-8000-000000000001');
select is((select count(*)::int from espresso), 2, 'Zwei Angebote für die Espressomaschine');
select is((select merchant from espresso limit 1), 'Shop Süd',
  'Günstigster Gesamtpreis zuerst (124,99 € + 4,95 € Versand < 129,99 € frei Haus)');
select is((select total_cents from espresso limit 1), 12994, 'Gesamtpreis in Cent');
select is((select bool_or(is_stale) from espresso), false, 'Frisch abgerufen: nicht veraltet');
select is(public.request_offer_refresh('c0000000-0000-4000-8000-000000000001'), 'fresh',
  'Gültiger Cache: kein neuer Abruf');
select throws_ok($$ select public.request_offer_refresh('c0000000-0000-4000-8000-0000000000ff') $$,
  'WL404', null, 'Unbekanntes Produkt');
select throws_ok($$ select public.request_offer_refresh('c0000000-0000-4000-8000-000000000001', 'D1') $$,
  '22023', null, 'Ungültiges Land');

-- ---------------------------------------------------------------------------
-- Abgelaufener Cache: genau ein Abruf, Preis ab bleibt sichtbar
-- ---------------------------------------------------------------------------
select pg_temp.age('c0000000-0000-4000-8000-000000000001', 7);
select is((select bool_and(is_stale) from public.get_offers('c0000000-0000-4000-8000-000000000001')), true,
  'Nach 7 Stunden gelten die Angebote als veraltet');
select is((select total_cents from public.product_best_prices
           where product_id = 'c0000000-0000-4000-8000-000000000001'), 12994,
  '"Preis ab" zeigt weiter den zuletzt bekannten Preis');
select is(public.request_offer_refresh('c0000000-0000-4000-8000-000000000001'), 'claimed',
  'Anna löst die Aktualisierung aus');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');  -- David
select is(public.request_offer_refresh('c0000000-0000-4000-8000-000000000001'), 'busy',
  'Gleichzeitige Anfrage von David wartet auf den laufenden Abruf');

-- Nur das Backend speichert Angebote
select throws_ok($$ select public.store_offers('c0000000-0000-4000-8000-000000000001', 'DE', 'mock', '[]') $$,
  '42501', null, 'Die App kann keine Angebote speichern');
select throws_ok($$ insert into public.offers (product_id, merchant, price_cents, url)
                    values ('c0000000-0000-4000-8000-000000000001', 'Fake', 1, 'https://x.example') $$,
  '42501', null, 'Auch nicht direkt in die Tabelle');
select throws_ok($$ select * from public.offer_clicks $$, '42501', null, 'Klickzähler sind nicht lesbar');
select throws_ok($$ select * from public.offer_fetches $$, '42501', null, 'Abrufstand ist nicht lesbar');

-- ---------------------------------------------------------------------------
-- Speichern (Service-Rolle): prüft, ersetzt, merkt sich Fehler
-- ---------------------------------------------------------------------------
select pg_temp.as_service();
select throws_ok($$ select public.store_offers('c0000000-0000-4000-8000-000000000001', 'DE', 'mock',
  '[{"merchant":"Shop","price_cents":100,"url":"http://unsicher.example/p"}]') $$,
  '22023', null, 'Nur https-Links');
select throws_ok($$ select public.store_offers('c0000000-0000-4000-8000-000000000001', 'DE', 'mock',
  '[{"merchant":"Shop","price_cents":-5,"url":"https://shop.example/p"}]') $$,
  '22023', null, 'Keine negativen Preise');
select throws_ok($$ select public.store_offers('c0000000-0000-4000-8000-000000000001', 'DE', 'mock',
  (select jsonb_agg(jsonb_build_object('merchant', 'S' || g, 'price_cents', g, 'url', 'https://s.example/' || g))
   from generate_series(1, 31) g)) $$,
  '22023', null, 'Höchstens 30 Angebote je Produkt');
select is(public.store_offers('c0000000-0000-4000-8000-000000000001', 'DE', 'mock', '[
  {"merchant":"Kaffeewelt","price_cents":11999,"shipping_cents":0,"currency":"EUR","delivery_time":"1–2 Tage",
   "url":"https://kaffeewelt.example/p/1","affiliate_url":"https://partner.example/c?id=1"},
  {"merchant":"Shop Nord","price_cents":12999,"shipping_cents":0,"url":"https://nord.example/p/1"},
  {"merchant":"Shop Süd","price_cents":11899,"shipping_cents":495,"url":"https://sued.example/p/1"}
]'), 3, 'Drei neue Angebote gespeichert');
select is(pg_temp.fetch_state('c0000000-0000-4000-8000-000000000001'), 'ok', 'Abrufstand: ok');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');
create temp table espresso2 as select * from public.get_offers('c0000000-0000-4000-8000-000000000001');
grant select on espresso2 to anon;
select is((select count(*)::int from espresso2), 3, 'Alte Angebote wurden ersetzt');
select is((select merchant from espresso2 limit 1), 'Kaffeewelt', 'Neuer Bestpreis 119,99 €');
select is((select bool_or(is_stale) from espresso2), false, 'Wieder frisch');
select is((select total_cents from public.product_best_prices
           where product_id = 'c0000000-0000-4000-8000-000000000001'), 11999, '"Preis ab" folgt dem neuen Bestpreis');

-- Fehler beim nächsten Abruf: alte Angebote bleiben
select pg_temp.as_service();
select is(public.store_offers('c0000000-0000-4000-8000-000000000001', 'DE', 'mock', null, 'timeout'), 0,
  'Fehler wird vermerkt');
select is(pg_temp.fetch_state('c0000000-0000-4000-8000-000000000001'), 'error', 'Abrufstand: error');
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((select count(*)::int from public.get_offers('c0000000-0000-4000-8000-000000000001')), 3,
  'Nach einem Fehler bleiben die letzten Angebote sichtbar');

-- ---------------------------------------------------------------------------
-- Limit je Konto und Stunde
-- ---------------------------------------------------------------------------
select pg_temp.logout();
update public.app_settings set value = '1'::jsonb where key = 'offer_refreshes_per_hour';
select pg_temp.age('c0000000-0000-4000-8000-000000000003', 7);
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.request_offer_refresh('c0000000-0000-4000-8000-000000000003') $$,
  'WL429', null, 'Über dem Stundenlimit gibt es keinen weiteren Abruf');

-- ---------------------------------------------------------------------------
-- Klick auf ein Angebot: Link + anonymer Zähler (auch aus der Web-Ansicht)
-- ---------------------------------------------------------------------------
select pg_temp.as_anon();
select is(public.open_offer((select id from espresso2 where merchant = 'Kaffeewelt'), 'web'),
  'https://partner.example/c?id=1', 'Gast bekommt den Affiliate-Link');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select is(public.open_offer((select id from espresso2 where merchant = 'Shop Nord')),
  'https://nord.example/p/1', 'Ohne Affiliate-Link der normale Link');
select throws_ok($$ select public.open_offer(gen_random_uuid()) $$, 'WL404', null, 'Ersetztes Angebot: WL404');
select throws_ok($$ select public.open_offer((select id from espresso2 limit 1), 'bot') $$,
  '22023', null, 'Unbekannte Quelle');
select pg_temp.logout();
select is((select sum(clicks)::int from public.offer_clicks
           where product_id = 'c0000000-0000-4000-8000-000000000001'), 2,
  'Zwei Klicks gezählt, ohne Konto oder Profil');

-- Anonym keine Angebote; angemeldet nennt die geteilte Liste den günstigsten Händler
select pg_temp.as_anon();
select throws_ok($$ select * from public.get_offers('c0000000-0000-4000-8000-000000000001') $$,
  '42501', null, 'Anonym gibt es keine Angebotsliste');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select is(
  (select i -> 'best_offer' ->> 'merchant'
   from jsonb_array_elements(public.get_shared_wishlist('seed-share-token-ben-birthday-2027-0123456789abcdef') -> 'items') i
   where i -> 'product' ->> 'id' = 'c0000000-0000-4000-8000-000000000004'),
  'Spielwelt', 'Geteilte Liste nennt den günstigsten Händler');

select * from finish();
rollback;
