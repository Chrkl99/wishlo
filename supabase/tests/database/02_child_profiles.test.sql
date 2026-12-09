-- Regel 6: Kinderprofile – nie öffentlich, kein Kommentieren/Upload/Chat,
-- lesbar nur für Manager und per gültigem share_token.
begin;
create extension if not exists pgtap with schema extensions;
select plan(28);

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

-- Ben:          b0000000-0000-4000-8000-0000000000b1 (Kind von Anna)
-- Bens Liste:   e0000000-0000-4000-8000-000000000001
-- Seed-Token:   seed-share-token-ben-birthday-2027-0123456789abcdef

-- ---------------------------------------------------------------------------
-- Sichtbarkeit
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((select count(*)::int from public.profiles where id = 'b0000000-0000-4000-8000-0000000000b1'), 1,
  'Anna (Managerin) sieht Bens Profil');
select is((select count(*)::int from public.wishlists where profile_id = 'b0000000-0000-4000-8000-0000000000b1'), 2,
  'Anna sieht Bens Standard- und Geburtstagsliste');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select is((select count(*)::int from public.profiles where id = 'b0000000-0000-4000-8000-0000000000b1'), 0,
  'Carla (Freundin der Mutter) sieht Bens Profil nicht direkt');
select is((select count(*)::int from public.wishlists where profile_id = 'b0000000-0000-4000-8000-0000000000b1'), 0,
  'Carla sieht Bens Listen nicht direkt');
select is((select count(*)::int from public.reactions where profile_id = 'b0000000-0000-4000-8000-0000000000b1'), 0,
  'Carla sieht Bens Likes nicht');
select is((select count(*)::int from public.profile_interests where profile_id = 'b0000000-0000-4000-8000-0000000000b1'), 0,
  'Carla sieht Bens Interessen nicht');

-- ---------------------------------------------------------------------------
-- Share-Token (auch ohne Login)
-- ---------------------------------------------------------------------------
select pg_temp.as_anon();
select throws_ok($$ select * from public.profiles $$, '42501', null,
  'Ohne Login gibt es keinen direkten Tabellenzugriff');
select isnt(public.get_shared_wishlist('seed-share-token-ben-birthday-2027-0123456789abcdef'), null,
  'Gültiges Token öffnet Bens Liste ohne Login');
select is(jsonb_array_length(public.get_shared_wishlist('seed-share-token-ben-birthday-2027-0123456789abcdef') -> 'items'), 2,
  'Geteilte Liste enthält beide Einträge');
select is((select count(*)::int
           from jsonb_array_elements(public.get_shared_wishlist('seed-share-token-ben-birthday-2027-0123456789abcdef') -> 'items') i
           where i ? 'status'), 0,
  'Ohne Login zeigt die geteilte Liste keinen Reservierungsstatus (nur Vorschau)');
select unalike(public.get_shared_wishlist('seed-share-token-ben-birthday-2027-0123456789abcdef')::text, '%gerda@example.com%',
  'Geteilte Liste zeigt keine E-Mail-Adressen (nur den Namen für andere Schenkende)');
select is(public.get_shared_wishlist('falsches-token-falsches-token-falsches-token'), null,
  'Falsches Token liefert nichts');
select is(public.get_shared_wishlist('kurz'), null,
  'Zu kurzes Token liefert nichts');
select throws_ok($$ select public.create_wishlist_share('e0000000-0000-4000-8000-000000000001', null) $$,
  '42501', null,
  'Ohne Login kann kein Teilen-Link erzeugt werden');

-- Abgelaufen
select pg_temp.logout();
update public.wishlists set share_expires_at = now() - interval '1 minute'
 where id = 'e0000000-0000-4000-8000-000000000001';
select pg_temp.as_anon();
select is(public.get_shared_wishlist('seed-share-token-ben-birthday-2027-0123456789abcdef'), null,
  'Abgelaufenes Token liefert nichts');

-- Neu erzeugen und widerrufen
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select throws_ok($$ select public.create_wishlist_share('e0000000-0000-4000-8000-000000000001', null) $$,
  '42501', null,
  'Nur Manager können einen Teilen-Link erzeugen');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');
create temp table new_token as
  select public.create_wishlist_share('e0000000-0000-4000-8000-000000000001', now() + interval '7 days') as t;
select cmp_ok((select char_length(t) from new_token), '>=', 43,
  'Neuer Teilen-Link hat ein langes Zufallstoken');
select isnt(public.get_shared_wishlist((select t from new_token)), null,
  'Neues Token funktioniert');
select is(public.get_shared_wishlist('seed-share-token-ben-birthday-2027-0123456789abcdef'), null,
  'Altes Token ist nach Erneuerung ungültig');
select lives_ok($$ select public.revoke_wishlist_share('e0000000-0000-4000-8000-000000000001') $$,
  'Managerin kann den Link widerrufen');
select is(public.get_shared_wishlist((select t from new_token)), null,
  'Widerrufenes Token liefert nichts');
select throws_ok(
  $$ update public.wishlists set share_token = 'selbstgewaehltes-token-selbstgewaehltes-token'
     where id = 'e0000000-0000-4000-8000-000000000001' $$,
  '42501', null,
  'Token kann nicht selbst gewählt werden');

-- ---------------------------------------------------------------------------
-- Kinder sind nie öffentlich und nicht aktiv
-- ---------------------------------------------------------------------------
select throws_ok(
  $$ insert into public.profiles (account_id, type, name, visibility)
     values ('a0000000-0000-4000-8000-000000000001', 'child', 'Mia', 'public') $$,
  '23514', null,
  'Ein Kinderprofil kann nicht öffentlich sein');
select lives_ok(
  $$ insert into public.reactions (profile_id, product_id, type)
     values ('b0000000-0000-4000-8000-0000000000b1', 'c0000000-0000-4000-8000-000000000003', 'like') $$,
  'Anna kann für Ben liken');
select throws_ok(
  $$ insert into public.comments (video_id, profile_id, body)
     values ('d0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-0000000000b1', 'Hallo') $$,
  '23514', null,
  'Aus dem Kinderprofil kann nicht kommentiert werden');
select throws_ok(
  $$ insert into public.videos (creator_profile_id, product_id)
     values ('b0000000-0000-4000-8000-0000000000b1', 'c0000000-0000-4000-8000-000000000004') $$,
  '42501', null,
  'Aus dem Kinderprofil kann nicht hochgeladen werden (Videos nur über begin_video_upload, immer als Hauptprofil)');

-- Auch das Backend kann Kinder nicht in Chats bringen
select pg_temp.logout();
select throws_ok(
  $$ insert into public.conversation_members (conversation_id, profile_id)
     values ('80000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-0000000000b1') $$,
  '23514', null,
  'Ein Kinderprofil kann keinem Chat beitreten');
select throws_ok(
  $$ insert into public.friendships (profile_a, profile_b)
     values ('b0000000-0000-4000-8000-0000000000b1', pg_temp.pid('carla')) $$,
  '23514', null,
  'Ein Kinderprofil hat keine Freundschaften');

select * from finish();
rollback;
