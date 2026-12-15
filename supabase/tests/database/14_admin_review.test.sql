-- Creator-Programm Schritt 2: Prüf-Warteschlange, Creator-Liste, Einnahmen, Kennzahlen
begin;
create extension if not exists pgtap with schema extensions;
select plan(28);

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
create function pg_temp.resolved_reports(p_id uuid) returns int language sql security definer as $$
  select count(*)::int from public.reports where target_id = p_id and status = 'resolved'
$$;
create function pg_temp.live_count(p_handle text) returns text language sql security definer as $$
  select count(*)::text from public.videos v join public.profiles p on p.id = v.creator_profile_id
  where p.handle = p_handle and v.status = 'live'
$$;
create function pg_temp.video(p_id uuid) returns public.videos language sql security definer as $$
  select * from public.videos where id = p_id
$$;

-- Zweites Video in Prüfung, nach drei Meldungen offline (vorher live)
update public.videos set status = 'live', published_at = now() - interval '2 days'
 where id = 'd0000000-0000-4000-8000-000000000004';
insert into public.reports (reporter_profile_id, target_type, target_id, reason)
select p.id, 'video', 'd0000000-0000-4000-8000-000000000004', 'Link passt nicht'
from public.profiles p where p.handle in ('anna', 'carla', 'david');

select is((pg_temp.video('d0000000-0000-4000-8000-000000000004')).status, 'review'::public.video_status,
  'Drei Meldungen nehmen das Video offline (zurück in die Prüfung)');

-- ---------------------------------------------------------------------------
-- Nur für Admins
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000004');  -- Eva (Creatorin)
select throws_ok($$ select public.admin_get_review_queue() $$, '42501', 'admins only', 'Warteschlange nur für Admins');
select throws_ok(
  $$ select public.admin_review_video('d0000000-0000-4000-8000-000000000005', true) $$,
  '42501', 'admins only', 'Freigeben nur für Admins');
select throws_ok($$ select public.admin_list_creators() $$, '42501', 'admins only', 'Creator-Liste nur für Admins');
select throws_ok($$ select public.admin_get_revenue() $$, '42501', 'admins only', 'Einnahmen nur für Admins');
select throws_ok(
  $$ update public.videos set review_reason = 'other' where id = 'd0000000-0000-4000-8000-000000000005' $$,
  '42501', null, 'Creator kann Prüffelder nicht selbst setzen');

-- ---------------------------------------------------------------------------
-- Warteschlange
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');  -- Admin
create temp table q as select public.admin_get_review_queue() as j;
grant select on q to authenticated;
select is(jsonb_array_length((select j from q)), 2, 'zwei Videos warten auf Prüfung');
select is((select j -> 0 ->> 'id' from q), 'd0000000-0000-4000-8000-000000000004',
  'gemeldete Videos stehen oben');
select is(jsonb_array_length((select j -> 0 -> 'reports' from q)), 3, 'Meldungen werden mitgeliefert');
select is((select j -> 1 -> 'creator' ->> 'display_name' from q), 'Eva schenkt', 'Creator-Name aus der Bewerbung');
select ok((select jsonb_array_length(j -> 1 -> 'links') >= 1 from q), 'Shop-Links mit Preisen werden mitgeliefert');
select is((select j -> 1 -> 'links' -> 0 ->> 'price_cents' from q), '1999', 'Preis aus dem Shop-Link in Cent');

-- ---------------------------------------------------------------------------
-- Ablehnen
-- ---------------------------------------------------------------------------
select throws_ok(
  $$ select public.admin_review_video('d0000000-0000-4000-8000-000000000005', false) $$,
  '22023', 'reason required', 'Ablehnen nur mit Grund');
select throws_ok(
  $$ select public.admin_review_video('d0000000-0000-4000-8000-000000000005', false, 'other', ' ') $$,
  '22023', 'note required', '„Sonstiges“ braucht Freitext');
select lives_ok(
  $$ select public.admin_review_video('d0000000-0000-4000-8000-000000000004', false, 'link_mismatch',
                                      'Der Link führt zu einem anderen Modell.') $$,
  'Admin lehnt ab: Link passt nicht');
select is(
  (select row(v.status, v.review_reason, v.moderation_reason)::text
   from pg_temp.video('d0000000-0000-4000-8000-000000000004') v),
  '(removed,link_mismatch,"Der Link führt zu einem anderen Modell.")', 'Status, Grund und Text am Video');
select is(
  pg_temp.resolved_reports('d0000000-0000-4000-8000-000000000004'),
  3, 'Meldungen sind erledigt');
select throws_ok(
  $$ select public.admin_review_video('d0000000-0000-4000-8000-000000000004', true) $$,
  'WL409', 'not in review', 'nur Videos in Prüfung');

-- ---------------------------------------------------------------------------
-- Freigeben
-- ---------------------------------------------------------------------------
select lives_ok(
  $$ select public.admin_review_video('d0000000-0000-4000-8000-000000000005', true) $$, 'Admin gibt frei');
select is((pg_temp.video('d0000000-0000-4000-8000-000000000005')).status, 'live'::public.video_status, 'Video ist live');
select isnt((pg_temp.video('d0000000-0000-4000-8000-000000000005')).published_at, null, 'Veröffentlichungszeit gesetzt');
select is(
  (select approved_videos from public.creators c join public.profiles p on p.id = c.profile_id where p.handle = 'eva'),
  1, 'Zähler freigegebener Videos (für Vertrauensstufen)');
select is(jsonb_array_length(public.admin_get_review_queue()), 0, 'Warteschlange ist leer');

-- ---------------------------------------------------------------------------
-- Creator-Liste, Einnahmen, Kennzahlen
-- ---------------------------------------------------------------------------
select is(jsonb_array_length(public.admin_list_creators()), 1, 'ein Creator (Eva)');
select is(public.admin_list_creators() -> 0 ->> 'live_videos', pg_temp.live_count('eva'), 'Evas Live-Videos');
select is(public.admin_get_revenue() ->> 'tracking_ready', 'false', 'Einnahmen: Zahlen kommen mit Schritt 6');
select is(public.admin_get_kpis() ->> 'creator_applications_open', '1', 'Kennzahl offene Bewerbungen');

-- Der Creator sieht den Ablehnungsgrund an seinem Video
select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select is(
  (select review_reason::text from public.videos where id = 'd0000000-0000-4000-8000-000000000004'),
  'link_mismatch', 'Eva sieht den Ablehnungsgrund');

select pg_temp.logout();
select * from finish();
rollback;
