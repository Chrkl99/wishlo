-- Feed-Overlay (Creator-Programm Schritt 5): "Zum Shop" / "Weitere Shops"
begin;
create extension if not exists pgtap with schema extensions;
select plan(13);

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
create function pg_temp.link_id(p_url text) returns uuid language sql security definer as $$
  select id from public.shop_links where normalized_url = p_url limit 1
$$;
create function pg_temp.clicks(p_merchant text) returns int language sql security definer as $$
  select coalesce(sum(clicks), 0)::int from public.offer_clicks where merchant = p_merchant
$$;
create function pg_temp.age(p_url text, p_hours int) returns void language sql security definer as $$
  update public.shop_links set fetched_at = now() - make_interval(hours => p_hours) where normalized_url = p_url;
$$;

-- Gesponserter Link mit Creator-Parametern: muss exakt so ankommen
update public.shop_links
set original_url = 'https://example.com/b1?ref=creator42&utm_source=insta',
    normalized_url = 'https://example.com/b1'
where video_id = 'd0000000-0000-4000-8000-000000000002';
-- Ein Wishlo-Link mit Partner-Parameter im Original
update public.shop_links
set original_url = 'https://example.com/c1?tag=fremd-21'
where normalized_url = 'https://example.com/c1';

select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna

-- Wishlo: ohne Link-ID der günstigste aktuelle Link (Shop Süd 124,99 € auf Position 1)
select is(public.open_shop_link('d0000000-0000-4000-8000-000000000001'),
  'https://example.com/a2', 'Zum Shop: Link mit dem niedrigsten aktuellen Preis');
select is(public.open_shop_link('d0000000-0000-4000-8000-000000000001', pg_temp.link_id('https://example.com/a1')),
  'https://example.com/a1', 'Weitere Shops: gewählter Link');
select is(public.open_shop_link('d0000000-0000-4000-8000-000000000003'),
  'https://example.com/c1', 'Wishlo: bereinigter Link, fremde Partner-Parameter entfernt');

-- Preis veraltet: zählt nicht als günstigster, der andere Link gewinnt
select pg_temp.age('https://example.com/a2', 40);
select is(public.open_shop_link('d0000000-0000-4000-8000-000000000001'),
  'https://example.com/a1', 'Veralteter Preis zählt nicht für "Zum Shop"');
-- Gar kein aktueller Preis: erster Link
select pg_temp.age('https://example.com/a1', 40);
select is(public.open_shop_link('d0000000-0000-4000-8000-000000000001'),
  'https://example.com/a2', 'Ohne aktuellen Preis: erster Link');

-- Gesponsert: Creator-Link unverändert
select is(public.open_shop_link('d0000000-0000-4000-8000-000000000002'),
  'https://example.com/b1?ref=creator42&utm_source=insta', 'Gesponsert: Link exakt wie vom Creator eingegeben');

-- Klicks werden gezählt (ohne Personenbezug)
select ok(pg_temp.clicks('Shop Süd') >= 1, 'Klick gezählt');

-- Fremder Link oder fremdes Video
select throws_ok(
  $$ select public.open_shop_link('d0000000-0000-4000-8000-000000000001', pg_temp.link_id('https://example.com/c1')) $$,
  'WL404', null, 'Link eines anderen Videos: nicht gefunden');
select throws_ok(
  $$ select public.open_shop_link('d0000000-0000-4000-8000-000000000005') $$,
  'WL404', null, 'Video in Prüfung: für andere nicht erreichbar');
select throws_ok(
  $$ select public.open_shop_link('d0000000-0000-4000-8000-000000000001', null, 'mail') $$,
  '22023', null, 'Unbekannte Quelle abgelehnt');

-- Creator sieht eigenes Video in Prüfung
select pg_temp.login('a0000000-0000-4000-8000-000000000004');  -- Eva
select is(public.open_shop_link('d0000000-0000-4000-8000-000000000005'),
  'https://example.com/e1', 'Creator kann eigenen Link in Prüfung öffnen');

-- Anonym: nicht erlaubt; Zähler nicht direkt beschreibbar
select pg_temp.as_anon();
select throws_ok(
  $$ select public.open_shop_link('d0000000-0000-4000-8000-000000000001') $$,
  '42501', null, 'Anonym: keine Berechtigung');
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select throws_ok(
  $$ insert into public.offer_clicks (product_id, merchant, country, source, clicks)
     select product_id, 'X', 'DE', 'app', 1 from public.videos limit 1 $$,
  '42501', null, 'Klickzähler nicht direkt beschreibbar');

select * from finish();
rollback;
