-- Creator-Programm Schritt 1: Bewerbung, Status, Admin-Entscheidung, Upload nur für Creator
begin;
create extension if not exists pgtap with schema extensions;
-- Seit Schritt 3 ist begin_video_upload intern (App nutzt begin_creator_upload).
-- Die allgemeinen Upload-Regeln werden hier weiter direkt getestet.
grant execute on function public.begin_video_upload(uuid, integer, integer, integer, integer, text, text, text,
  public.occasion[], public.age_group[], public.price_range, text[], boolean) to authenticated;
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
create function pg_temp.status() returns jsonb language sql as $$ select public.get_my_creator_status() $$;

-- ---------------------------------------------------------------------------
-- Status ohne Bewerbung, Upload gesperrt
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
select is(pg_temp.status() ->> 'status', 'none', 'Anna: noch keine Bewerbung');
select is((pg_temp.status() ->> 'can_upload')::boolean, false, 'Anna darf nicht hochladen');
select throws_ok(
  $$ select public.begin_video_upload('c0000000-0000-4000-8000-000000000001', 20000) $$,
  '42501', 'creators only', 'Upload ohne Creator-Status wird abgelehnt');

-- ---------------------------------------------------------------------------
-- Eingaben prüfen
-- ---------------------------------------------------------------------------
select throws_ok(
  $$ select public.apply_as_creator('Anna', 'instagram.com/anna', 500, 'Geschenkideen für Bücherfans', true, false) $$,
  '22023', 'consent required', 'Nutzungsbedingungen sind Pflicht');
select throws_ok(
  $$ select public.apply_as_creator('Anna', 'instagram.com/anna', 500, 'Geschenkideen für Bücherfans', false, true) $$,
  '22023', 'consent required', 'Creator-Richtlinien sind Pflicht');
select throws_ok(
  $$ select public.apply_as_creator('Anna', 'https://youtube.com/@anna', 500, 'Geschenkideen für Bücherfans', true, true) $$,
  '22023', 'invalid social url', 'nur Instagram- oder TikTok-Links');
select throws_ok(
  $$ select public.apply_as_creator('Anna', 'https://instagram.com.evil.de/x', 500, 'Geschenkideen für Bücherfans', true, true) $$,
  '22023', 'invalid social url', 'kein fremder Host mit Instagram im Namen');
select throws_ok(
  $$ select public.apply_as_creator('A', 'instagram.com/anna', 500, 'Geschenkideen für Bücherfans', true, true) $$,
  '22023', 'invalid name', 'Anzeigename mindestens 2 Zeichen');
select throws_ok(
  $$ select public.apply_as_creator('Anna', 'instagram.com/anna', -1, 'Geschenkideen für Bücherfans', true, true) $$,
  '22023', 'invalid follower count', 'Followerzahl nicht negativ');
select throws_ok(
  $$ select public.apply_as_creator('Anna', 'instagram.com/anna', 500, 'kurz', true, true) $$,
  '22023', 'invalid description', 'Beschreibung mindestens 10 Zeichen');

-- ---------------------------------------------------------------------------
-- Bewerben
-- ---------------------------------------------------------------------------
create temp table anna_app as
  select public.apply_as_creator('  Annas Bücherecke ', 'instagram.com/annas.buecher', 830,
                                 'Geschenkideen für Bücherfans und Kaffeeliebhaber', true, true) as id;
grant select on anna_app to authenticated, anon;
select is(pg_temp.status() ->> 'status', 'pending', 'Status nach Bewerbung: offen');
select is(pg_temp.status() ->> 'display_name', 'Annas Bücherecke', 'Anzeigename wird getrimmt');
select is(
  (select social_url from public.creator_applications where id = (select id from anna_app)),
  'https://instagram.com/annas.buecher', 'Link wird mit https gespeichert');
select is(
  (select guidelines_version || '/' || terms_version from public.creator_applications where id = (select id from anna_app)),
  '2026-12-15/2026-12-15', 'Fassung der Zustimmung wird gespeichert');
select throws_ok(
  $$ select public.apply_as_creator('Anna', 'instagram.com/anna', 1, 'Noch eine Bewerbung bitte', true, true) $$,
  'WL409', 'application pending', 'nur eine offene Bewerbung');

-- Direktes Schreiben ist gesperrt
select throws_ok(
  $$ update public.creator_applications set status = 'accepted' where profile_id = pg_temp.pid('anna') $$,
  '42501', null, 'Bewerbung kann nicht selbst angenommen werden');
select throws_ok(
  $$ insert into public.creators (profile_id, display_name, commission_bp) values (pg_temp.pid('anna'), 'Anna', 10000) $$,
  '42501', null, 'Creator-Eintrag kann nicht selbst angelegt werden');

-- Kein Admin
select throws_ok(
  $$ select public.admin_decide_creator_application((select id from anna_app), true) $$,
  '42501', 'admins only', 'nur Admins entscheiden');
select throws_ok(
  $$ select public.admin_list_creator_applications() $$,
  '42501', 'admins only', 'nur Admins sehen die Liste');

-- Fremde sehen die Bewerbung nicht
select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
select is((select count(*)::int from public.creator_applications), 0, 'Carla sieht keine fremden Bewerbungen');
select is((select count(*)::int from public.creators), 0, 'Carla sieht keine Creator-Verträge');
select pg_temp.as_anon();
select throws_ok($$ select count(*) from public.creator_applications $$, '42501', null, 'anon: kein Zugriff');

-- ---------------------------------------------------------------------------
-- Admin lehnt ab (Grund Pflicht), Nutzer sieht Grund und kann neu bewerben
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');  -- Admin
select is(
  (select count(*)::int from jsonb_array_elements(public.admin_list_creator_applications())),
  2, 'Admin sieht offene Bewerbungen (David + Anna)');
select throws_ok(
  $$ select public.admin_decide_creator_application((select id from anna_app), false, '  ') $$,
  '22023', 'reason required', 'Ablehnen nur mit Grund');
select lives_ok(
  $$ select public.admin_decide_creator_application((select id from anna_app), false, 'Bitte mehr eigene Inhalte zeigen') $$,
  'Admin lehnt mit Grund ab');
select throws_ok(
  $$ select public.admin_decide_creator_application((select id from anna_app), true) $$,
  'WL409', 'already decided', 'Entscheidung ist endgültig');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
select is(pg_temp.status() ->> 'status', 'rejected', 'Anna sieht: abgelehnt');
select is(pg_temp.status() ->> 'reject_reason', 'Bitte mehr eigene Inhalte zeigen', 'Anna sieht den Grund');
create temp table anna_app2 as
  select public.apply_as_creator('Annas Bücherecke', 'https://www.tiktok.com/@annas.buecher', 1200,
                                 'Jetzt mit eigenen Videos zu Büchern und Kaffee', true, true) as id;
grant select on anna_app2 to authenticated;

-- ---------------------------------------------------------------------------
-- Admin nimmt an (Standard 70 %), ändert den Anteil
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');
select lives_ok(
  $$ select public.admin_decide_creator_application((select id from anna_app2), true) $$,
  'Admin nimmt an');
select is(
  (select commission_bp from public.creators where profile_id = pg_temp.pid('anna')),
  7000, 'Standard-Provisionsanteil 70 %');
select lives_ok(
  $$ select public.admin_set_creator_commission(pg_temp.pid('anna'), 8000) $$,
  'Admin setzt 80 %');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is(
  pg_temp.status() - 'applied_at' - 'decided_at' - 'guidelines_version' - 'terms_version' - 'reject_reason',
  jsonb_build_object('status', 'accepted', 'is_admin', false, 'can_upload', true,
                     'display_name', 'Annas Bücherecke', 'commission_bp', 8000),
  'Anna ist Creatorin mit 80 %');
select lives_ok(
  $$ select public.begin_video_upload('c0000000-0000-4000-8000-000000000001', 20000) $$,
  'Creatorin darf hochladen');

select is(
  jsonb_array_length(public.export_my_data() -> 'creator_applications'), 2,
  'Datenexport enthält beide Bewerbungen');

-- Admin-Konto darf ohne Bewerbung hochladen
select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');
select is((pg_temp.status() ->> 'can_upload')::boolean, true, 'Admin darf hochladen');

select pg_temp.logout();
select * from finish();
rollback;
