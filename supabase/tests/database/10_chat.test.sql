-- Meilenstein 8: Chat
-- Einzelchat (Freunde sofort, sonst Anfrage), Gruppenchat, Geschenkgruppen-Chat
-- (Mitglieder folgen der Gruppe, der Beschenkte nie), Nachrichtenarten,
-- Löschen, Reaktionen, Lesebestätigung, Stummschalten, Blockieren, Melden,
-- Tipp-Kanal, Medien-Speicher und die Push-Warteschlange.
begin;
create extension if not exists pgtap with schema extensions;
select plan(121);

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
create function pg_temp.child() returns uuid language sql security definer as $$
  select id from public.profiles where type = 'child' limit 1
$$;
create function pg_temp.gift_chat(p_group uuid) returns uuid language sql security definer as $$
  select id from public.conversations where gift_group_id = p_group
$$;
create function pg_temp.outbox(p_account uuid, p_kind text) returns integer language sql security definer as $$
  select count(*)::int from public.push_outbox where account_id = p_account and kind = p_kind
$$;
create function pg_temp.is_member(p_conv uuid, p_profile uuid) returns boolean language sql security definer as $$
  select exists (select 1 from public.conversation_members where conversation_id = p_conv and profile_id = p_profile)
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

-- Konten: anna …001, carla …002, david …003, eva …004 (öffentlich, mit niemandem befreundet)
-- Gruppe 1 (…0001) ist für Anna, Carla organisiert, David ist dabei.

-- ---------------------------------------------------------------------------
-- Geräte für Push
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select lives_ok($$ select public.register_push_token('token-anna-000000000000000000', 'android') $$,
  'Anna meldet ihr Gerät an');
select throws_ok($$ select public.register_push_token('kurz', 'android') $$, '22023', null,
  'Zu kurzer Token wird abgelehnt');
select throws_ok($$ select public.register_push_token('token-anna-000000000000000000', 'fax') $$, '22023', null,
  'Unbekannte Plattform wird abgelehnt');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select public.register_push_token('token-carla-00000000000000000', 'ios');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select public.register_push_token('token-david-00000000000000000', 'android');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select public.register_push_token('token-eva-0000000000000000000', 'android');
select is((select count(*)::int from public.push_tokens), 1, 'Eva sieht nur ihr eigenes Gerät');
select throws_ok($$ insert into public.push_tokens (token, account_id, platform)
                    values ('token-fremd-00000000000000000', 'a0000000-0000-4000-8000-000000000001', 'ios') $$,
  '42501', null, 'Geräte nur über die Funktion anmelden');

-- ---------------------------------------------------------------------------
-- Einzelchat unter Freunden: Carla und David
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select pg_temp.put('cd', public.start_direct_chat(pg_temp.pid('david')));
select is(public.start_direct_chat(pg_temp.pid('david')), pg_temp.gid('cd'), 'Derselbe Chat beim zweiten Öffnen');
select is(public.get_conversation(pg_temp.gid('cd')) ->> 'request', null, 'Unter Freunden keine Anfrage');
select is(public.get_conversation(pg_temp.gid('cd')) -> 'partner' ->> 'name',
  (select name from public.profiles where handle = 'david'), 'Carla sieht David als Gegenüber');
select throws_ok($$ select public.start_direct_chat(pg_temp.pid('carla')) $$, 'WL404', null,
  'Kein Chat mit sich selbst');
select throws_ok($$ select public.start_direct_chat(pg_temp.child()) $$, 'WL404', null,
  'Kein Chat mit einem Kinderprofil');
select throws_ok($$ insert into public.messages (conversation_id, sender_profile_id, body)
                    values (pg_temp.gid('cd'), pg_temp.pid('carla'), 'direkt') $$,
  '42501', null, 'Nachrichten nur über send_message');

select pg_temp.put('m1', public.send_message(pg_temp.gid('cd'), 'text', '  Hallo David  ',
  p_client_id => '11111111-1111-4111-8111-111111111111') ->> 'id');
select is((public.get_message(pg_temp.gid('m1')) ->> 'body'), 'Hallo David', 'Text wird getrimmt gespeichert');
select is(public.send_message(pg_temp.gid('cd'), 'text', 'Hallo David',
  p_client_id => '11111111-1111-4111-8111-111111111111') ->> 'id', pg_temp.get('m1'),
  'Doppelt gesendet (gleiche client_id) ergibt dieselbe Nachricht');
select is((select count(*)::int from public.messages where conversation_id = pg_temp.gid('cd')), 1,
  'Nur eine Nachricht gespeichert');
select throws_ok($$ select public.send_message(pg_temp.gid('cd'), 'text', '   ') $$, '22023', null,
  'Leere Nachricht wird abgelehnt');
select throws_ok($$ select public.send_message(pg_temp.gid('cd'), 'text', repeat('x', 4001)) $$, '22023', null,
  'Zu lange Nachricht wird abgelehnt');
select throws_ok($$ select public.send_message(pg_temp.gid('cd'), 'poll', 'Was schenken wir?') $$, '22023', null,
  'Umfragen kommen später');
select throws_ok($$ select public.send_message(pg_temp.gid('cd'), 'shared_video',
                      p_shared_video_id => 'd0000000-0000-4000-8000-000000000005') $$, 'WL404', null,
  'Video in Prüfung kann nicht geteilt werden');
select pg_temp.put('mv', public.send_message(pg_temp.gid('cd'), 'shared_video',
  p_shared_video_id => 'd0000000-0000-4000-8000-000000000001') ->> 'id');
select ok(public.get_message(pg_temp.gid('mv')) -> 'shared_video' ->> 'id' = 'd0000000-0000-4000-8000-000000000001',
  'Geteiltes Feed-Video kommt als Karte');
select pg_temp.put('mp', public.send_message(pg_temp.gid('cd'), 'shared_product',
  p_shared_product_id => 'c0000000-0000-4000-8000-000000000001') ->> 'id');
select is(public.get_message(pg_temp.gid('mp')) -> 'shared_product' ->> 'title', 'Siebträger-Espressomaschine',
  'Geteiltes Produkt kommt als Karte');
select throws_ok($$ select public.send_message(pg_temp.gid('cd'), 'shared_product',
                      p_shared_product_id => gen_random_uuid()) $$, 'WL404', null,
  'Unbekanntes Produkt wird abgelehnt');

select pg_temp.logout();
select is(pg_temp.outbox('a0000000-0000-4000-8000-000000000003', 'chat_message'), 3,
  'David bekommt für jede Nachricht einen Push');
select is(pg_temp.outbox('a0000000-0000-4000-8000-000000000002', 'chat_message'), 0,
  'Carla bekommt keinen Push für eigene Nachrichten');
select is((select data ->> 'sender' from public.push_outbox
           where account_id = 'a0000000-0000-4000-8000-000000000003' order by created_at limit 1),
  (select name from public.profiles where handle = 'carla'), 'Push nennt die Absenderin');
select ok((select last_message_at from public.conversations where id = pg_temp.gid('cd')) is not null,
  'Chat merkt sich die letzte Nachricht');

-- Lesen und ungelesen
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select is((public.get_conversation(pg_temp.gid('cd')) ->> 'unread')::int, 3, 'David hat drei ungelesene');
select ok(public.get_unread_chats() >= 1, 'Badge zählt den Chat');
select is(jsonb_array_length(public.get_messages(pg_temp.gid('cd'))), 3, 'David lädt die Nachrichten');
select is(jsonb_array_length(public.get_messages(pg_temp.gid('cd'), p_limit => 1)), 1, 'Seitenweise laden');
select public.mark_conversation_read(pg_temp.gid('cd'));
select is((public.get_conversation(pg_temp.gid('cd')) ->> 'unread')::int, 0, 'Gelesen: nichts mehr ungelesen');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select ok(public.get_conversation(pg_temp.gid('cd')) -> 'partner' ->> 'last_read_at' is not null,
  'Carla sieht die Lesebestätigung');

-- Reaktionen
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select lives_ok($$ select public.react_to_message(pg_temp.gid('m1'), '❤️') $$, 'David reagiert mit Herz');
select lives_ok($$ select public.react_to_message(pg_temp.gid('m1'), '🎁') $$, 'David ändert die Reaktion');
select throws_ok($$ select public.react_to_message(pg_temp.gid('m1'), '🤡') $$, '22023', null,
  'Nur die festen Reaktionen');
select is(public.get_message(pg_temp.gid('m1')) -> 'reactions', '[{"emoji": "🎁", "count": 1, "mine": true}]'::jsonb,
  'Eine Reaktion pro Person');
select throws_ok($$ select public.delete_message(pg_temp.gid('m1')) $$, 'WL404', null,
  'David kann Carlas Nachricht nicht löschen');

-- Löschen
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select lives_ok($$ select public.delete_message(pg_temp.gid('m1')) $$, 'Carla löscht ihre Nachricht');
select is(public.get_message(pg_temp.gid('m1')) ->> 'deleted', 'true', 'Nachricht ist als gelöscht markiert');
select is(public.get_message(pg_temp.gid('m1')) ->> 'body', null, 'Inhalt ist weg');
select is(public.get_message(pg_temp.gid('m1')) -> 'reactions', '[]'::jsonb, 'Reaktionen sind weg');
select pg_temp.logout();
update public.messages set created_at = now() - interval '2 hours' where id = pg_temp.gid('mp');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select throws_ok($$ select public.delete_message(pg_temp.gid('mp')) $$, 'WL409', 'too late',
  'Nach einer Stunde kann man nicht mehr löschen');

-- Stummschalten
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select public.set_conversation_muted(pg_temp.gid('cd'), now() + interval '1 hour');
select is(public.get_conversation(pg_temp.gid('cd')) ->> 'muted', 'true', 'David hat den Chat stummgeschaltet');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select public.send_message(pg_temp.gid('cd'), 'text', 'Bist du da?');
select pg_temp.logout();
select is(pg_temp.outbox('a0000000-0000-4000-8000-000000000003', 'chat_message'), 3,
  'Stummgeschaltet: kein Push');

-- Zu viele Nachrichten pro Minute
update public.app_settings set value = '3' where key = 'messages_per_minute';
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select throws_ok($$ select public.send_message(pg_temp.gid('cd'), 'text', 'Spam') $$, 'WL429', null,
  'Grenze pro Minute');
select pg_temp.logout();
update public.app_settings set value = '30' where key = 'messages_per_minute';

-- Tipp-Anzeige: privater Kanal nur für Mitglieder
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select set_config('realtime.topic', 'chat:' || pg_temp.get('cd'), true);
select lives_ok($$ insert into realtime.messages (topic, extension, event, payload, private)
                   values ('chat:' || pg_temp.get('cd'), 'broadcast', 'typing', '{}', true) $$,
  'David darf im Chat-Kanal tippen');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select throws_ok($$ insert into realtime.messages (topic, extension, event, payload, private)
                    values ('chat:' || pg_temp.get('cd'), 'broadcast', 'typing', '{}', true) $$,
  '42501', null, 'Eva darf in fremden Chat-Kanälen nichts senden');
select set_config('realtime.topic', '', true);
select ok(exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime'
                  and schemaname = 'public' and tablename = 'messages'),
  'Neue Nachrichten kommen über Realtime');

-- Bilder und Videos im privaten Speicher
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select lives_ok($$ insert into storage.objects (bucket_id, name, owner_id, metadata)
                   values ('chat-media', pg_temp.get('cd') || '/bild.jpg', auth.uid()::text,
                           '{"size": 120000, "mimetype": "image/jpeg"}'),
                          ('chat-media', pg_temp.get('cd') || '/film.mp4', auth.uid()::text,
                           '{"size": 9000000, "mimetype": "video/mp4"}') $$,
  'Carla lädt Bild und Video in den Chat-Ordner');
select ok(public.send_message(pg_temp.gid('cd'), 'image', p_media_path => pg_temp.get('cd') || '/bild.jpg',
  p_media_width => 800, p_media_height => 600) ->> 'media_path' is not null, 'Bild senden');
select throws_ok($$ select public.send_message(pg_temp.gid('cd'), 'video', p_media_path => pg_temp.get('cd') || '/film.mp4',
                      p_media_duration_ms => 150000) $$, '22023', null, 'Video über 2 Minuten wird abgelehnt');
select lives_ok($$ select public.send_message(pg_temp.gid('cd'), 'video', p_media_path => pg_temp.get('cd') || '/film.mp4',
                      p_media_duration_ms => 30000) $$, 'Kurzes Video senden');
select throws_ok($$ select public.send_message(pg_temp.gid('cd'), 'image', p_media_path => pg_temp.get('cd') || '/film.mp4') $$,
  '22023', null, 'Video als Bild wird abgelehnt');
select throws_ok($$ select public.send_message(pg_temp.gid('cd'), 'image', p_media_path => pg_temp.get('cd') || '/fehlt.jpg') $$,
  '22023', null, 'Nicht hochgeladenes Bild wird abgelehnt');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select is((select count(*)::int from storage.objects where bucket_id = 'chat-media'), 2,
  'David sieht die Medien seines Chats');
select throws_ok($$ select public.send_message(pg_temp.gid('cd'), 'image', p_media_path => pg_temp.get('cd') || '/bild.jpg') $$,
  '22023', null, 'Fremde Uploads kann man nicht als eigene senden');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select is((select count(*)::int from storage.objects where bucket_id = 'chat-media'), 0,
  'Eva sieht keine fremden Chat-Medien');
select throws_ok($$ insert into storage.objects (bucket_id, name, owner_id, metadata)
                    values ('chat-media', pg_temp.get('cd') || '/eva.jpg', auth.uid()::text,
                            '{"size": 1, "mimetype": "image/jpeg"}') $$,
  '42501', null, 'Eva kann nicht in fremde Chats hochladen');
select throws_ok($$ select public.get_messages(pg_temp.gid('cd')) $$, 'WL404', null, 'Eva liest den Chat nicht');
select throws_ok($$ select public.send_message(pg_temp.gid('cd'), 'text', 'Hi') $$, 'WL404', null,
  'Eva schreibt nicht in fremde Chats');
select is((select count(*)::int from public.messages where conversation_id = pg_temp.gid('cd')), 0,
  'Eva sieht keine fremden Nachrichten');

-- ---------------------------------------------------------------------------
-- Nachrichtenanfrage: Carla schreibt Eva (öffentlich, nicht befreundet)
-- ---------------------------------------------------------------------------
select throws_ok($$ select public.start_direct_chat(pg_temp.pid('carla')) $$, 'WL404', null,
  'Eva kann Carlas privates Profil nicht anschreiben');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select pg_temp.put('ce', public.start_direct_chat(pg_temp.pid('eva')));
select is(public.get_conversation(pg_temp.gid('ce')) ->> 'request', 'outgoing', 'Carla hat eine Anfrage gestellt');
select public.send_message(pg_temp.gid('ce'), 'text', 'Hallo Eva');
select public.send_message(pg_temp.gid('ce'), 'text', 'Wir kennen uns vom Kurs');
select public.send_message(pg_temp.gid('ce'), 'text', 'Magst du mitschenken?');
select throws_ok($$ select public.send_message(pg_temp.gid('ce'), 'text', 'Hallo?') $$, 'WL409', 'request pending',
  'Ohne Antwort höchstens drei Nachrichten');
select throws_ok($$ select public.respond_chat_request(pg_temp.gid('ce'), true) $$, 'WL409', null,
  'Die eigene Anfrage kann man nicht annehmen');
select pg_temp.logout();
select is(pg_temp.outbox('a0000000-0000-4000-8000-000000000004', 'chat_request'), 3, 'Eva bekommt Anfrage-Pushes');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select is(public.get_conversation(pg_temp.gid('ce')) ->> 'request', 'incoming', 'Eva sieht die Anfrage');
select public.mark_conversation_read(pg_temp.gid('ce'));
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select is(public.get_conversation(pg_temp.gid('ce')) -> 'partner' ->> 'last_read_at', null,
  'Vor dem Annehmen sieht Carla nicht, ob Eva gelesen hat');
select ok(not exists (select 1 from jsonb_array_elements(public.get_conversation(pg_temp.gid('ce')) -> 'members') m
                      where m ->> 'is_me' = 'false' and m ->> 'last_read_at' is not null),
  'Auch nicht in der Mitgliederliste');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select lives_ok($$ select public.send_message(pg_temp.gid('ce'), 'text', 'Klar!') $$, 'Eva antwortet');
select is(public.get_conversation(pg_temp.gid('ce')) ->> 'request', null, 'Antworten nimmt die Anfrage an');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select ok(public.get_conversation(pg_temp.gid('ce')) -> 'partner' ->> 'last_read_at' is not null,
  'Danach gibt es Lesebestätigungen');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');

-- David fragt Eva an, Eva lehnt ab
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select pg_temp.put('de', public.start_direct_chat(pg_temp.pid('eva')));
select public.send_message(pg_temp.gid('de'), 'text', 'Hi Eva');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select lives_ok($$ select public.respond_chat_request(pg_temp.gid('de'), false) $$, 'Eva lehnt ab');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select throws_ok($$ select public.get_conversation(pg_temp.gid('de')) $$, 'WL404', null,
  'Abgelehnte Anfrage ist weg');

-- Zu viele Anfragen am Tag
select pg_temp.logout();
update public.app_settings set value = '0' where key = 'chat_requests_per_day';
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select throws_ok($$ select public.start_direct_chat(pg_temp.pid('eva')) $$, 'WL429', null,
  'Anfragen pro Tag sind begrenzt');
select pg_temp.logout();
update public.app_settings set value = '20' where key = 'chat_requests_per_day';

-- ---------------------------------------------------------------------------
-- Blockieren
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select lives_ok($$ select public.block_profile(pg_temp.pid('carla')) $$, 'Eva blockiert Carla');
select is(jsonb_array_length(public.get_blocked_profiles()), 1, 'Eva sieht ihre Blockliste');
select throws_ok($$ select public.send_message(pg_temp.gid('ce'), 'text', 'Tschüss') $$, 'WL409', 'cannot message',
  'Eva kann nicht mehr schreiben');
select is(public.get_conversation(pg_temp.gid('ce')) -> 'partner' ->> 'blocked_by_me', 'true',
  'Chat zeigt: blockiert');
select is(jsonb_array_length(public.get_messages(pg_temp.gid('ce'))), 1,
  'Carlas Nachrichten sind für Eva ausgeblendet');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select throws_ok($$ select public.send_message(pg_temp.gid('ce'), 'text', 'Warum?') $$, 'WL409', 'cannot message',
  'Carla kann Eva nicht mehr schreiben');
select throws_ok($$ select public.start_direct_chat(pg_temp.pid('eva')) $$, 'WL404', null,
  'Carla kann keinen neuen Chat mit Eva öffnen');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select lives_ok($$ select public.unblock_profile(pg_temp.pid('carla')) $$, 'Eva hebt die Blockierung auf');
select is(jsonb_array_length(public.get_messages(pg_temp.gid('ce'))), 4, 'Danach wieder alles sichtbar');

-- ---------------------------------------------------------------------------
-- Melden
-- ---------------------------------------------------------------------------
select lives_ok($$ select public.report_chat('message',
                     (select id from public.messages where conversation_id = pg_temp.gid('ce')
                      and body = 'Hallo Eva'), 'Belästigung') $$, 'Eva meldet eine Nachricht');
select lives_ok($$ select public.report_chat('message',
                     (select id from public.messages where conversation_id = pg_temp.gid('ce')
                      and body = 'Hallo Eva'), 'Belästigung') $$, 'Doppelt melden schadet nicht');
select throws_ok($$ select public.report_chat('message',
                      (select id from public.messages where conversation_id = pg_temp.gid('ce')
                       and body = 'Klar!'), 'Test') $$, 'WL404', null, 'Eigene Nachricht melden geht nicht');
select throws_ok($$ select public.report_chat('profile', pg_temp.pid('carla'), '  ') $$, '22023', null,
  'Meldung braucht einen Grund');
select lives_ok($$ select public.report_chat('profile', pg_temp.pid('carla'), 'Spam') $$, 'Eva meldet Carlas Profil');
select pg_temp.logout();
select is((select count(*)::int from public.reports where reporter_profile_id = pg_temp.pid('eva')), 2,
  'Zwei Meldungen gespeichert');

-- ---------------------------------------------------------------------------
-- Gruppenchat
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select throws_ok($$ select public.create_group_chat('Nur Eva', array[pg_temp.pid('eva')]) $$, '22023', 'no members',
  'Gruppenchat nur mit Freunden');
select throws_ok($$ select public.create_group_chat('  ', array[pg_temp.pid('david')]) $$, '22023', 'invalid title',
  'Gruppenchat braucht einen Namen');
select pg_temp.put('gc', public.create_group_chat('Geburtstag Eva',
  array[pg_temp.pid('david'), pg_temp.pid('eva'), pg_temp.child()]));
select is((public.get_conversation(pg_temp.gid('gc')) ->> 'members_count')::int, 2,
  'Nur Freunde werden aufgenommen (kein Kind, keine Fremden)');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select lives_ok($$ select public.rename_group_chat(pg_temp.gid('gc'), 'Party') $$, 'David benennt um');
select is(public.add_chat_members(pg_temp.gid('gc'), array[pg_temp.pid('anna')]), 1, 'David holt Anna dazu');
select lives_ok($$ select public.leave_conversation(pg_temp.gid('gc')) $$, 'David verlässt den Chat');
select throws_ok($$ select public.get_messages(pg_temp.gid('gc')) $$, 'WL404', null, 'Danach ist er draußen');
select pg_temp.logout();
select throws_ok($$ insert into public.conversation_members (conversation_id, profile_id)
                    values (pg_temp.gid('gc'), pg_temp.child()) $$, null,
  'Kinderprofile können in keinem Chat sein');

-- ---------------------------------------------------------------------------
-- Geschenkgruppen-Chat: folgt der Gruppe, der Beschenkte ist nie dabei
-- ---------------------------------------------------------------------------
select pg_temp.put('gift', pg_temp.gift_chat('90000000-0000-4000-8000-000000000001')::text);
select ok(pg_temp.is_member(pg_temp.gid('gift'), pg_temp.pid('carla'))
          and pg_temp.is_member(pg_temp.gid('gift'), pg_temp.pid('david')),
  'Organisatorin und Mitglied sind im Chat');
select ok(not pg_temp.is_member(pg_temp.gid('gift'), pg_temp.pid('anna')), 'Anna (Beschenkte) ist nicht im Chat');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select is(public.get_gift_group_chat('90000000-0000-4000-8000-000000000001'), pg_temp.gid('gift'),
  'David findet den Chat seiner Gruppe');
select lives_ok($$ select public.send_message(pg_temp.gid('gift'), 'text', 'Ich besorge die Karte') $$,
  'David schreibt in den Geschenkgruppen-Chat');
select throws_ok($$ select public.leave_conversation(pg_temp.gid('gift')) $$, '22023', null,
  'Geschenkgruppen-Chat verlässt man mit der Gruppe');
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.get_messages(pg_temp.gid('gift')) $$, 'WL404', null,
  'Anna kann den Chat nicht lesen');
select is(public.get_gift_group_chat('90000000-0000-4000-8000-000000000001'), null,
  'Anna findet den Chat nicht');
select ok(not exists (select 1 from jsonb_array_elements(public.get_conversations()) c
                      where c ->> 'type' = 'gift_group' and c -> 'gift_group' ->> 'id' = '90000000-0000-4000-8000-000000000001'),
  'Anna sieht den Chat nicht in ihrer Liste');
select pg_temp.logout();
select ok(not exists (select 1 from public.push_outbox
                      where account_id = 'a0000000-0000-4000-8000-000000000001'
                        and data ->> 'conversation_id' = pg_temp.get('gift')),
  'Anna bekommt keinen Push aus dem Chat');

select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select public.join_gift_group(p_invite_token => 'seed-invite-anna-espresso-0123456789abcdef');
select pg_temp.logout();
select ok(pg_temp.is_member(pg_temp.gid('gift'), pg_temp.pid('eva')), 'Eva tritt der Gruppe bei und ist im Chat');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select public.leave_gift_group('90000000-0000-4000-8000-000000000001');
select pg_temp.logout();
select ok(not pg_temp.is_member(pg_temp.gid('gift'), pg_temp.pid('eva')), 'Eva verlässt die Gruppe und den Chat');

-- Blockieren beendet die Freundschaft; Nachrichten Blockierter sind ausgeblendet
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select public.send_message('80000000-0000-4000-8000-000000000003', 'text', 'Ich bin dabei');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select public.block_profile(pg_temp.pid('anna'));
select ok(not exists (select 1 from jsonb_array_elements(public.get_messages('80000000-0000-4000-8000-000000000003')) m
                      where m ->> 'body' = 'Ich bin dabei'), 'David sieht Annas Nachricht nicht mehr');
select pg_temp.logout();
select ok(not app.are_friends(pg_temp.pid('anna'), pg_temp.pid('david')), 'Blockieren beendet die Freundschaft');
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select public.send_message('80000000-0000-4000-8000-000000000003', 'text', 'Noch da?');
select pg_temp.logout();
select ok(not exists (select 1 from public.push_outbox
                      where account_id = 'a0000000-0000-4000-8000-000000000003'
                        and data ->> 'preview' = 'Noch da?'), 'Kein Push von Blockierten');

-- ---------------------------------------------------------------------------
-- Hinweise werden zu Pushes; Auslieferung nur durchs Backend
-- ---------------------------------------------------------------------------
select app.notify(pg_temp.pid('carla'), 'group_funded', '90000000-0000-4000-8000-000000000001');
select is(pg_temp.outbox('a0000000-0000-4000-8000-000000000002', 'group_funded'), 1, 'Hinweis wird zum Push');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select throws_ok($$ select public.claim_push_jobs() $$, '42501', null, 'Nutzer holen keine Push-Aufträge');
select throws_ok($$ select * from public.push_outbox $$, '42501', null, 'Nutzer sehen die Warteschlange nicht');
select pg_temp.anon();
select throws_ok($$ select public.get_conversations() $$, '42501', null, 'Ohne Login keine Chats');

select pg_temp.service();
select pg_temp.put('jobs', public.claim_push_jobs(500)::text);
select ok(jsonb_array_length(pg_temp.get('jobs')::jsonb) >= 8, 'Backend holt die offenen Pushes');
select ok(not exists (select 1 from jsonb_array_elements(pg_temp.get('jobs')::jsonb) j
                      where jsonb_array_length(j -> 'tokens') = 0), 'Jeder Auftrag hat Geräte');
select is(jsonb_array_length(public.claim_push_jobs(500)), 0, 'Geholte Aufträge sind gesperrt');
select public.complete_push_job((j ->> 'id')::uuid, true, null,
         case when j -> 'tokens' ? 'token-david-00000000000000000' then array['token-david-00000000000000000'] else '{}' end)
from jsonb_array_elements(pg_temp.get('jobs')::jsonb) j;
select pg_temp.logout();
select is((select count(*)::int from public.push_outbox where sent_at is null), 0, 'Alle als gesendet markiert');
select ok(not exists (select 1 from public.push_tokens where token = 'token-david-00000000000000000'),
  'Ungültiges Gerät wird entfernt');

-- Gerät wechselt das Konto
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select public.register_push_token('token-eva-0000000000000000000', 'android');
select pg_temp.logout();
select is((select account_id from public.push_tokens where token = 'token-eva-0000000000000000000'),
  'a0000000-0000-4000-8000-000000000003'::uuid, 'Angemeldetes Gerät gehört dem neuen Konto');

select * from finish();
rollback;
