-- Meilenstein 9: Admin-Rechte, Datenexport, Melde-Warteschlange mit
-- Begründung und Widerspruch, Sperre, Konto löschen (Geldspuren bleiben,
-- der Beschenkte erfährt nichts, Kinderprofil geht an das zweite Elternteil).
begin;
create extension if not exists pgtap with schema extensions;
select plan(88);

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

-- Konten: anna …001, carla …002, david …003, eva …004, admin …0ad
-- Gruppe 1 (…0001) ist für Anna (Carla organisiert, David hat 66,21 € gezahlt),
-- Gruppe 2 (…0002) ist für Annas Kind Ben (David organisiert, Carla dabei).
select pg_temp.logout();
select pg_temp.put('anna', pg_temp.pid('anna'));
select pg_temp.put('carla', pg_temp.pid('carla'));
select pg_temp.put('david', pg_temp.pid('david'));
select pg_temp.put('eva', pg_temp.pid('eva'));
select pg_temp.put('ben', (select id from public.profiles where type = 'child' and name = 'Ben'));
select pg_temp.put('admin', pg_temp.pid('wishlo_team'));

-- ---------------------------------------------------------------------------
-- Admin-Rechte
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select throws_ok($$ update public.accounts set is_admin = true where id = auth.uid() $$, '42501', null,
  'Niemand macht sich selbst zum Admin');
select throws_ok($$ update public.accounts set banned_at = null where id = auth.uid() $$, '42501', null,
  'Sperre ist nicht vom Client änderbar');
select lives_ok($$ update public.accounts set locale = 'en' where id = auth.uid() $$, 'Sprache bleibt änderbar');
select is(public.am_i_admin(), false, 'Anna ist kein Admin');
select throws_ok($$ select public.admin_get_queue() $$, '42501', null, 'Warteschlange nur für Admins');
select throws_ok($$ select public.admin_resolve('video', 'd0000000-0000-4000-8000-000000000001', 'hide', 'Test') $$,
  '42501', null, 'Entscheidungen nur für Admins');
select throws_ok($$ select public.admin_get_kpis() $$, '42501', null, 'Kennzahlen nur für Admins');
select throws_ok($$ select public.delete_account(auth.uid()) $$, '42501', null,
  'Löschen nur über die Edge Function (Service-Rolle)');
select pg_temp.anon();
select throws_ok($$ select public.export_my_data() $$, '42501', null, 'Gäste haben nichts zu exportieren');
select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');
select is(public.am_i_admin(), true, 'Admin erkannt');

-- ---------------------------------------------------------------------------
-- Datenexport
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select pg_temp.put('exp', public.export_my_data()::text);
select is(pg_temp.get('exp')::jsonb #>> '{account,email}', 'anna@example.com', 'Export: Konto');
select is(jsonb_array_length(pg_temp.get('exp')::jsonb -> 'profiles'), 2, 'Export: Hauptprofil und Ben');
select ok(jsonb_array_length(pg_temp.get('exp')::jsonb #> '{profiles,0,wishlists}') > 0, 'Export: Wunschlisten');
select is(jsonb_array_length(pg_temp.get('exp')::jsonb -> 'gift_groups'), 0,
  'Export: keine Gruppe, in der Anna beschenkt wird');
select is(position('Espressomaschine für Anna' in pg_temp.get('exp')), 0,
  'Export verrät die Überraschung nicht');
select is(position('invite_token' in pg_temp.get('exp')) + position('share_token' in pg_temp.get('exp')), 0,
  'Export enthält keine geheimen Links');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select is(jsonb_array_length(public.export_my_data() -> 'gift_groups'), 2, 'David: beide Gruppen');
select is((select sum(jsonb_array_length(g -> 'payments'))::int
           from jsonb_array_elements(public.export_my_data() -> 'gift_groups') g), 1, 'David: seine Zahlung');

-- ---------------------------------------------------------------------------
-- Melden und Warteschlange
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
insert into public.reports (reporter_profile_id, target_type, target_id, reason)
values (pg_temp.gid('carla'), 'video', 'd0000000-0000-4000-8000-000000000001', 'Werbung ohne Kennzeichnung');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
insert into public.reports (reporter_profile_id, target_type, target_id, reason)
values (pg_temp.gid('david'), 'video', 'd0000000-0000-4000-8000-000000000001', 'Spam'),
       (pg_temp.gid('david'), 'comment', '70000000-0000-4000-8000-000000000001', 'unfreundlich');

select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');
select pg_temp.put('q', public.admin_get_queue()::text);
select is((select (i ->> 'reporter_count')::int from jsonb_array_elements(pg_temp.get('q')::jsonb) i
           where i ->> 'target_id' = 'd0000000-0000-4000-8000-000000000001'), 2,
  'Video mit zwei Meldungen in der Warteschlange');
select is((pg_temp.get('q')::jsonb -> 0 ->> 'target_id'), 'd0000000-0000-4000-8000-000000000001',
  'Meiste Meldungen zuerst');
select is((select i ->> 'source' from jsonb_array_elements(pg_temp.get('q')::jsonb) i
           where i ->> 'target_id' = 'd0000000-0000-4000-8000-000000000005'), 'auto',
  'Video aus der automatischen Prüfung in derselben Warteschlange');
select is((select i #>> '{target,author_handle}' from jsonb_array_elements(pg_temp.get('q')::jsonb) i
           where i ->> 'target_id' = 'd0000000-0000-4000-8000-000000000001'), 'eva', 'Vorschau nennt die Erstellerin');
select ok(not exists (select 1 from jsonb_array_elements(pg_temp.get('q')::jsonb) i where i -> 'target' ? 'account_id'),
  'Vorschau ohne Konto-ID');
select throws_ok($$ select public.admin_get_queue('alles') $$, '22023', null, 'Unbekannter Filter');
select throws_ok($$ select public.admin_resolve('video', 'd0000000-0000-4000-8000-000000000001', 'hide', ' ') $$,
  '22023', null, 'Ausblenden nur mit Begründung');
select throws_ok($$ select public.admin_resolve('profile', pg_temp.gid('eva'), 'delete', 'Begründung') $$,
  '22023', null, 'Profile werden nicht gelöscht, nur gesperrt');
select throws_ok($$ select public.admin_resolve('video', gen_random_uuid(), 'hide', 'Begründung') $$,
  'WL404', null, 'Unbekannter Inhalt');

-- Kommentar: Meldung abweisen
select is(public.admin_resolve('comment', '70000000-0000-4000-8000-000000000001', 'dismiss') ->> 'action', 'dismiss',
  'Meldung abgewiesen');
select pg_temp.logout();
select is((select status::text from public.reports where target_id = '70000000-0000-4000-8000-000000000001'),
  'rejected', 'Meldung steht auf abgewiesen');
select is((select status::text from public.comments where id = '70000000-0000-4000-8000-000000000001'),
  'visible', 'Kommentar bleibt sichtbar');

-- Automatisch markiertes Video freigeben
select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');
select lives_ok($$ select public.admin_resolve('video', 'd0000000-0000-4000-8000-000000000005', 'dismiss') $$,
  'Video aus der Prüfung freigegeben');
select pg_temp.logout();
select is((select status::text from public.videos where id = 'd0000000-0000-4000-8000-000000000005'), 'live',
  'Freigegebenes Video ist live');

-- Video ausblenden: Begründung, Benachrichtigung, Widerspruch
select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');
select pg_temp.put('r1', public.admin_resolve('video', 'd0000000-0000-4000-8000-000000000001', 'hide',
                                               'Unzulässige Werbung')::text);
select is(pg_temp.get('r1')::jsonb ->> 'action', 'hide', 'Video ausgeblendet');
select is((pg_temp.get('r1')::jsonb ->> 'strikes')::int, 1, 'Erster Verstoß gezählt');
select is((pg_temp.get('r1')::jsonb ->> 'ban_suggested')::boolean, false, 'Noch keine Sperre vorgeschlagen');
select pg_temp.logout();
select is((select status::text from public.videos where id = 'd0000000-0000-4000-8000-000000000001'), 'removed',
  'Video ist entfernt');
select is((select count(*)::int from public.reports
           where target_id = 'd0000000-0000-4000-8000-000000000001' and status = 'resolved'), 2,
  'Alle Meldungen erledigt');
select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');
select is(jsonb_array_length(public.admin_get_queue('closed')), 2, 'Verlauf zeigt erledigte Fälle');

select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select is((select data ->> 'reason' from public.notifications where kind = 'moderation'), 'Unzulässige Werbung',
  'Eva erfährt den Grund');
select pg_temp.put('a1', public.get_my_moderation_actions() -> 0 ->> 'id');
select is((public.get_my_moderation_actions() -> 0 ->> 'can_appeal')::boolean, true, 'Widerspruch möglich');
select is((select count(*)::int from public.moderation_actions), 1, 'Eva sieht ihre Entscheidung');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select is((select count(*)::int from public.moderation_actions), 0, 'Carla sieht fremde Entscheidungen nicht');
select is(jsonb_array_length(public.get_my_moderation_actions()), 0, 'Carla hat keine Entscheidungen');
select throws_ok($$ select public.appeal_moderation_action(pg_temp.gid('a1'), 'Ich widerspreche') $$, 'WL404', null,
  'Nur die Betroffene kann widersprechen');

select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select throws_ok($$ select public.appeal_moderation_action(pg_temp.gid('a1'), 'x') $$, '22023', null,
  'Widerspruch braucht eine Begründung');
select lives_ok($$ select public.appeal_moderation_action(pg_temp.gid('a1'), 'Das Video ist als Werbung markiert.') $$,
  'Eva legt Widerspruch ein');
select throws_ok($$ select public.appeal_moderation_action(pg_temp.gid('a1'), 'Nochmal') $$, 'WL409', null,
  'Nur ein Widerspruch je Entscheidung');

select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');
select is(jsonb_array_length(public.admin_get_appeals()), 1, 'Admin sieht den Widerspruch');
select is((public.admin_get_kpis() ->> 'open_appeals')::int, 1, 'Kennzahl: offene Widersprüche');
select lives_ok($$ select public.admin_decide_appeal(pg_temp.gid('a1'), true, 'Kennzeichnung war vorhanden') $$,
  'Widerspruch stattgegeben');
select pg_temp.logout();
select is((select status::text from public.videos where id = 'd0000000-0000-4000-8000-000000000001'), 'live',
  'Video wieder live');
select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');
select throws_ok($$ select public.admin_decide_appeal(pg_temp.gid('a1'), false) $$, 'WL404', null,
  'Widerspruch ist entschieden');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select is(public.get_my_moderation_actions() -> 0 ->> 'appeal_status', 'reverted', 'Eva sieht das Ergebnis');
select is((select (data ->> 'reverted')::boolean from public.notifications where kind = 'appeal_decided'), true,
  'Eva wird über das Ergebnis benachrichtigt');

-- Wiederholte Verstöße: Sperre wird vorgeschlagen
select pg_temp.logout();
update public.app_settings set value = '1'::jsonb where key = 'strikes_until_ban';
-- (Carlas Meldung zu Video …0002 liegt schon in den Testdaten)
select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');
select is((public.admin_resolve('video', 'd0000000-0000-4000-8000-000000000002', 'hide', 'Spam')
           ->> 'ban_suggested')::boolean, true, 'Nach wiederholtem Verstoß wird Sperre vorgeschlagen');

-- Nachricht ausblenden
select pg_temp.logout();
select pg_temp.put('cm', (select id from public.messages
                          where conversation_id = '80000000-0000-4000-8000-000000000002' limit 1));
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select public.report_chat('message', pg_temp.gid('cm'), 'Belästigung');
select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');
select throws_ok($$ select public.admin_resolve('message', pg_temp.gid('cm'), 'delete', 'Belästigung') $$,
  '22023', null, 'Nachrichten werden ausgeblendet, nicht gelöscht');
select lives_ok($$ select public.admin_resolve('message', pg_temp.gid('cm'), 'hide', 'Belästigung') $$, 'Nachricht ausgeblendet');
select pg_temp.logout();
select ok((select deleted_at is not null and body is null from public.messages where id = pg_temp.gid('cm')),
  'Nachricht ist geleert');

-- Sperre
select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');
select throws_ok($$ select public.admin_resolve('profile', pg_temp.gid('admin'), 'ban', 'Test') $$, 'WL409', null,
  'Admin sperrt sich nicht selbst');
select lives_ok($$ select public.admin_resolve('profile', pg_temp.gid('eva'), 'ban', 'Wiederholter Spam') $$,
  'Eva wird gesperrt');
select pg_temp.logout();
select ok((select banned_at is not null from public.accounts where id = 'a0000000-0000-4000-8000-000000000004'),
  'Konto als gesperrt markiert');
select ok((select banned_until > now() from auth.users where id = 'a0000000-0000-4000-8000-000000000004'),
  'Login gesperrt');
select is((select visibility::text from public.profiles where id = pg_temp.gid('eva')), 'link',
  'Profil nicht mehr öffentlich');
select is((select count(*)::int from auth.sessions where user_id = 'a0000000-0000-4000-8000-000000000004'), 0,
  'Sitzungen beendet');

-- ---------------------------------------------------------------------------
-- Konto löschen
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select is(public.get_account_deletion_blockers() -> 0 ->> 'reason', 'money',
  'Carla organisiert eine Gruppe mit Geld: blockiert');
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is(jsonb_array_length(public.get_account_deletion_blockers()), 0,
  'Anna: nichts blockiert (ihre eigene Gruppe bleibt geheim)');

-- Vorbereitung: David wird zweites Elternteil von Ben, Anna schreibt Carla
insert into public.profile_managers (profile_id, account_id, role)
values (pg_temp.gid('ben'), 'a0000000-0000-4000-8000-000000000003', 'co_parent');
select pg_temp.put('am', public.send_message('80000000-0000-4000-8000-000000000002', 'text', 'Bis später!') ->> 'id');
select pg_temp.logout();
insert into storage.objects (bucket_id, name, owner_id)
values ('avatars', 'a0000000-0000-4000-8000-000000000001/avatar.jpg', 'a0000000-0000-4000-8000-000000000001');

select pg_temp.service();
select throws_ok($$ select public.delete_account('a0000000-0000-4000-8000-000000000002') $$, 'WL409', null,
  'Carla kann erst nach Abschluss der Gruppe löschen');
select pg_temp.put('del', public.delete_account('a0000000-0000-4000-8000-000000000001')::text);
select is((select c ->> 'path' from jsonb_array_elements(pg_temp.get('del')::jsonb -> 'cleanup') c
           where c ->> 'bucket' = 'avatars'), 'a0000000-0000-4000-8000-000000000001/avatar.jpg',
  'Avatar zum Löschen vorgemerkt');
select pg_temp.logout();
select is((select count(*)::int from auth.users where id = 'a0000000-0000-4000-8000-000000000001'), 0, 'Login gelöscht');
select is((select count(*)::int from public.accounts where id = 'a0000000-0000-4000-8000-000000000001'), 0, 'Konto gelöscht');
select ok((select account_id is null and deleted_at is not null and handle is null
           from public.profiles where id = pg_temp.gid('anna')),
  'Annas Profil bleibt nur als anonymer Platzhalter (sie ist Empfängerin einer Gruppe)');
select is((select collected_cents from public.gift_groups where id = '90000000-0000-4000-8000-000000000001'), 6621,
  'Gruppe und Geld für Anna bleiben unberührt');
select is((select count(*)::int from public.payments where group_id = '90000000-0000-4000-8000-000000000001'), 1,
  'Zahlung bleibt erhalten');
select is((select count(*)::int from public.wishlists where profile_id = pg_temp.gid('anna')), 0,
  'Annas Wunschlisten sind weg');
select is((select count(*)::int from public.friendships where pg_temp.gid('anna') in (profile_a, profile_b)), 0,
  'Freundschaften sind weg');
select ok((select body is null and deleted_at is not null from public.messages where id = pg_temp.gid('am')),
  'Annas Nachrichten sind geleert');
select is((select count(*)::int from public.conversation_members where profile_id = pg_temp.gid('anna')), 0,
  'Anna ist in keinem Chat mehr');
select is((select account_id from public.profiles where id = pg_temp.gid('ben')),
  'a0000000-0000-4000-8000-000000000003'::uuid, 'Ben gehört jetzt David (zweites Elternteil)');
select is((select role::text from public.profile_managers where profile_id = pg_temp.gid('ben')), 'owner',
  'David ist Inhaber von Bens Profil');
select app.notify(pg_temp.gid('anna'), 'test', null, '{}');
select is((select count(*)::int from public.notifications where profile_id = pg_temp.gid('anna')), 0,
  'Keine Benachrichtigungen an gelöschte Profile');

select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select is(public.get_gift_group('90000000-0000-4000-8000-000000000001') #>> '{recipient,name}', 'Anna',
  'David sieht die Gruppe weiter');

-- Gesperrte Creatorin ohne Geldspuren: alles weg, Videos zum Löschen bei Mux vorgemerkt
select pg_temp.logout();
update public.videos set stream_id = 'asset-eva-1' where id = 'd0000000-0000-4000-8000-000000000004';
select pg_temp.service();
select pg_temp.put('del2', public.delete_account('a0000000-0000-4000-8000-000000000004')::text);
select ok(exists (select 1 from jsonb_array_elements(pg_temp.get('del2')::jsonb -> 'cleanup') c
                  where c ->> 'mux_asset_id' = 'asset-eva-1'), 'Mux-Asset zum Löschen vorgemerkt');
select pg_temp.logout();
select is((select count(*)::int from public.profiles where id = pg_temp.gid('eva')), 0, 'Evas Profil ist gelöscht');
select is((select count(*)::int from public.videos where creator_profile_id = pg_temp.gid('eva')), 0,
  'Evas Videos sind gelöscht');
select is((select target_account_id from public.moderation_actions where target_type = 'profile'), null,
  'Entscheidungen bleiben ohne Kontobezug');

-- Aufräum-Warteschlange
select pg_temp.service();
select ok(jsonb_array_length(coalesce((select jsonb_agg(x) from public.claim_media_cleanup(10) x), '[]')) >= 2,
  'Edge Function holt die Aufräumaufträge');
select lives_ok($$ select public.complete_media_cleanup((select array_agg(id) from public.media_cleanup), '{}') $$,
  'Erledigte Aufträge werden entfernt');
select is((select count(*)::int from public.media_cleanup), 0, 'Warteschlange leer');

select * from finish();
rollback;
