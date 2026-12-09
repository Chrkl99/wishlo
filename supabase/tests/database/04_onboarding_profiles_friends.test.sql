-- Meilenstein 2: Onboarding, Benutzername, Kinderprofile, Suche, Freundschaften, Avatare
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
create function pg_temp.logout() returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', '', true);
end $$;
create function pg_temp.pid(p_handle text) returns uuid language sql security definer as $$
  select id from public.profiles where handle = p_handle
$$;
create function pg_temp.main_of(p_account uuid) returns public.profiles language sql security definer as $$
  select * from public.profiles where account_id = p_account and type = 'main'
$$;

-- Zwei neue Konten, beide heißen Nina
insert into auth.users (instance_id, id, aud, role, email, raw_user_meta_data, created_at, updated_at)
values
  ('00000000-0000-0000-0000-000000000000', 'a0000000-0000-4000-8000-000000000005', 'authenticated', 'authenticated',
   'nina@example.com', '{}'::jsonb, now(), now()),
  ('00000000-0000-0000-0000-000000000000', 'a0000000-0000-4000-8000-000000000006', 'authenticated', 'authenticated',
   'nina2@example.com', '{}'::jsonb, now(), now());

-- ---------------------------------------------------------------------------
-- Onboarding
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000005');
select is((pg_temp.main_of('a0000000-0000-4000-8000-000000000005')).onboarded_at, null,
  'Neues Konto startet ohne abgeschlossenes Onboarding');
select throws_ok(
  $$ select public.complete_onboarding('Nina', 1::smallint, 2::smallint, null, array['books', 'tech']) $$,
  '22023', null, 'Weniger als 3 Interessen werden abgelehnt');
select throws_ok(
  $$ select public.complete_onboarding('Nina', 1::smallint, 2::smallint, null,
       array['books', 'tech', 'home', 'kitchen', 'music', 'travel']) $$,
  '22023', null, 'Mehr als 5 Interessen werden abgelehnt');
select throws_ok(
  $$ select public.complete_onboarding('Nina', 1::smallint, 2::smallint, null, array['books', 'tech', 'gibtsnicht']) $$,
  '22023', null, 'Unbekannte Interessen werden abgelehnt');
select throws_ok(
  $$ select public.complete_onboarding('Nina', null, null, null, array['books', 'tech', 'home']) $$,
  '22023', null, 'Geburtstag (Tag und Monat) ist Pflicht');
select lives_ok(
  $$ select public.complete_onboarding('Nina', 1::smallint, 2::smallint, null, array['books', 'tech', 'home', 'books']) $$,
  'Onboarding mit Name, Geburtstag ohne Jahr und 3 Interessen (Duplikate zählen einmal)');
select isnt((pg_temp.main_of('a0000000-0000-4000-8000-000000000005')).onboarded_at, null,
  'Onboarding ist abgeschlossen');
select is((pg_temp.main_of('a0000000-0000-4000-8000-000000000005')).handle::text, 'nina',
  'Benutzername wird aus dem Namen erzeugt');
select is((select count(*)::int from public.profile_interests
           where profile_id = (pg_temp.main_of('a0000000-0000-4000-8000-000000000005')).id), 3,
  'Drei Interessen gespeichert');
select throws_ok(
  $$ update public.profiles set onboarded_at = null where account_id = 'a0000000-0000-4000-8000-000000000005' $$,
  '42501', null, 'Onboarding-Status kann die App nicht direkt setzen');

select pg_temp.login('a0000000-0000-4000-8000-000000000006');
select lives_ok(
  $$ select public.complete_onboarding('Nina', 3::smallint, 4::smallint, 1995::smallint, array['books', 'tech', 'home']) $$,
  'Zweite Nina schließt das Onboarding ab');
select matches((pg_temp.main_of('a0000000-0000-4000-8000-000000000006')).handle::text, '^nina[0-9]+$',
  'Doppelter Name bekommt einen eindeutigen Benutzernamen mit Zahl');

-- Benutzername prüfen
select pg_temp.login('a0000000-0000-4000-8000-000000000005');
select is(public.is_handle_available('anna'), false, 'Vergebener Benutzername ist nicht frei');
select is(public.is_handle_available('nina'), true, 'Eigener Benutzername zählt als frei');
select is(public.is_handle_available('neu.name_1'), true, 'Freier, gültiger Benutzername');
select is(public.is_handle_available('A!'), false, 'Ungültiges Format ist nicht frei');

-- ---------------------------------------------------------------------------
-- Kinderprofile
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
select lives_ok(
  $$ select public.create_child_profile('Mia', 1::smallint, 6::smallint,
       (extract(year from current_date)::int - 1)::smallint, 'bear', array['toys']) $$,
  'Anna legt ein Kinderprofil an');
select is((select age_group::text from public.profiles where name = 'Mia'), 'age_0_2',
  'Alterskategorie wird aus dem Geburtstag berechnet');
select is((select visibility::text from public.profiles where name = 'Mia'), 'link',
  'Kinderprofil ist nur per Link sichtbar');
select is((select count(*)::int from public.wishlists w join public.profiles p on p.id = w.profile_id
           where p.name = 'Mia' and w.kind = 'default'), 1,
  'Kinderprofil bekommt eine Standard-Wunschliste');
select throws_ok(
  $$ select public.create_child_profile('Zu alt', 1::smallint, 1::smallint, 2000::smallint) $$,
  '22023', null, 'Kinderprofile nur für 0 bis 17 Jahre');
select lives_ok(
  $$ update public.profiles set age_group = 'age_14_17' where id = 'b0000000-0000-4000-8000-0000000000b1' $$,
  'Update auf die Alterskategorie läuft durch …');
select is((select age_group::text from public.profiles where id = 'b0000000-0000-4000-8000-0000000000b1'), 'age_6_9',
  '… aber die Datenbank setzt immer den berechneten Wert');
select throws_ok(
  $$ update public.profiles set avatar_url = 'https://example.com/foto.jpg'
     where id = 'b0000000-0000-4000-8000-0000000000b1' $$,
  '23514', null, 'Kinderprofile haben kein Foto, nur gezeichnete Avatare');
select lives_ok(
  $$ select public.set_profile_interests('b0000000-0000-4000-8000-0000000000b1', array['toys', 'books']) $$,
  'Anna setzt Bens Interessen');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
select throws_ok(
  $$ select public.set_profile_interests('b0000000-0000-4000-8000-0000000000b1', array['toys']) $$,
  '42501', null, 'Fremde können Interessen eines Kindes nicht ändern');

-- ---------------------------------------------------------------------------
-- Suche
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000005');  -- Nina
select is((select count(*)::int from public.search_profiles('@ann')), 1, 'Suche nach @ann findet Anna');
select is((select relation from public.search_profiles('anna')), 'none', 'Nina und Anna haben noch keine Beziehung');
select is((select count(*)::int from public.search_profiles('ben')), 0, 'Kinderprofile sind nie auffindbar');
select is((select count(*)::int from public.search_profiles('a')), 0, 'Suche erst ab 2 Zeichen');

select pg_temp.login('a0000000-0000-4000-8000-000000000003');  -- David
select is((select relation from public.search_profiles('eva')), 'outgoing', 'David sieht seine offene Anfrage an Eva');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');  -- Eva
select is((select relation from public.search_profiles('david')), 'incoming', 'Eva sieht Davids Anfrage als eingehend');

-- Eva blockiert Nina
insert into public.blocks (blocker_id, blocked_id)
values (pg_temp.pid('eva'), (pg_temp.main_of('a0000000-0000-4000-8000-000000000005')).id);
select pg_temp.login('a0000000-0000-4000-8000-000000000005');  -- Nina
select is((select count(*)::int from public.search_profiles('eva')), 0, 'Wer mich blockiert, taucht nicht in der Suche auf');
select throws_ok($$ select public.send_friend_request(pg_temp.pid('eva')) $$, 'WL404', null,
  'Anfrage an jemanden, der mich blockiert, sieht aus wie "nicht gefunden"');

-- ---------------------------------------------------------------------------
-- Freundschaftsanfragen
-- ---------------------------------------------------------------------------
select is(public.send_friend_request(pg_temp.pid('anna')), 'outgoing', 'Nina schickt Anna eine Anfrage');
select is(public.send_friend_request(pg_temp.pid('anna')), 'outgoing', 'Doppelte Anfrage erzeugt keinen zweiten Eintrag');
select throws_ok($$ select public.send_friend_request('b0000000-0000-4000-8000-0000000000b1') $$, 'WL404', null,
  'Kinder können keine Freundschaftsanfrage bekommen');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
select is(public.send_friend_request((pg_temp.main_of('a0000000-0000-4000-8000-000000000005')).id), 'friend',
  'Gegenanfrage von Anna nimmt die Anfrage an');

-- Ratenbegrenzung
select pg_temp.logout();
update public.app_settings set value = '1'::jsonb where key = 'friend_requests_per_day';
select pg_temp.login('a0000000-0000-4000-8000-000000000005');  -- Nina (hat heute schon 1 Anfrage gestellt)
select throws_ok($$ select public.send_friend_request(pg_temp.pid('david')) $$, 'WL429', null,
  'Ratenbegrenzung für Freundschaftsanfragen greift');

-- ---------------------------------------------------------------------------
-- Rechte und Profilbilder
-- ---------------------------------------------------------------------------
select pg_temp.as_anon();
select throws_ok($$ select * from public.search_profiles('anna') $$, '42501', null,
  'Ohne Login keine Personensuche');

select pg_temp.login('a0000000-0000-4000-8000-000000000005');  -- Nina
select lives_ok(
  $$ insert into storage.objects (bucket_id, name) values ('avatars', 'a0000000-0000-4000-8000-000000000005/avatar.jpg') $$,
  'Profilbild im eigenen Ordner hochladen');
select throws_ok(
  $$ insert into storage.objects (bucket_id, name) values ('avatars', 'a0000000-0000-4000-8000-000000000001/avatar.jpg') $$,
  '42501', null, 'Profilbild in fremdem Ordner ist verboten');

select * from finish();
rollback;
