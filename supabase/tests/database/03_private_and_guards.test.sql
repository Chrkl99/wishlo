-- Private Daten (Gespeichert, Vormerkungen, "nicht mein Ding"), Profil-Sichtbarkeit,
-- Adresse, Chat, Videos und vom Backend verwaltete Felder.
begin;
create extension if not exists pgtap with schema extensions;
-- Seit Schritt 3 ist begin_video_upload intern (App nutzt begin_creator_upload).
-- Die allgemeinen Upload-Regeln werden hier weiter direkt getestet.
grant execute on function public.begin_video_upload(uuid, integer, integer, integer, integer, text, text, text,
  public.occasion[], public.age_group[], public.price_range, text[], boolean) to authenticated;
select plan(31);

create function pg_temp.login(p_account uuid) returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', p_account, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';
end $$;
create function pg_temp.pid(p_handle text) returns uuid language sql security definer as $$
  select id from public.profiles where handle = p_handle
$$;

-- ---------------------------------------------------------------------------
-- Gespeichert und Vormerkungen: nur für den Eigentümer
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
select is((select count(*)::int from public.saves), 1, 'Carla sieht ihr gespeichertes Video');
select is((select count(*)::int from public.save_folders), 1, 'Carla sieht ihren Ordner');
select is((select count(*)::int from public.earmarks), 1, 'Carla sieht ihre Vormerkung "für Anna"');
select is((select count(*)::int from public.reactions where type = 'not_interested'), 0,
  '"Nicht mein Ding" von David ist für Carla unsichtbar');
select is((select count(*)::int from public.reactions where profile_id = pg_temp.pid('anna') and type = 'like'), 0,
  'Annas Likes sind privat, auch für Freunde');
select is((select count(*)::int from public.reactions where profile_id = pg_temp.pid('anna') and type = 'owned'), 1,
  'Carla sieht Annas "hab ich schon"');
select is((select count(*)::int from public.profile_addresses where profile_id = pg_temp.pid('anna')), 1,
  'Carla sieht Annas Adresse, weil sie für Anna sammelt');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
select is((select count(*)::int from public.saves), 0, 'Anna sieht Carlas Gespeichertes nicht');
select is((select count(*)::int from public.save_folders), 0, 'Anna sieht Carlas Ordner nicht');
select is((select count(*)::int from public.earmarks), 0, 'Anna sieht nicht, dass Carla etwas für sie vorgemerkt hat');
select is((select count(*)::int from public.messages), 2, 'Anna sieht nur ihren Einzelchat und den Wichtel-Gruppenchat');
select is((select count(*)::int from public.messages m join public.conversations c on c.id = m.conversation_id where c.type = 'gift_group'), 0,
  'Anna sieht keine Geschenkgruppen-Nachrichten');

select pg_temp.login('a0000000-0000-4000-8000-000000000003');  -- David
select is((select count(*)::int from public.reactions where type = 'not_interested'), 1,
  'David sieht sein eigenes "Nicht mein Ding"');
select is((select count(*)::int from public.saves), 0, 'David sieht Carlas Gespeichertes nicht');

-- ---------------------------------------------------------------------------
-- Profil-Sichtbarkeit
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000004');  -- Eva
select is((select count(*)::int from public.profiles where handle = 'anna'), 0,
  'Eva (nicht befreundet) sieht Annas Freunde-Profil nicht');
select is((select count(*)::int from public.reactions where profile_id = pg_temp.pid('anna')), 0,
  'Eva sieht Annas Wünsche nicht');
select is((select count(*)::int from public.profile_addresses), 0, 'Eva sieht keine Adressen');
select is((select count(*)::int from public.profiles where handle = 'david'), 1,
  'Eva sieht David wegen seiner offenen Freundschaftsanfrage');
select is((select count(*)::int from public.messages), 0, 'Eva sieht keine fremden Nachrichten');
select is((select count(*)::int from public.videos where id = 'd0000000-0000-4000-8000-000000000005'), 1,
  'Eva sieht ihr eigenes Video in Prüfung');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
select is((select count(*)::int from public.profiles where handle = 'eva'), 1, 'Öffentliches Profil ist sichtbar');
select is((select count(*)::int from public.videos where id = 'd0000000-0000-4000-8000-000000000005'), 0,
  'Video in Prüfung ist für andere unsichtbar');

-- ---------------------------------------------------------------------------
-- Vom Backend verwaltete Felder
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000004');  -- Eva
select throws_ok(
  $$ update public.videos set status = 'live' where id = 'd0000000-0000-4000-8000-000000000005' $$,
  '42501', null,
  'Video-Status setzt nur das Backend (Moderation)');
select throws_ok(
  $$ insert into public.videos (id, creator_profile_id, product_id, status)
     values ('d0000000-0000-4000-8000-0000000000ff', pg_temp.pid('eva'), 'c0000000-0000-4000-8000-000000000001', 'live') $$,
  '42501', null,
  'Videos lassen sich nicht direkt anlegen');
create temp table eva_upload as
  select public.begin_video_upload('c0000000-0000-4000-8000-000000000001', 20000) as id;
select is(
  (select status::text from public.videos where id = (select id from eva_upload)),
  'processing',
  'Upload über begin_video_upload startet immer als processing');

-- Freundschaft: nur die Angefragte nimmt an (nur über RPCs, keine direkten Schreibzugriffe)
select pg_temp.login('a0000000-0000-4000-8000-000000000003');  -- David (Anfragender)
select throws_ok(
  $$ select public.respond_friend_request(pg_temp.pid('eva'), true) $$,
  'WL404', null,
  'Der Anfragende kann seine eigene Anfrage nicht annehmen');
select throws_ok(
  $$ insert into public.friendships (profile_a, profile_b, status)
     values (pg_temp.pid('david'), pg_temp.pid('eva'), 'accepted') $$,
  '42501', null,
  'Freundschaften können nicht direkt in die Tabelle geschrieben werden');

select pg_temp.login('a0000000-0000-4000-8000-000000000004');  -- Eva (Angefragte)
select lives_ok(
  $$ select public.respond_friend_request(pg_temp.pid('david'), true) $$,
  'Die Angefragte kann die Anfrage annehmen');

-- Nachricht löschen nur innerhalb einer Stunde und nur als "gelöscht markieren"
select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
select throws_ok(
  $$ update public.messages set body = 'geändert' where conversation_id = '80000000-0000-4000-8000-000000000002' $$,
  '42501', null,
  'Nachrichten können nicht bearbeitet werden');
select lives_ok(
  $$ select public.delete_message(id) from public.messages where conversation_id = '80000000-0000-4000-8000-000000000002' $$,
  'Eigene Nachricht kann innerhalb einer Stunde für alle gelöscht werden');

-- Kommentare: nur eine Ebene
select throws_ok(
  $$ insert into public.comments (video_id, profile_id, parent_id, body)
     select video_id, pg_temp.pid('carla'), id, 'Antwort auf Antwort'
     from public.comments where parent_id is not null limit 1 $$,
  '23514', null,
  'Antworten gehen nur eine Ebene tief');

select * from finish();
rollback;
