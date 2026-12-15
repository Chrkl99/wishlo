-- Sicherheit & Recht (Creator-Programm Schritt 8): Einwilligung serverseitig,
-- DSA-Meldewege mit Zeitstempel und Status, Creator sehen nur eigene Daten,
-- Klicks/Umsätze/Preise nur über die Service-Rolle
begin;
create extension if not exists pgtap with schema extensions;
select plan(39);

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
create function pg_temp.views_of(p_profile uuid) returns int language sql security definer as $$
  select count(*)::int from public.video_views where profile_id = p_profile
$$;

-- ---------------------------------------------------------------------------
-- Einwilligung
-- ---------------------------------------------------------------------------
select pg_temp.as_anon();
select throws_ok($$ select public.set_analytics_consent(true) $$, '42501', null, 'Ohne Anmeldung keine Einwilligung');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((select analytics_consent from public.accounts), false, 'Standard: keine Einwilligung');
select throws_ok($$ update public.accounts set analytics_consent = true $$, '42501', null,
  'Einwilligung nicht per direktem Kontoupdate');
select is((public.set_analytics_consent(true) ->> 'granted'), 'true', 'Einwilligung erteilen');
select ok((select analytics_consent_at from public.accounts) is not null, 'mit Zeitpunkt');
select lives_ok($$ select public.set_analytics_consent(true) $$, 'Erneut erteilen ändert nichts');
select is((select count(*)::int from public.consent_events), 1, 'Protokoll: ein Eintrag (nur Änderungen)');

select public.record_view(pg_temp.pid('anna'), 'd0000000-0000-4000-8000-000000000007', 5000, false, true);
select is(pg_temp.views_of(pg_temp.pid('anna')), 1, 'Mit Einwilligung: persönliche Sehhistorie');
select lives_ok($$ select public.set_analytics_consent(false) $$, 'Widerruf');
select is(pg_temp.views_of(pg_temp.pid('anna')), 0, 'Widerruf löscht die persönliche Sehhistorie');
select public.record_view(pg_temp.pid('anna'), 'd0000000-0000-4000-8000-000000000007', 5000, false, true);
select is(pg_temp.views_of(pg_temp.pid('anna')), 0, 'App-Flag allein reicht nicht: Server prüft die Einwilligung');
select is((public.click_resolve('d0000000-0000-4000-8000-000000000001', null, pg_temp.pid('anna')) ->> 'profile_id'),
  null, 'Klick ohne Einwilligung: kein Profilbezug');
select is((select array_agg(granted order by created_at) from public.consent_events), array[true, false],
  'Protokoll: Erteilung und Widerruf');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select is((select count(*)::int from public.consent_events), 0, 'Fremde Einwilligungen unsichtbar');

-- ---------------------------------------------------------------------------
-- DSA: Meldungen mit Zeitstempel, Status, Verlauf, Rückmeldung
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
insert into public.reports (reporter_profile_id, target_type, target_id, reason, details)
values (pg_temp.pid('anna'), 'video', 'd0000000-0000-4000-8000-000000000013', 'misleading', 'Preis falsch');
select is((select r ->> 'status' from jsonb_array_elements(public.get_my_reports()) r), 'open',
  'Eingangsbestätigung: Meldung sichtbar mit Status "offen"');
select ok((select (r ->> 'created_at') is not null and (r ->> 'handled_at') is null
           from jsonb_array_elements(public.get_my_reports()) r), 'mit Eingangszeit, noch nicht bearbeitet');
select throws_ok($$ update public.reports set status = 'resolved' $$, '42501', null,
  'Status nicht von der meldenden Person änderbar');
select throws_ok($$ select * from public.report_events $$, '42501', null, 'Verlauf nur fürs Backend');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');
insert into public.reports (reporter_profile_id, target_type, target_id, reason)
values (pg_temp.pid('carla'), 'video', 'd0000000-0000-4000-8000-000000000013', 'misleading');
select ok(not exists (select 1 from jsonb_array_elements(public.get_my_reports()) r
                      where r ->> 'details' = 'Preis falsch'),
  'Jede Person sieht nur die eigenen Meldungen');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
insert into public.reports (reporter_profile_id, target_type, target_id, reason)
values (pg_temp.pid('david'), 'video', 'd0000000-0000-4000-8000-000000000013', 'spam');
select pg_temp.logout();
select is((select array_agg(distinct automated) from public.reports
           where target_id = 'd0000000-0000-4000-8000-000000000013'), array[true],
  'Automatisch "in Prüfung" (Schwellwert) ist als automatisiert markiert');

select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');
select public.admin_review_video('d0000000-0000-4000-8000-000000000013', true);
select pg_temp.logout();
select ok((select bool_and(status = 'rejected' and handled_at is not null
                           and handled_by = 'a0000000-0000-4000-8000-0000000000ad' and not automated)
           from public.reports where target_id = 'd0000000-0000-4000-8000-000000000013'),
  'Entscheidung mit Zeitpunkt und Bearbeiter');
select is((select array_agg(e.status::text order by e.created_at, e.status)
           from public.report_events e join public.reports r on r.id = e.report_id
           where r.reporter_profile_id = pg_temp.pid('anna')),
  array['open', 'in_review', 'rejected'], 'Verlauf: offen → in Prüfung → abgewiesen');
select is((select count(*)::int from public.notifications
           where kind = 'report_decided' and profile_id in (pg_temp.pid('anna'), pg_temp.pid('carla'), pg_temp.pid('david'))),
  3, 'Alle meldenden Personen werden über die Entscheidung informiert');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select ok((select r ->> 'status' = 'rejected' and r ->> 'handled_at' is not null
           from jsonb_array_elements(public.get_my_reports()) r), 'Meldende Person sieht Entscheidung und Zeitpunkt');
select ok((public.export_my_data() -> 'consents') @> '[{"granted": true}, {"granted": false}]'
          and jsonb_array_length(public.export_my_data() -> 'reports') = 1,
  'Datenexport enthält Einwilligungen und eigene Meldungen');
select throws_ok($$ select public.admin_get_dsa_stats() $$, '42501', null, 'Transparenzzahlen nur für Admins');

select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');
create temp table dsa as select public.admin_get_dsa_stats() as j;
select ok((select (j ->> 'reports')::int >= 3 and (j ->> 'rejected')::int >= 3 from dsa), 'Transparenz: Anzahl und Ergebnis');
select ok((select (j -> 'by_reason' ->> 'misleading')::int >= 2 from dsa), 'Transparenz: nach Grund');
select ok((select (j ->> 'median_hours') is not null and (j ->> 'auto_offline')::int >= 1 from dsa),
  'Transparenz: Bearbeitungszeit und automatische Offline-Schaltungen');

-- ---------------------------------------------------------------------------
-- Creator sehen nur eigene Daten
-- ---------------------------------------------------------------------------
select pg_temp.logout();
insert into public.creators (profile_id, display_name, commission_bp)
values (pg_temp.pid('david'), 'David', 7000) on conflict do nothing;
insert into public.clicks (id, video_id, kind, network, host, target_url, creator_profile_id)
values (gen_random_uuid(), 'd0000000-0000-4000-8000-000000000001', 'wishlo', 'none', 'shop.example',
        'https://shop.example', pg_temp.pid('eva'));

select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select is((select array_agg(profile_id) from public.creators), array[pg_temp.pid('david')],
  'Creator sieht nur den eigenen Creator-Eintrag');
select is((public.get_creator_earnings() -> 'totals' ->> 'clicks')::int, 0, 'Einnahmen nur aus eigenen Videos');
select is((select count(*)::int from public.creator_applications where profile_id <> pg_temp.pid('david')), 0,
  'Fremde Bewerbungen unsichtbar');
select throws_ok($$ select public.admin_get_revenue(30) $$, '42501', null, 'Keine Gesamtumsätze für Creator');
select throws_ok($$ select public.admin_list_creators() $$, '42501', null, 'Keine Creator-Liste für Creator');

select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select ok((public.get_creator_earnings() -> 'totals' ->> 'clicks')::int >= 1, 'Eva sieht ihre eigenen Klicks');

-- ---------------------------------------------------------------------------
-- Klicks, Umsätze, Preise: Schreiben nur über die Service-Rolle
-- ---------------------------------------------------------------------------
select pg_temp.logout();
select is(
  array(select t from unnest(array['clicks', 'affiliate_transactions', 'creator_payouts', 'amazon_revenue',
                                   'shop_links', 'price_fetch_log', 'product_best_prices', 'video_stats',
                                   'link_checks', 'report_events', 'consent_events']) t
        where has_table_privilege('authenticated', 'public.' || t, 'INSERT')
           or has_table_privilege('authenticated', 'public.' || t, 'UPDATE')
           or has_table_privilege('authenticated', 'public.' || t, 'DELETE')),
  '{}'::text[], 'App hat keine Schreibrechte auf Klicks, Umsätze, Preise und Protokolle');
select is(
  array(select f from unnest(array['click_record', 'affiliate_store_transactions', 'affiliate_mock_clicks',
                                   'affiliate_log_sync', 'price_refresh_claim', 'price_refresh_store',
                                   'price_refresh_release', 'creator_payout_prepare', 'creator_payout_complete',
                                   'open_offer']) f
        where exists (select 1 from pg_proc p join pg_namespace n on n.oid = p.pronamespace
                      where n.nspname = 'public' and p.proname = f
                        and (has_function_privilege('authenticated', p.oid, 'execute')
                             or has_function_privilege('anon', p.oid, 'execute')))),
  '{}'::text[], 'Schreibende Backend-Funktionen nicht über die App aufrufbar');
select ok(
  (select bool_and(has_function_privilege('service_role', p.oid, 'execute'))
   from pg_proc p join pg_namespace n on n.oid = p.pronamespace
   where n.nspname = 'public' and p.proname in ('click_record', 'affiliate_store_transactions', 'price_refresh_store')),
  'Service-Rolle (Edge Functions) darf sie aufrufen');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select throws_ok(
  $$ update public.shop_links set price_cents = 1 where video_id = 'd0000000-0000-4000-8000-000000000001' $$,
  '42501', null, 'Creator kann Preise nicht selbst setzen');

select * from finish();
rollback;
