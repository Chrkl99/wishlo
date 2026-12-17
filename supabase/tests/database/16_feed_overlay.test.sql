-- Klickziel (Creator-Programm Schritt 5/6): "Zum Shop" / "Weitere Shops" über click_resolve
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
select is((public.click_resolve('d0000000-0000-4000-8000-000000000001') ->> 'url'),
  'https://example.com/a2', 'Zum Shop: Link mit dem niedrigsten aktuellen Preis');
select is((public.click_resolve('d0000000-0000-4000-8000-000000000001', pg_temp.link_id('https://example.com/a1')) ->> 'url'),
  'https://example.com/a1', 'Weitere Shops: gewählter Link');
select is((public.click_resolve('d0000000-0000-4000-8000-000000000003') ->> 'url'),
  'https://example.com/c1', 'Wishlo: bereinigter Link, fremde Partner-Parameter entfernt');

-- Preis veraltet: zählt nicht als günstigster, der andere Link gewinnt
select pg_temp.age('https://example.com/a2', 40);
select is((public.click_resolve('d0000000-0000-4000-8000-000000000001') ->> 'url'),
  'https://example.com/a1', 'Veralteter Preis zählt nicht für "Zum Shop"');
-- Gar kein aktueller Preis: erster Link
select pg_temp.age('https://example.com/a1', 40);
select is((public.click_resolve('d0000000-0000-4000-8000-000000000001') ->> 'url'),
  'https://example.com/a2', 'Ohne aktuellen Preis: erster Link');

-- Gesponsert: Creator-Link unverändert
select is((public.click_resolve('d0000000-0000-4000-8000-000000000002') ->> 'url'),
  'https://example.com/b1?ref=creator42&utm_source=insta', 'Gesponsert: Link exakt wie vom Creator eingegeben');

-- Nur die Link-ID (Preisvergleich der Wunschliste): Video ergibt sich daraus
select is((public.click_resolve(null, pg_temp.link_id('https://example.com/a1')) ->> 'video_id'),
  'd0000000-0000-4000-8000-000000000001', 'Link allein genügt');

-- Fremder Link oder fremdes Video
select throws_ok(
  $$ select (public.click_resolve('d0000000-0000-4000-8000-000000000001', pg_temp.link_id('https://example.com/c1')) ->> 'url') $$,
  'WL404', null, 'Link eines anderen Videos: nicht gefunden');
select throws_ok(
  $$ select (public.click_resolve('d0000000-0000-4000-8000-000000000005') ->> 'url') $$,
  'WL404', null, 'Video in Prüfung: für andere nicht erreichbar');
-- Profil nur, wenn das Konto es bedient (sonst wird der Klick ohne Profil gespeichert)
select is((public.click_resolve('d0000000-0000-4000-8000-000000000001', null,
                                (select id from public.profiles where handle = 'eva')) ->> 'profile_id'),
  null, 'Fremdes Profil wird nicht übernommen');

-- Creator sieht eigenes Video in Prüfung
select pg_temp.login('a0000000-0000-4000-8000-000000000004');  -- Eva
select is((public.click_resolve('d0000000-0000-4000-8000-000000000005') ->> 'url'),
  'https://example.com/e1', 'Creator kann eigenen Link in Prüfung öffnen');

-- Anonym: nicht erlaubt; Zähler nicht direkt beschreibbar
select pg_temp.as_anon();
select throws_ok(
  $$ select (public.click_resolve('d0000000-0000-4000-8000-000000000001') ->> 'url') $$,
  '42501', null, 'Anonym: keine Berechtigung');
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select throws_ok(
  $$ insert into public.clicks (id, kind, network, host, target_url)
     values (gen_random_uuid(), 'wishlo', 'none', 'x', 'https://x') $$,
  '42501', null, 'Klicks nicht direkt beschreibbar');

select * from finish();
rollback;
