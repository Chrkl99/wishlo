-- Qualitätskontrolle (Creator-Programm Schritt 7): Melden mit Grund und Freitext,
-- ab 3 Meldungen offline mit Prüfgrund und Protokoll, Verhaltensdaten je Video
-- (mit/ohne Einwilligung), Qualitätswert im Ranking, Vertrauensstufen-Kennzahlen
begin;
create extension if not exists pgtap with schema extensions;
select plan(33);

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
create function pg_temp.stats(p_video uuid) returns public.video_stats language sql security definer as $$
  select * from public.video_stats where video_id = p_video
$$;
create function pg_temp.personal_views(p_profile uuid, p_video uuid) returns int language sql security definer as $$
  select count(*)::int from public.video_views where profile_id = p_profile and video_id = p_video
$$;

-- ---------------------------------------------------------------------------
-- Melden: Grund + Freitext, ab 3 Meldungen offline mit Prüfgrund
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select throws_ok(
  $$ insert into public.reports (reporter_profile_id, target_type, target_id, reason, details)
     values (pg_temp.pid('anna'), 'video', 'd0000000-0000-4000-8000-000000000013', 'other', repeat('x', 501)) $$,
  '23514', null, 'Freitext höchstens 500 Zeichen');
select lives_ok(
  $$ insert into public.reports (reporter_profile_id, target_type, target_id, reason, details)
     values (pg_temp.pid('anna'), 'video', 'd0000000-0000-4000-8000-000000000013', 'misleading',
             'Preis stimmt nicht') $$,
  'Meldung mit Grund und Freitext');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
insert into public.reports (reporter_profile_id, target_type, target_id, reason)
values (pg_temp.pid('carla'), 'video', 'd0000000-0000-4000-8000-000000000013', 'undisclosed_ad');
select pg_temp.logout();
select is((select status::text from public.videos where id = 'd0000000-0000-4000-8000-000000000013'),
  'live', 'Zwei Meldungen: Video bleibt online');

select pg_temp.login('a0000000-0000-4000-8000-000000000003');
insert into public.reports (reporter_profile_id, target_type, target_id, reason)
values (pg_temp.pid('david'), 'video', 'd0000000-0000-4000-8000-000000000013', 'misleading');
select pg_temp.logout();
select is(
  (select row(status, review_reason)::text from public.videos where id = 'd0000000-0000-4000-8000-000000000013'),
  '(review,reported)', 'Dritte Meldung: offline, zurück in die Prüfung mit Grund "reported"');
select is(
  (select array_agg(distinct status::text) from public.reports where target_id = 'd0000000-0000-4000-8000-000000000013'),
  array['in_review'], 'Meldungen stehen auf "in Prüfung"');
select is(
  (select row(provider, verdict, reasons)::text from public.moderation_events
   where video_id = 'd0000000-0000-4000-8000-000000000013'),
  '(reports,review,"{misleading,undisclosed_ad}")', 'Protokolleintrag mit den Meldegründen');

-- Eva (Creatorin) sieht ihr Video nicht mehr im Feed anderer
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select ok(
  not exists (select 1 from public.get_feed(pg_temp.pid('carla'), 'for_you', 50)
              where video_id = 'd0000000-0000-4000-8000-000000000013'),
  'Offline-Video ist aus dem Feed verschwunden');

-- Admin-Warteschlange: Freitext, Prüfgrund, Vertrauens-Kennzahlen
select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');
create temp table q as
  select e as item from jsonb_array_elements(public.admin_get_review_queue()) e
  where e ->> 'id' = 'd0000000-0000-4000-8000-000000000013';
select is((select item ->> 'review_reason' from q), 'reported', 'Warteschlange zeigt den Prüfgrund');
select is((select jsonb_array_length(item -> 'reports') from q), 3, 'Alle drei Meldungen werden mitgeliefert');
select ok(
  (select item -> 'reports' from q) @> '[{"reason": "misleading", "details": "Preis stimmt nicht"}]',
  'Freitext der Meldung wird mitgeliefert');
select is((select (item -> 'creator_trust' ->> 'problem_videos')::int from q), 1,
  'Vertrauens-Kennzahl: ein Problemvideo');
select is((select item -> 'creator_trust' ->> 'eligible' from q), 'false', 'Mit Problemvideo nicht vertrauenswürdig');

-- Freigabe: Meldungen abgewiesen, Video wieder live, Prüfgrund weg
select lives_ok(
  $$ select public.admin_review_video('d0000000-0000-4000-8000-000000000013', true) $$,
  'Admin gibt nach Prüfung wieder frei');
select pg_temp.logout();
select is(
  (select row(status, review_reason)::text from public.videos where id = 'd0000000-0000-4000-8000-000000000013'),
  '(live,)', 'Wieder live, Prüfgrund gelöscht');
select is(
  (select array_agg(distinct status::text) from public.reports where target_id = 'd0000000-0000-4000-8000-000000000013'),
  array['rejected'], 'Meldungen abgewiesen');

-- ---------------------------------------------------------------------------
-- Vertrauensstufen (vorbereitet, nicht aktiv)
-- ---------------------------------------------------------------------------
update public.creators set approved_videos = 10 where profile_id = pg_temp.pid('eva');
select is((app.creator_trust(pg_temp.pid('eva')) ->> 'eligible'), 'false',
  '10 Freigaben, aber ein Problemvideo: nicht geeignet');
delete from public.moderation_events where video_id = 'd0000000-0000-4000-8000-000000000013';
select is((app.creator_trust(pg_temp.pid('eva')) ->> 'eligible'), 'true',
  '10 Freigaben ohne Probleme: geeignet');
select is((app.creator_trust(pg_temp.pid('eva')) ->> 'enabled'), 'false',
  'Automatisches Live-Schalten ist noch ausgeschaltet');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select throws_ok($$ select app.creator_trust(pg_temp.pid('eva')) $$, '42501', null,
  'Vertrauens-Kennzahlen nicht über die App abrufbar');

-- ---------------------------------------------------------------------------
-- Verhaltensdaten: Zähler je Video immer, persönliche Historie nur mit Einwilligung
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select lives_ok(
  $$ select public.record_view(pg_temp.pid('anna'), 'd0000000-0000-4000-8000-000000000007', 800) $$,
  'Aufruf ohne Einwilligung');
select is(pg_temp.personal_views(pg_temp.pid('anna'), 'd0000000-0000-4000-8000-000000000007'), 0,
  'Ohne Einwilligung keine persönliche Sehhistorie');
select is(
  (select row(s.views, s.watch_ms, s.completions, s.quick_skips)::text
   from pg_temp.stats('d0000000-0000-4000-8000-000000000007') s),
  '(1,800,0,1)', 'Anonymer Zähler: Aufruf, Sehdauer, schnell weggewischt');
select public.set_analytics_consent(true);
select lives_ok(
  $$ select public.record_view(pg_temp.pid('anna'), 'd0000000-0000-4000-8000-000000000007', 28000, true, true) $$,
  'Aufruf mit Einwilligung');
select is(pg_temp.personal_views(pg_temp.pid('anna'), 'd0000000-0000-4000-8000-000000000007'), 1,
  'Mit Einwilligung persönliche Sehhistorie');
select is(
  (select row(s.views, s.watch_ms, s.completions, s.quick_skips)::text
   from pg_temp.stats('d0000000-0000-4000-8000-000000000007') s),
  '(2,28800,1,1)', 'Zu Ende gesehen zählt als Abschluss, nicht als Wegwischen');
select throws_ok($$ select * from public.video_stats $$, '42501', null, 'Verhaltensdaten nicht für die App lesbar');
select throws_ok(
  $$ update public.video_stats set views = 0 $$, '42501', null, 'Verhaltensdaten nicht von der App änderbar');

-- ---------------------------------------------------------------------------
-- Qualitätswert: gute Signale vorn, Wegwischen und Meldungen hinten
-- ---------------------------------------------------------------------------
select pg_temp.logout();
insert into public.video_stats (video_id, views, completions, quick_skips) values
  ('d0000000-0000-4000-8000-000000000010', 200, 150, 5),
  ('d0000000-0000-4000-8000-000000000011', 200, 5, 150)
on conflict (video_id) do update set views = excluded.views, completions = excluded.completions,
  quick_skips = excluded.quick_skips;
insert into public.clicks (id, video_id, kind, network, host, target_url)
select gen_random_uuid(), 'd0000000-0000-4000-8000-000000000010', 'wishlo', 'none', 'shop.example', 'https://shop.example'
from generate_series(1, 20);
select ok(app.refresh_video_stats() >= 12, 'Stündliche Neuberechnung läuft für alle Live-Videos');
select is((pg_temp.stats('d0000000-0000-4000-8000-000000000010')).clicks, 20, 'Klicks werden gezählt');
select is((pg_temp.stats('d0000000-0000-4000-8000-000000000001')).likes, 1, 'Likes werden gezählt');
select ok(
  (pg_temp.stats('d0000000-0000-4000-8000-000000000010')).quality_score > 0
  and (pg_temp.stats('d0000000-0000-4000-8000-000000000011')).quality_score < 0,
  'Oft zu Ende gesehen und geklickt: positiv; oft weggewischt: negativ');
select ok(
  (select quality_score from public.video_stats where video_id = 'd0000000-0000-4000-8000-000000000014') = 0,
  'Ohne Daten: neutral (0)');

-- Ranking: Qualitätswert fließt mit Gewicht feed_weights.quality ein
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
create temp table before_q as
  select score from public.get_feed(pg_temp.pid('anna'), 'for_you', 50)
  where video_id = 'd0000000-0000-4000-8000-000000000014';
select pg_temp.logout();
update public.video_stats set quality_score = 2 where video_id = 'd0000000-0000-4000-8000-000000000014';
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select ok(
  abs((select score from public.get_feed(pg_temp.pid('anna'), 'for_you', 50)
       where video_id = 'd0000000-0000-4000-8000-000000000014') - (select score from before_q) - 2.0) < 0.001,
  'Qualitätswert 2 hebt den Score um 2 (Gewicht 1,0)');

select * from finish();
rollback;
