-- Meilenstein 4: Upload, Moderation, Produktsuche
begin;
create extension if not exists pgtap with schema extensions;
-- Seit Schritt 3 ist begin_video_upload intern (App nutzt begin_creator_upload).
-- Die allgemeinen Upload-Regeln werden hier weiter direkt getestet.
grant execute on function public.begin_video_upload(uuid, integer, integer, integer, integer, text, text, text,
  public.occasion[], public.age_group[], public.price_range, text[], boolean) to authenticated;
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

-- ---------------------------------------------------------------------------
-- Upload beginnen (Anna ist für diese Tests angenommene Creatorin)
-- ---------------------------------------------------------------------------
insert into public.creators (profile_id, display_name, commission_bp)
values (pg_temp.pid('anna'), 'Anna', 7000);
select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna

create temp table up1 as
  select public.begin_video_upload(
    p_product_id    => 'c0000000-0000-4000-8000-000000000002',
    p_source_ms     => 95000,
    p_trim_start_ms => 10000,
    p_trim_end_ms   => 55000,
    p_cover_time_ms => 12000,
    p_caption       => '  Mein Lieblings-Reader  ',
    p_overlay_text  => 'Leicht & hell',
    p_tags          => array['#Lesen', 'lesen', ' E Book ', ''],
    p_is_ad         => true
  ) as id;

select is(
  (select row(status, creator_profile_id = pg_temp.pid('anna'), trim_start_ms, trim_end_ms, cover_time_ms)::text
   from public.videos where id = (select id from up1)),
  '(processing,t,10000,55000,12000)',
  'Upload legt ein Video in "processing" an, mit Kürzung und Cover');
select is(
  (select row(caption, overlay_text, tags::text, category_slug, is_ad)::text
   from public.videos where id = (select id from up1)),
  '("Mein Lieblings-Reader","Leicht & hell","{lesen,ebook}",books,t)',
  'Text gesäubert, Tags vereinheitlicht, Kategorie vom Produkt übernommen');

create temp table up2 as
  select public.begin_video_upload('c0000000-0000-4000-8000-000000000003', 30000) as id;
select is(
  (select row(trim_start_ms, trim_end_ms)::text from public.videos where id = (select id from up2)),
  '(,)',
  'Ungekürzt: keine Schnittmarken');

select throws_ok(
  $$ select public.begin_video_upload('c0000000-0000-4000-8000-000000000001', 90000) $$,
  '22023', null, 'Ohne Kürzung über 60 s wird abgelehnt');
select throws_ok(
  $$ select public.begin_video_upload('c0000000-0000-4000-8000-000000000001', 90000, 0, 61000) $$,
  '22023', null, 'Ausschnitt länger als 60 s wird abgelehnt');
select throws_ok(
  $$ select public.begin_video_upload('c0000000-0000-4000-8000-000000000001', 20000, 0, 500) $$,
  '22023', null, 'Ausschnitt kürzer als 1 s wird abgelehnt');
select throws_ok(
  $$ select public.begin_video_upload('c0000000-0000-4000-8000-000000000001', 700000, 0, 30000) $$,
  '22023', null, 'Quelle über 10 min wird abgelehnt');
select throws_ok(
  $$ select public.begin_video_upload('c0000000-0000-4000-8000-000000000001', 30000, 5000, 20000, 25000) $$,
  '22023', null, 'Cover muss im Ausschnitt liegen');
select throws_ok(
  $$ select public.begin_video_upload('c0000000-0000-4000-8000-0000000000ee', 20000) $$,
  'WL404', null, 'Unbekanntes Produkt');
select throws_ok(
  $$ select public.begin_video_upload('c0000000-0000-4000-8000-000000000001', 20000,
       p_tags => array['a','b','c','d','e','f','g','h','i','j','k']) $$,
  '22023', null, 'Höchstens 10 Tags');
select throws_ok(
  $$ select public.begin_video_upload('c0000000-0000-4000-8000-000000000001', 20000,
       p_category_slug => 'gibtsnicht') $$,
  '22023', null, 'Unbekannte Kategorie');
select throws_ok(
  $$ select public.begin_video_upload('c0000000-0000-4000-8000-000000000001', 20000,
       p_overlay_text => repeat('x', 81)) $$,
  '22023', null, 'Text-Overlay höchstens 80 Zeichen');

-- Tageslimit
select pg_temp.logout();
update public.app_settings set value = '3' where key = 'uploads_per_day';
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select lives_ok(
  $$ select public.begin_video_upload('c0000000-0000-4000-8000-000000000001', 20000) $$,
  'Drittes Video des Tages geht');
select throws_ok(
  $$ select public.begin_video_upload('c0000000-0000-4000-8000-000000000001', 20000) $$,
  'WL429', null, 'Viertes Video des Tages überschreitet das Limit');

-- Nicht angemeldet / nicht fertig eingerichtet
select pg_temp.as_anon();
select throws_ok(
  $$ select public.begin_video_upload('c0000000-0000-4000-8000-000000000001', 20000) $$,
  '42501', null, 'Ohne Anmeldung kein Upload');

select pg_temp.logout();
insert into auth.users (instance_id, id, aud, role, email, raw_user_meta_data, created_at, updated_at)
values ('00000000-0000-0000-0000-000000000000', 'a0000000-0000-4000-8000-000000000009', 'authenticated',
        'authenticated', 'neu@example.com', '{}'::jsonb, now(), now());
select pg_temp.login('a0000000-0000-4000-8000-000000000009');
select throws_ok(
  $$ select public.begin_video_upload('c0000000-0000-4000-8000-000000000001', 20000) $$,
  '42501', null, 'Erst nach dem Onboarding hochladen');

-- ---------------------------------------------------------------------------
-- Was die App am Video ändern darf
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select throws_ok(
  $$ update public.videos set moderation_reason = 'ok' where id = (select id from up1) $$,
  '42501', null, 'Moderationsbegründung setzt nur das Backend');
select throws_ok(
  $$ update public.videos set trim_end_ms = 60000 where id = (select id from up1) $$,
  '42501', null, 'Schnittmarken sind nach dem Upload fest');
select throws_ok(
  $$ update public.videos set is_ad = false where id = (select id from up1) $$,
  '42501', null, 'Das Werbe-Label lässt sich nicht nachträglich entfernen');
select lives_ok(
  $$ update public.videos set caption = 'Neuer Text' where id = (select id from up1) $$,
  'Text eines Videos in Bearbeitung darf geändert werden');

select pg_temp.login('a0000000-0000-4000-8000-000000000004');  -- Eva
update public.videos set caption = 'Neu: noch besserer Espresso' where id = 'd0000000-0000-4000-8000-000000000001';
select pg_temp.logout();
select is(
  (select row(status, moderation_reason)::text from public.videos where id = 'd0000000-0000-4000-8000-000000000001'),
  '(review,edited)',
  'Geänderter Text eines sichtbaren Videos wird neu geprüft');

-- ---------------------------------------------------------------------------
-- Moderation (nur Backend)
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select throws_ok(
  $$ select public.apply_moderation((select id from up1), 'test', 'ok') $$,
  '42501', null, 'Die App kann Videos nicht selbst freigeben');

select pg_temp.logout();
select is(
  public.apply_moderation((select id from up1), 'rules', 'ok')::text,
  'review', 'Unauffällig -> wartet trotzdem auf Prüfung (Creator-Video)');
select ok(
  (select published_at is null and moderation_reason is null from public.videos where id = (select id from up1)),
  'Wartendes Video hat noch kein Veröffentlichungsdatum');
select is(
  public.apply_moderation((select id from up2), 'rules', 'review', array['blocked_term'])::text,
  'review', 'Auffällig -> Prüfung');
select is(
  public.apply_moderation((select id from up2), 'manual', 'reject', array['violence'])::text,
  'removed', 'Abgelehnt -> entfernt');
select is(
  (select moderation_reason from public.videos where id = (select id from up2)),
  'violence', 'Begründung steht am Video');
select throws_ok(
  $$ select public.apply_moderation((select id from up2), 'manual', 'ok') $$,
  'WL404', null, 'Entfernte Videos kommen nicht automatisch zurück');
select is(
  (select array_agg(verdict order by created_at)::text from public.moderation_events where video_id = (select id from up2)),
  '{review,reject}', 'Jede Entscheidung wird protokolliert');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is(
  (select moderation_reason from public.videos where id = (select id from up2)),
  'violence', 'Die Creatorin sieht ihr abgelehntes Video samt Grund');
select is_empty(
  $$ select 1 from public.moderation_events $$,
  'Moderationsverlauf ist für die App unsichtbar');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
select is_empty(
  $$ select 1 from public.videos where id = (select id from up2) $$,
  'Andere sehen entfernte Videos nicht');

-- ---------------------------------------------------------------------------
-- Produktsuche und Produkt-Links
-- ---------------------------------------------------------------------------
select is(
  (select title from public.search_products('KOPF')),
  'Kabellose Kopfhörer', 'Suche ohne Groß-/Kleinschreibung');
select is(
  (select title from public.search_products('4000000000013')),
  'Siebträger-Espressomaschine', 'Suche per EAN');
select is_empty(
  $$ select * from public.search_products('k') $$,
  'Mindestens zwei Zeichen');
select throws_ok(
  $$ select public.register_product_link_request('ftp://example.com/x') $$,
  '22023', null, 'Nur http(s)-Links');

select pg_temp.as_anon();
select throws_ok(
  $$ select * from public.search_products('kopf') $$,
  '42501', null, 'Ohne Anmeldung keine Produktsuche');

select ok(
  exists (select 1 from pg_proc
          where proname = 'get_feed' and pronamespace = 'public'::regnamespace
            and 'overlay_text' = any (proargnames)),
  'Feed liefert den Text-Overlay mit'
);

select * from finish();
rollback;
