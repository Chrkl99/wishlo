-- Preise aus den Shop-Links (Creator-Programm Schritt 4): täglicher Abruf,
-- nie alter Preis, Preisband, Angebotsliste, Klicks, Rechte
begin;
create extension if not exists pgtap with schema extensions;
select plan(42);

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
create function pg_temp.as_service() returns void language plpgsql as $$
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
-- Abrufstand künstlich altern lassen (Stunden)
create function pg_temp.age(p_video uuid, p_hours int) returns void language sql security definer as $$
  update public.shop_links set fetched_at = now() - make_interval(hours => p_hours),
                               last_attempt_at = now() - make_interval(hours => p_hours)
  where video_id = p_video;
$$;
create function pg_temp.band(p_video uuid) returns text language sql security definer as $$
  select price_band::text from public.videos where id = p_video
$$;
create function pg_temp.link_id(p_url text) returns uuid language sql security definer as $$
  select id from public.shop_links where normalized_url = p_url limit 1
$$;
create function pg_temp.log_count(p_outcome text) returns int language sql security definer as $$
  select count(*)::int from public.price_fetch_log where outcome::text = p_outcome
$$;

-- Seed: Video 1 (Espresso) hat zwei Links: Shop Süd 124,99 € (example.com/a2), Shop Nord 129,99 € (a1).
--       Video 2 (E-Reader) ist gesponsert: Link ohne Preis.

-- ---------------------------------------------------------------------------
-- Preisband
-- ---------------------------------------------------------------------------
select is(
  array[app.price_band_for(2499), app.price_band_for(2500), app.price_band_for(4999), app.price_band_for(5000),
        app.price_band_for(9999), app.price_band_for(10000), app.price_band_for(null)]::text[],
  array['lt_25', 'r25_50', 'r25_50', 'r50_100', 'r50_100', 'gte_100', null],
  'Vier Preisbänder: unter 25, 25–50, 50–100, über 100 €');
select is(pg_temp.band('d0000000-0000-4000-8000-000000000001'), 'gte_100', 'Espresso: über 100 €');
select is(pg_temp.band('d0000000-0000-4000-8000-000000000002'), null, 'Gesponsert: kein Preisband');

-- ---------------------------------------------------------------------------
-- Lesen: Angebotsliste aus den Links, Preise je Video
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
create temp table espresso as select * from public.get_offers('c0000000-0000-4000-8000-000000000001');
select is((select count(*)::int from espresso), 2, 'Zwei Shops für die Espressomaschine');
select is((select merchant || ':' || total_cents from espresso limit 1), 'Shop Süd:12499',
  'Niedrigster Preis zuerst (ohne Versand)');
select is((select bool_or(is_stale) from espresso), false, 'Heute abgerufen: nicht veraltet');
select is((select count(*)::int from public.get_offers('c0000000-0000-4000-8000-000000000002')), 0,
  'Gesponsertes Video liefert keine Preise');

select is(
  (select string_agg(link_position || ':' || merchant || ':' || coalesce(price_cents::text, '-') || ':' || is_today,
                     ' | ' order by link_position)
   from public.get_video_prices('d0000000-0000-4000-8000-000000000001')),
  '1:Shop Süd:12499:true | 2:Shop Nord:12999:true', 'Preise je Video mit "von heute"');
select is(
  (select string_agg(coalesce(price_cents::text, '-'), ',') from public.get_video_prices('d0000000-0000-4000-8000-000000000002')),
  '-', 'Gesponsertes Video: Link ohne Preis');
select is((select count(*)::int from public.get_video_prices('d0000000-0000-4000-8000-000000000005')), 0,
  'Video in Prüfung: fremde Links unsichtbar');

select is(
  (select price_from_cents || ':' || price_merchant || ':' || price_is_today || ':' || price_band
   from public.get_feed(pg_temp.pid('anna'), 'for_you', 30) where video_id = 'd0000000-0000-4000-8000-000000000001'),
  '12499:Shop Süd:true:gte_100', 'Feed: "ab"-Preis mit Shop, Stand und Preisband');
select is(
  (select array_agg(distinct price_band::text) from public.get_feed(pg_temp.pid('anna'), 'for_you', 30,
                                                                     p_budget => '{lt_25}')),
  array['lt_25'], 'Budget-Filter: nur Videos unter 25 €');

-- ---------------------------------------------------------------------------
-- Alter Preis wird nie gezeigt
-- ---------------------------------------------------------------------------
select pg_temp.age('d0000000-0000-4000-8000-000000000001', 30);
select is((select bool_and(is_stale) from public.get_offers('c0000000-0000-4000-8000-000000000001')), true,
  'Gestern abgerufen: "Stand: <Datum>" statt "von heute"');
select is((select bool_or(is_today) from public.get_video_prices('d0000000-0000-4000-8000-000000000001')), false,
  'Video-Preise: nicht von heute');
select pg_temp.age('d0000000-0000-4000-8000-000000000001', 40);
select is((select count(*)::int from public.get_offers('c0000000-0000-4000-8000-000000000001')), 0,
  'Älter als 36 Stunden: kein Preis mehr');
select is((select price_from_cents from public.get_feed(pg_temp.pid('anna'), 'for_you', 30)
           where video_id = 'd0000000-0000-4000-8000-000000000001'), null, 'Feed zeigt keinen alten Preis');
select is((select total_cents from public.product_best_prices
           where product_id = 'c0000000-0000-4000-8000-000000000001'), null, '"Preis ab" verschwindet ebenso');

-- Nur das Backend schreibt
select throws_ok($$ select * from public.price_refresh_claim(10) $$, '42501', null, 'App kann keinen Abruf starten');
select throws_ok($$ select public.price_refresh_store('https://example.com/a2', 'ok', 1, 'EUR') $$,
  '42501', null, 'App kann keine Preise speichern');
select throws_ok($$ update public.shop_links set price_cents = 1 $$, '42501', null, 'Auch nicht direkt');
select throws_ok($$ insert into public.offers (product_id, merchant, price_cents, url)
                    values ('c0000000-0000-4000-8000-000000000001', 'Fake', 1, 'https://x.example') $$,
  '55000', null, 'Angebote sind eine reine Lese-Sicht');
select is((select count(*)::int from public.price_fetch_log), 0, 'Abrufprotokoll nur für Admins');
select throws_ok($$ select * from public.offer_clicks $$, '42501', null, 'Klickzähler sind nicht lesbar');

-- ---------------------------------------------------------------------------
-- Täglicher Abruf (Service-Rolle)
-- ---------------------------------------------------------------------------
select pg_temp.as_service();
create temp table due on commit drop as select * from public.price_refresh_claim(500);
select ok((select count(*) from due where url = 'https://example.com/a2') = 1,
  'Fälliger Link (gestern versucht) wird geholt');
select is((select count(*)::int from due where url = 'https://example.com/b1'), 0,
  'Gesponserte Links werden nicht abgerufen');
select is((select count(*)::int from due where url = 'https://example.com/e1'), 0,
  'Links von Videos in Prüfung werden nicht abgerufen');
select is((select count(*)::int from due), (select count(distinct url)::int from due), 'Jede Adresse nur einmal');
select is((select count(*)::int from public.price_refresh_claim(500) where url = 'https://example.com/a2'), 0,
  'Am selben Tag kein zweiter Abruf');

select is(public.price_refresh_store('https://example.com/a2', 'ok', 11999, 'EUR', 'in_stock', null, 'page', 420), 1,
  'Neuer Preis für einen Link gespeichert');
select is(public.price_refresh_store('https://example.com/a1', 'failed', null, null, 'unknown', 'timeout', 'page', 8000), 1,
  'Fehler wird gespeichert');
select is((select pg_temp.log_count('ok')) || '/' || (select pg_temp.log_count('failed')), '1/1',
  'Beides steht im Abrufprotokoll');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is(
  (select string_agg(link_position || ':' || coalesce(price_cents::text, '-') || ':' || is_today, ' | ' order by link_position)
   from public.get_video_prices('d0000000-0000-4000-8000-000000000001')),
  '1:11999:true | 2:-:false', 'Fehlgeschlagener Link: Preis ausgeblendet');
select is((select price_from_cents from public.get_feed(pg_temp.pid('anna'), 'for_you', 30)
           where video_id = 'd0000000-0000-4000-8000-000000000001'), 11999, 'Feed zeigt den neuen Preis');
select is(pg_temp.band('d0000000-0000-4000-8000-000000000001'), 'gte_100', 'Preisband aktualisiert');

-- Nicht lieferbar: Preis weg, Preisband weg
select pg_temp.as_service();
select is(public.price_refresh_store('https://example.com/a2', 'unavailable', 11999, 'EUR', 'out_of_stock'), 1,
  'Nicht lieferbar gespeichert');
select is(pg_temp.band('d0000000-0000-4000-8000-000000000001'), null, 'Ohne aktuellen Preis kein Preisband');
select is(public.price_refresh_release(array['https://example.com/a1']), 1, 'Nicht geschaffte Links freigeben');

-- ---------------------------------------------------------------------------
-- Klick auf ein Angebot: Link + anonymer Zähler (auch aus der Web-Ansicht)
-- ---------------------------------------------------------------------------
select pg_temp.as_service();
select public.price_refresh_store('https://example.com/a2', 'ok', 11999, 'EUR', 'in_stock');
select pg_temp.as_anon();
select is(public.open_offer(pg_temp.link_id('https://example.com/a2'), 'web'),
  'https://example.com/a2', 'Gast bekommt den Shop-Link');
select throws_ok($$ select public.open_offer(gen_random_uuid()) $$, 'WL404', null, 'Unbekanntes Angebot: WL404');
select throws_ok($$ select * from public.get_offers('c0000000-0000-4000-8000-000000000001') $$,
  '42501', null, 'Anonym gibt es keine Angebotsliste');
select pg_temp.logout();
select is((select sum(clicks)::int from public.offer_clicks
           where product_id = 'c0000000-0000-4000-8000-000000000001'), 1,
  'Klick gezählt, ohne Konto oder Profil');

-- Geteilte Liste nennt den Shop mit dem niedrigsten aktuellen Preis
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select is(
  (select i -> 'best_offer' ->> 'merchant'
   from jsonb_array_elements(public.get_shared_wishlist('seed-share-token-ben-birthday-2027-0123456789abcdef') -> 'items') i
   where i -> 'product' ->> 'id' = 'c0000000-0000-4000-8000-000000000004'),
  'Spielwelt', 'Geteilte Liste nennt den Shop');

select * from finish();
rollback;
