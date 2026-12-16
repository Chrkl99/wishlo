-- Meilenstein 3: Feed, Kinderfilter, Reaktionen, Kommentare, Melden, Signale
begin;
create extension if not exists pgtap with schema extensions;
select plan(38);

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

-- Konten: Anna 1, Carla 2, David 3, Eva 4; Ben = Kind von Anna
-- Videos: 1 Espresso (eva), 2 E-Reader (eva, Werbung), 3 Rucksack (carla), 4 Feuerwehr (eva, 6–9),
--         5 Fernglas (review), 6 Kopfhörer (eva, 14–17), 8 Kartenspiel (david), 9 Yoga (eva, Werbung),
--         11 Stapelturm (eva, 3–5), 12 Detektiv (carla, 6–9, kein Werbung)

-- ---------------------------------------------------------------------------
-- Feed "Für dich"
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');

select ok(
  (select count(*) from public.get_feed(pg_temp.pid('anna'), 'for_you', 30)) > 5,
  'Anna bekommt einen Feed');
select ok(
  not exists (select 1 from public.get_feed(pg_temp.pid('anna'), 'for_you', 30)
              where video_id = 'd0000000-0000-4000-8000-000000000005'),
  'Videos in Prüfung erscheinen nicht im Feed');
select ok(
  not exists (select 1 from public.get_feed(pg_temp.pid('anna'), 'for_you', 30)
              where product_id = 'c0000000-0000-4000-8000-000000000003'),
  '"Hab ich schon" blendet das Produkt aus');
select ok(
  (select bool_and((price_from_cents is not null) = (kind = 'wishlo'))
   from public.get_feed(pg_temp.pid('anna'), 'for_you', 30)),
  'Wishlo-Videos haben einen "Preis ab", gesponserte nie');
select is(
  (select price_from_cents from public.get_feed(pg_temp.pid('anna'), 'for_you', 30)
   where product_id = 'c0000000-0000-4000-8000-000000000001'),
  12499,
  '"Preis ab" ist der niedrigste aktuelle Preis der Links (ohne Versand)');
select is(
  (select count(*)::int from public.get_feed(pg_temp.pid('anna'), 'for_you', 3)),
  3,
  'Limit wird eingehalten');
select ok(
  not exists (select 1 from public.get_feed(pg_temp.pid('anna'), 'for_you', 30,
                array['d0000000-0000-4000-8000-000000000001'::uuid])
              where video_id = 'd0000000-0000-4000-8000-000000000001'),
  'Bereits gezeigte Videos lassen sich ausschließen (Nachladen)');
select ok(
  (select score from public.get_feed(pg_temp.pid('anna'), 'for_you', 30)
   where video_id = 'd0000000-0000-4000-8000-000000000010')
  > (select score from public.get_feed(pg_temp.pid('anna'), 'for_you', 30)
     where video_id = 'd0000000-0000-4000-8000-000000000009'),
  'Interessen (Küche) gewichten höher als fremde Kategorien (Sport)');
select throws_ok(
  $$ select * from public.get_feed(pg_temp.pid('anna'), 'trending') $$,
  '22023', null, 'Unbekannter Tab wird abgelehnt');

-- Gesehen -> nach hinten
create temp table before_view as
  select score from public.get_feed(pg_temp.pid('anna'), 'for_you', 30)
  where video_id = 'd0000000-0000-4000-8000-000000000014';
select public.set_analytics_consent(true);
select lives_ok(
  $$ select public.record_view(pg_temp.pid('anna'), 'd0000000-0000-4000-8000-000000000014', 12000, false, true) $$,
  'Aufruf wird gespeichert');
select lives_ok(
  $$ select public.record_view(pg_temp.pid('anna'), 'd0000000-0000-4000-8000-000000000014', 5000, true, true) $$,
  'Zweiter Aufruf addiert die Verweildauer');
select is(
  (select row(watch_ms, view_count, completed)::text from public.video_views
   where profile_id = pg_temp.pid('anna') and video_id = 'd0000000-0000-4000-8000-000000000014'),
  '(17000,2,t)',
  'Verweildauer und Anzahl werden summiert');
select ok(
  (select score from public.get_feed(pg_temp.pid('anna'), 'for_you', 30)
   where video_id = 'd0000000-0000-4000-8000-000000000014') < (select score from before_view),
  'Gesehene Videos rutschen nach hinten');

-- ---------------------------------------------------------------------------
-- Kinderprofil: nur passende Altersgruppe, keine Werbung
-- ---------------------------------------------------------------------------
select set_eq(
  $$ select video_id from public.get_feed('b0000000-0000-4000-8000-0000000000b1', 'for_you', 30) $$,
  $$ values ('d0000000-0000-4000-8000-000000000004'::uuid), ('d0000000-0000-4000-8000-000000000012'::uuid) $$,
  'Bens Feed zeigt nur Videos für 6–9 Jahre');
select throws_ok(
  $$ insert into public.reactions (profile_id, product_id, type, video_id)
     values ('b0000000-0000-4000-8000-0000000000b1', 'c0000000-0000-4000-8000-000000000006', 'like',
             'd0000000-0000-4000-8000-000000000006') $$,
  'WL404', null, 'Für Ben kann kein Video einer anderen Altersgruppe geliked werden');
select throws_ok(
  $$ insert into public.reactions (profile_id, product_id, type)
     values ('b0000000-0000-4000-8000-0000000000b1', 'c0000000-0000-4000-8000-000000000011', 'like') $$,
  'WL404', null, 'Auch ohne Video: kein Produkt einer anderen Altersgruppe');
select lives_ok(
  $$ insert into public.reactions (profile_id, product_id, type, video_id)
     values ('b0000000-0000-4000-8000-0000000000b1', 'c0000000-0000-4000-8000-000000000012', 'like',
             'd0000000-0000-4000-8000-000000000012') $$,
  'Passendes Video kann für Ben geliked werden');
select throws_ok(
  $$ select public.record_view('b0000000-0000-4000-8000-0000000000b1', 'd0000000-0000-4000-8000-000000000006', 1000) $$,
  'WL404', null, 'Kein Aufruf für unpassende Videos im Kinderprofil');
select throws_ok(
  $$ insert into public.reactions (profile_id, product_id, type, video_id)
     values (pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000002', 'like',
             'd0000000-0000-4000-8000-000000000001') $$,
  'WL404', null, 'Produkt und Video müssen zusammenpassen');

-- Fremdes Profil
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select throws_ok(
  $$ select * from public.get_feed('b0000000-0000-4000-8000-0000000000b1') $$,
  '42501', null, 'Carla kann Bens Feed nicht abrufen');
select throws_ok(
  $$ select public.record_view(pg_temp.pid('anna'), 'd0000000-0000-4000-8000-000000000001', 1000) $$,
  '42501', null, 'Carla kann keine Aufrufe für Anna speichern');
select is_empty(
  $$ select 1 from public.video_views where profile_id = pg_temp.pid('anna') $$,
  'Aufrufe anderer sind unsichtbar');

select pg_temp.as_anon();
select throws_ok(
  $$ select * from public.get_feed(pg_temp.pid('anna')) $$,
  '42501', null, 'Ohne Anmeldung kein Feed');

-- ---------------------------------------------------------------------------
-- Tab "Freunde"
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is(
  (select friend_name || ':' || friend_activity from public.get_feed(pg_temp.pid('anna'), 'friends', 30)
   where video_id = 'd0000000-0000-4000-8000-000000000006'),
  'David:wished',
  'Freunde-Tab zeigt Videos zu Wünschen der Freunde (Wunsch vor Like)');
select ok(
  exists (select 1 from public.get_feed(pg_temp.pid('anna'), 'friends', 30)
          where video_id = 'd0000000-0000-4000-8000-000000000008' and friend_activity = 'created'),
  'Freunde-Tab zeigt Videos von Freunden');
select ok(
  not exists (select 1 from public.get_feed(pg_temp.pid('anna'), 'friends', 30)
              where video_id = 'd0000000-0000-4000-8000-000000000001'),
  'Videos ohne Freundesbezug fehlen im Freunde-Tab');

-- Blockieren entfernt Videos der Person
select pg_temp.logout();
insert into public.blocks (blocker_id, blocked_id) values (pg_temp.pid('anna'), pg_temp.pid('eva'));
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select ok(
  not exists (select 1 from public.get_feed(pg_temp.pid('anna'), 'for_you', 30) f
              where f.creator_handle = 'eva'),
  'Blockierte Creator erscheinen nicht im Feed');
select pg_temp.logout();
delete from public.blocks where blocker_id = pg_temp.pid('anna');

-- ---------------------------------------------------------------------------
-- Reaktionen schließen sich aus
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
insert into public.reactions (profile_id, product_id, type, video_id)
values (pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000001', 'owned', 'd0000000-0000-4000-8000-000000000001');
select set_eq(
  $$ select type::text from public.reactions
     where profile_id = pg_temp.pid('anna') and product_id = 'c0000000-0000-4000-8000-000000000001' $$,
  array['owned', 'like'],
  '"Hab ich schon" ersetzt den Wunsch, das Like bleibt');
select is_empty(
  $$ select 1 from public.wishlist_items wi join public.wishlists w on w.id = wi.wishlist_id
     where w.profile_id = pg_temp.pid('anna') and w.kind = 'default'
       and wi.product_id = 'c0000000-0000-4000-8000-000000000001' $$,
  'und entfernt den Eintrag aus der Wunschliste');

-- ---------------------------------------------------------------------------
-- Kommentare: Ratenbegrenzung
-- ---------------------------------------------------------------------------
select pg_temp.logout();
update public.app_settings set value = '1' where key = 'comments_per_hour';
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select lives_ok(
  $$ insert into public.comments (video_id, profile_id, body)
     values ('d0000000-0000-4000-8000-000000000007', pg_temp.pid('carla'), '  Schön!  ') $$,
  'Kommentar schreiben');
select is(
  (select body from public.comments where profile_id = pg_temp.pid('carla')
   and video_id = 'd0000000-0000-4000-8000-000000000007'),
  'Schön!', 'Leerzeichen werden entfernt');
select throws_ok(
  $$ insert into public.comments (video_id, profile_id, body)
     values ('d0000000-0000-4000-8000-000000000007', pg_temp.pid('carla'), 'Noch einer') $$,
  'WL429', null, 'Zu viele Kommentare pro Stunde');

-- ---------------------------------------------------------------------------
-- Melden: doppelt nicht möglich, ab 3 Meldungen ausgeblendet, für mich sofort weg
-- ---------------------------------------------------------------------------
select pg_temp.logout();
insert into public.comments (id, video_id, profile_id, body)
values ('f1000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000001', pg_temp.pid('eva'), 'Spam');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');
insert into public.reports (reporter_profile_id, target_type, target_id, reason)
values (pg_temp.pid('anna'), 'comment', 'f1000000-0000-4000-8000-000000000001', 'Spam');
select ok(
  not exists (select 1 from public.get_comments('d0000000-0000-4000-8000-000000000001')
              where id = 'f1000000-0000-4000-8000-000000000001'),
  'Gemeldeter Kommentar ist für die meldende Person ausgeblendet');
select throws_ok(
  $$ insert into public.reports (reporter_profile_id, target_type, target_id, reason)
     values (pg_temp.pid('anna'), 'comment', 'f1000000-0000-4000-8000-000000000001', 'Nochmal') $$,
  '23505', null, 'Doppelt melden geht nicht');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');
insert into public.reports (reporter_profile_id, target_type, target_id, reason)
values (pg_temp.pid('carla'), 'comment', 'f1000000-0000-4000-8000-000000000001', 'Spam');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select ok(
  exists (select 1 from public.get_comments('d0000000-0000-4000-8000-000000000001')
          where id = 'f1000000-0000-4000-8000-000000000001'),
  'Andere sehen den Kommentar noch');
insert into public.reports (reporter_profile_id, target_type, target_id, reason)
values (pg_temp.pid('david'), 'comment', 'f1000000-0000-4000-8000-000000000001', 'Spam');
select pg_temp.logout();
select is(
  (select status::text from public.comments where id = 'f1000000-0000-4000-8000-000000000001'),
  'hidden', 'Nach drei Meldungen ist der Kommentar ausgeblendet');

-- Video: drei Meldungen -> zurück in die Prüfung
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
insert into public.reports (reporter_profile_id, target_type, target_id, reason)
values (pg_temp.pid('anna'), 'video', 'd0000000-0000-4000-8000-000000000008', 'Unpassend');
select ok(
  not exists (select 1 from public.get_feed(pg_temp.pid('anna'), 'for_you', 30)
              where video_id = 'd0000000-0000-4000-8000-000000000008'),
  'Gemeldetes Video verschwindet aus dem eigenen Feed');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
insert into public.reports (reporter_profile_id, target_type, target_id, reason)
values (pg_temp.pid('carla'), 'video', 'd0000000-0000-4000-8000-000000000008', 'Unpassend');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');
insert into public.reports (reporter_profile_id, target_type, target_id, reason)
values (pg_temp.pid('eva'), 'video', 'd0000000-0000-4000-8000-000000000008', 'Unpassend');
select pg_temp.logout();
select is(
  (select status::text from public.videos where id = 'd0000000-0000-4000-8000-000000000008'),
  'review', 'Nach drei Meldungen geht das Video zurück in die Prüfung');

select * from finish();
rollback;
