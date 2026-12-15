-- Creator-Programm Schritt 3: Upload mit Videoart, Shop-Links und Prüfstatus
begin;
create extension if not exists pgtap with schema extensions;
select plan(37);

create function pg_temp.login(p_account uuid) returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', p_account, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';
end $$;
create function pg_temp.logout() returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', '', true);
end $$;
create function pg_temp.pid(p_handle text) returns uuid language sql security definer as $$
  select id from public.profiles where handle = p_handle
$$;
-- Link-Prüfung wie von der Edge Function (Service-Rolle) geschrieben
create function pg_temp.check(p_handle text, p_url text, p_status text, p_price int default null,
                              p_title text default 'Kopfhörer X', p_gtin text default null)
returns void language sql security definer as $$
  insert into public.link_checks (profile_id, input_url, normalized_url, host, merchant, title, gtin,
                                  price_cents, currency, availability, status, error)
  values (pg_temp.pid(p_handle), p_url, split_part(p_url, '?', 1), split_part(split_part(p_url, '/', 3), '?', 1),
          split_part(split_part(p_url, '/', 3), '?', 1),
          case when p_status = 'ok' then p_title end, p_gtin, p_price,
          case when p_price is not null then 'EUR' end,
          case when p_status = 'ok' then 'in_stock' else 'unknown' end::public.link_availability,
          p_status::public.link_fetch_status, case when p_status <> 'ok' then 'not_readable' end)
$$;
create function pg_temp.upload(p_kind text, p_links text[], p_brand text default null, p_code text default null,
                               p_w int default 1080, p_h int default 1920, p_ms int default 30000)
returns uuid language sql as $$
  select public.begin_creator_upload(p_kind::public.video_kind, p_links, p_ms, p_w, p_h, p_brand, p_code,
                                     p_caption => 'Test')
$$;
create function pg_temp.links(p_video uuid) returns text language sql security definer as $$
  select string_agg(position || ':' || original_url || ':' || coalesce(price_cents::text, '-'), ' | ' order by position)
  from public.shop_links where video_id = p_video
$$;
create function pg_temp.video(p_video uuid) returns public.videos language sql security definer as $$
  select * from public.videos where id = p_video
$$;

select pg_temp.check('eva', 'https://shop-a.example/kopfhoerer?utm_source=x', 'ok', 4999, 'Kopfhörer X', '4006381333931');
select pg_temp.check('eva', 'https://shop-b.example/p/123', 'ok', 4599);
select pg_temp.check('eva', 'https://shop-c.example/p/9', 'failed');
select pg_temp.check('eva', 'https://brand.example/eva?code=EVA10', 'failed');
select pg_temp.check('anna', 'https://shop-a.example/kopfhoerer', 'ok', 4999);

-- ---------------------------------------------------------------------------
-- Nur Creator und Wishlo-Team
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
select throws_ok($$ select pg_temp.upload('wishlo', array['https://shop-a.example/kopfhoerer']) $$,
  '42501', 'creators only', 'Nicht-Creator darf nicht hochladen');
select throws_ok(
  $$ select public.begin_video_upload('c0000000-0000-4000-8000-000000000001', 20000) $$,
  '42501', null, 'Alter Upload-Weg (Katalog) ist für die App gesperrt');

select throws_ok($$ select public.begin_link_check('https://shop-a.example/x') $$,
  '42501', 'creators only', 'Nur Creator dürfen Links prüfen lassen');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');  -- Eva
select is(public.begin_link_check('https://shop-a.example/x'), pg_temp.pid('eva'), 'Link-Prüfung gehört Eva');
select throws_ok($$ select public.begin_link_check('ftp://x') $$, '22023', 'invalid url', 'Nur http(s)-Links');

-- ---------------------------------------------------------------------------
-- Technische Prüfung
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000004');  -- Eva
select throws_ok($$ select pg_temp.upload('wishlo', array['https://shop-b.example/p/123'], p_w => 1920, p_h => 1080) $$,
  '22023', 'portrait only', 'Querformat abgelehnt');
select throws_ok($$ select pg_temp.upload('wishlo', array['https://shop-b.example/p/123'], p_w => 540, p_h => 960) $$,
  '22023', 'resolution too low', 'Unter 720p abgelehnt');
select throws_ok($$ select pg_temp.upload('wishlo', array['https://shop-b.example/p/123'], p_ms => 9000) $$,
  '22023', 'clip must be 10–60 s', 'Unter 10 Sekunden abgelehnt');
select throws_ok($$ select public.begin_creator_upload('wishlo', array['https://shop-b.example/p/123'], 90000, 1080, 1920) $$,
  '22023', 'clip must be 10–60 s', 'Über 60 Sekunden ohne Kürzen abgelehnt');
select lives_ok($$ select public.begin_creator_upload('wishlo', array['https://shop-b.example/p/123'], 90000, 720, 1280,
                                                      p_trim_start_ms => 5000, p_trim_end_ms => 65000) $$,
  'Gekürzt auf 60 Sekunden, genau 720p: erlaubt');

-- ---------------------------------------------------------------------------
-- Wishlo-Video: 1–3 Links, vorher geprüft, mindestens einer lesbar
-- ---------------------------------------------------------------------------
select throws_ok($$ select pg_temp.upload('wishlo', '{}') $$, '22023', '1 to 3 links', 'Ohne Link abgelehnt');
select throws_ok($$ select pg_temp.upload('wishlo', array['https://a.example/1', 'https://a.example/2',
                                                         'https://a.example/3', 'https://a.example/4']) $$,
  '22023', '1 to 3 links', 'Mehr als 3 Links abgelehnt');
select throws_ok($$ select pg_temp.upload('wishlo', array['https://ungeprueft.example/x']) $$,
  '22023', 'link not checked', 'Ungeprüfter Link abgelehnt');
select throws_ok($$ select pg_temp.upload('wishlo', array['https://shop-c.example/p/9']) $$,
  '22023', 'no readable link', 'Kein lesbarer Link: abgelehnt');
select throws_ok($$ select pg_temp.upload('wishlo', array['https://shop-b.example/p/123'], 'Marke') $$,
  '22023', 'brand only for sponsored', 'Marke nur bei gesponserten Videos');
select throws_ok($$ select pg_temp.upload('wishlo', array['https://shop-a.example/kopfhoerer']) $$,
  '22023', 'link not checked', 'Prüfungen anderer Personen zählen nicht');

create temp table w1 on commit drop as
select pg_temp.upload('wishlo', array[' https://shop-a.example/kopfhoerer?utm_source=x', 'https://shop-c.example/p/9',
                                      'https://shop-b.example/p/123', 'https://shop-b.example/p/123']) as id;
select is(pg_temp.links((select id from w1)),
  '1:https://shop-a.example/kopfhoerer?utm_source=x:4999 | 2:https://shop-c.example/p/9:- | 3:https://shop-b.example/p/123:4599',
  'Links in Reihenfolge, doppelte entfernt, Preise aus der Prüfung');
select is((select normalized_url from public.shop_links where video_id = (select id from w1) and position = 1),
  'https://shop-a.example/kopfhoerer', 'Wishlo-Link wird bereinigt gespeichert');
select is((select fetch_status::text from public.shop_links where video_id = (select id from w1) and position = 2),
  'failed', 'Nicht lesbarer Link bleibt mit Status erhalten');
select is((pg_temp.video((select id from w1))).kind::text, 'wishlo', 'Videoart wishlo');
select is((pg_temp.video((select id from w1))).is_ad, false, 'Wishlo-Video ist keine Werbung');
select is((select p.title || '/' || p.gtin from public.products p where p.id = (pg_temp.video((select id from w1))).product_id),
  'Kopfhörer X/4006381333931', 'Produkt aus dem ersten lesbaren Link');
select is((select count(*)::int from public.products where gtin = '4006381333931'), 1, 'Produkt einmal angelegt');

-- Zweites Video mit demselben Produkt: wird über die EAN wiedergefunden
create temp table w2 on commit drop as
select pg_temp.upload('wishlo', array['https://shop-a.example/kopfhoerer?utm_source=x']) as id;
select is((pg_temp.video((select id from w2))).product_id, (pg_temp.video((select id from w1))).product_id,
  'Gleiches Produkt über EAN wiederverwendet');

-- ---------------------------------------------------------------------------
-- Gesponsert: Marke Pflicht, genau ein Link, unverändert, ohne Preis
-- ---------------------------------------------------------------------------
select throws_ok($$ select pg_temp.upload('sponsored', array['https://brand.example/eva?code=EVA10']) $$,
  '22023', 'brand required', 'Marke ist Pflicht');
select throws_ok($$ select pg_temp.upload('sponsored', array['https://brand.example/eva?code=EVA10',
                                                            'https://shop-b.example/p/123'], 'Marke') $$,
  '22023', 'one link', 'Nur ein Link bei gesponserten Videos');
create temp table s1 on commit drop as
select pg_temp.upload('sponsored', array['https://brand.example/eva?code=EVA10'], ' Marke Y ', 'EVA10') as id;
select is(row((pg_temp.video((select id from s1))).kind, (pg_temp.video((select id from s1))).is_ad,
              (pg_temp.video((select id from s1))).brand, (pg_temp.video((select id from s1))).discount_code)::text,
  '(sponsored,t,"Marke Y",EVA10)', 'Gesponsert = Werbung, Marke und Rabattcode gespeichert');
select is((select normalized_url from public.shop_links where video_id = (select id from s1)),
  'https://brand.example/eva?code=EVA10', 'Link des Creators bleibt exakt erhalten');
select is(pg_temp.links((select id from s1)), '1:https://brand.example/eva?code=EVA10:-',
  'Kein Preis bei gesponserten Videos');

-- ---------------------------------------------------------------------------
-- Prüfung: Creator-Videos warten, Wishlo-Team geht live
-- ---------------------------------------------------------------------------
select pg_temp.logout();
select is(public.apply_moderation((select id from w1), 'rules', 'ok')::text, 'review',
  'Creator-Video wartet nach der automatischen Prüfung auf den Admin');
select is((app.video_review_links((select id from w1)) -> 0 ->> 'price_cents')::int, 4999, 'Admin-Prüfung zeigt die Shop-Links mit Preis');

select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');  -- Wishlo-Team
select pg_temp.check('wishlo_team', 'https://shop-b.example/p/123', 'ok', 4599);
create temp table a1 on commit drop as
select pg_temp.upload('wishlo', array['https://shop-b.example/p/123']) as id;
select pg_temp.logout();
select is(public.apply_moderation((select id from a1), 'rules', 'ok')::text, 'live',
  'Eigenes Video des Wishlo-Teams geht ohne Prüfung live');

-- ---------------------------------------------------------------------------
-- RLS und Schutz der Felder
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000004');  -- Eva
select throws_ok($$ insert into public.shop_links (video_id, position, original_url, normalized_url, host, fetch_status)
                    values ((select id from w1), 3, 'x', 'x', 'x', 'ok') $$,
  '42501', null, 'Shop-Links schreibt nur das Backend');
select throws_ok($$ update public.videos set kind = 'sponsored' where id = (select id from w1) $$,
  '42501', null, 'Videoart ist nach dem Upload fest');
select is((select count(*)::int from public.link_checks), 4, 'Eigene Link-Prüfungen sichtbar');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
select is((select count(*)::int from public.link_checks), 1, 'Nur eigene Link-Prüfungen');
select is((select count(*)::int from public.shop_links where video_id = (select id from w1)), 0,
  'Shop-Links eines wartenden Videos sind für andere unsichtbar');

select * from finish();
rollback;
