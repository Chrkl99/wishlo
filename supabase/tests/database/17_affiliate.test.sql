-- Affiliate (Creator-Programm Schritt 6): Klicks, Transaktionen, Creator-Anteil,
-- "besorgt" nach Kauf, Dashboard, Auszahlung, Admin-Übersicht, Rechte
begin;
create extension if not exists pgtap with schema extensions;
select plan(42);

create function pg_temp.login(p_account uuid) returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('sub', p_account, 'role', 'authenticated')::text, true);
  execute 'set local role authenticated';
end $$;
create function pg_temp.as_service() returns void language plpgsql as $$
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
create function pg_temp.tx(p_ext text) returns public.affiliate_transactions language sql security definer as $$
  select * from public.affiliate_transactions where external_id = p_ext
$$;
create function pg_temp.has_reaction(p_profile uuid, p_product uuid, p_type text) returns boolean
language sql security definer as $$
  select exists (select 1 from public.reactions where profile_id = p_profile and product_id = p_product
                 and type::text = p_type)
$$;

-- Anna wünscht sich die Espressomaschine (Video 1 von Creatorin Eva)
insert into public.reactions (profile_id, product_id, type, video_id)
values (pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000001', 'like', 'd0000000-0000-4000-8000-000000000001')
on conflict do nothing;

-- ---------------------------------------------------------------------------
-- Klick: Ziel als Nutzer bestimmen, speichern nur als Service
-- ---------------------------------------------------------------------------
create temp table resolved (name text primary key, j jsonb, click uuid default gen_random_uuid());
grant all on resolved to authenticated, service_role;

select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
select public.set_analytics_consent(true);  -- Einwilligung serverseitig
insert into resolved (name, j) values
  ('mit_einwilligung', public.click_resolve('d0000000-0000-4000-8000-000000000001', null, pg_temp.pid('anna'))),
  ('ohne_einwilligung', public.click_resolve('d0000000-0000-4000-8000-000000000001')),
  ('gesponsert', public.click_resolve('d0000000-0000-4000-8000-000000000002'));

select is((select j ->> 'profile_id' from resolved where name = 'mit_einwilligung'), pg_temp.pid('anna')::text,
  'Eigenes Profil wird übernommen (mit Einwilligung)');
select is((select j ->> 'creator_profile_id' from resolved where name = 'mit_einwilligung'), pg_temp.pid('eva')::text,
  'Klick kennt die Creatorin');
select throws_ok(
  $$ select public.click_record(gen_random_uuid(), (select j from resolved limit 1), 'mock', 'https://example.com/a2') $$,
  '42501', null, 'App kann Klicks nicht selbst speichern');
select throws_ok($$ select count(*) from public.clicks $$, '42501', null, 'Klicks nicht lesbar');

select pg_temp.as_service();
select lives_ok($$
  select public.click_record(click, j, 'mock', 'https://example.com/a2?subid=' || click) from resolved
$$, 'Edge Function speichert die Klicks');
select pg_temp.logout();
select is((select count(*)::int from public.clicks), 3, 'drei Klicks gespeichert');
select is((select count(*)::int from public.clicks where profile_id is not null), 1,
  'Ohne Einwilligung kein Profil am Klick');

-- ---------------------------------------------------------------------------
-- Transaktionen: SubID -> Klick -> Video -> Creator, 70 % der Netto-Provision
-- ---------------------------------------------------------------------------
select pg_temp.as_service();
select is(
  public.affiliate_store_transactions('mock', jsonb_build_array(
    jsonb_build_object('external_id', 't1', 'sub_id', (select click from resolved where name = 'mit_einwilligung'),
                       'commission_cents', 1000, 'order_cents', 12499, 'status', 'pending',
                       'occurred_at', now() - interval '2 days'),
    jsonb_build_object('external_id', 't2', 'sub_id', (select click from resolved where name = 'ohne_einwilligung'),
                       'commission_cents', 3000, 'status', 'confirmed', 'occurred_at', now() - interval '40 days'),
    jsonb_build_object('external_id', 't3', 'sub_id', (select click from resolved where name = 'gesponsert'),
                       'commission_cents', 500, 'status', 'confirmed', 'occurred_at', now() - interval '40 days'),
    jsonb_build_object('external_id', 't4', 'sub_id', 'kein-klick', 'commission_cents', 200,
                       'status', 'pending', 'occurred_at', now()),
    jsonb_build_object('external_id', '', 'commission_cents', 1, 'status', 'pending', 'occurred_at', now())
  )) ->> 'stored', '4', 'Vier Transaktionen übernommen, leere übersprungen');
select is(public.affiliate_store_transactions('amazon', jsonb_build_array(
    jsonb_build_object('external_id', 'a1', 'sub_id', (select click from resolved where name = 'mit_einwilligung'),
                       'commission_cents', 800, 'status', 'confirmed', 'occurred_at', now() - interval '40 days')
  )) ->> 'stored', '1', 'Amazon-Transaktion übernommen');
select pg_temp.logout();

select is((pg_temp.tx('t1')).creator_cents, 700, 'Creatorin bekommt 70 % (700 von 1000 Cent)');
select is((pg_temp.tx('t1')).creator_profile_id, pg_temp.pid('eva'), 'über die SubID der Creatorin zugeordnet');
select is((pg_temp.tx('t1')).video_id, 'd0000000-0000-4000-8000-000000000001'::uuid, 'und dem Video');
select is((pg_temp.tx('t2')).creator_cents, 2100, 'auch ohne Profil am Klick: 2100 Cent');
select is((pg_temp.tx('t3')).creator_cents, 0, 'Gesponsert: keine Wishlo-Provision für den Creator');
select is((pg_temp.tx('t4')).click_id, null, 'Unbekannte SubID: gespeichert, aber ohne Zuordnung');
select is((pg_temp.tx('a1')).creator_profile_id, null, 'Amazon: keine Creator-Zuordnung');
select ok(not pg_temp.has_reaction(pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000001', 'owned'),
  'Unbestätigter Kauf ändert die Wunschliste nicht');

-- Bestätigung im nächsten Abgleich: Wunsch wird "besorgt"
select pg_temp.as_service();
select is(public.affiliate_store_transactions('mock', jsonb_build_array(
    jsonb_build_object('external_id', 't1', 'sub_id', (select click from resolved where name = 'mit_einwilligung'),
                       'commission_cents', 1200, 'status', 'confirmed', 'occurred_at', now() - interval '2 days')
  )) ->> 'wishes_marked', '1', 'Bestätigter Kauf markiert den Wunsch');
select pg_temp.logout();
select is((pg_temp.tx('t1')).creator_cents, 840, 'Geänderte Provision: Anteil neu berechnet');
select is((select count(*)::int from public.affiliate_transactions where external_id = 't1'), 1, 'Idempotent');
select ok(pg_temp.has_reaction(pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000001', 'owned'),
  'Gekauft: steht unter "Hab ich schon"');
select ok(not pg_temp.has_reaction(pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000001', 'like'),
  'und ist kein offener Wunsch mehr');

-- Storno
select pg_temp.as_service();
select public.affiliate_store_transactions('mock', jsonb_build_array(
  jsonb_build_object('external_id', 't4', 'commission_cents', 200, 'status', 'rejected', 'occurred_at', now())));
select pg_temp.logout();
select is((pg_temp.tx('t4')).status::text, 'rejected', 'Storno übernommen');

-- ---------------------------------------------------------------------------
-- Creator-Dashboard
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000004');  -- Eva
create temp table e as select public.get_creator_earnings() as j;
select is((select j -> 'totals' ->> 'purchases' from e), '2', 'Eva: zwei Käufe');
select is((select j -> 'totals' ->> 'confirmed_cents' from e), '2940', 'bestätigt: 840 + 2100');
select is((select j -> 'totals' ->> 'payable_cents' from e), '2100', 'auszahlbar: nur nach der Rückgabefrist');
select is((select j -> 'totals' ->> 'open_cents' from e), '0', 'nichts mehr unbestätigt');
select is(
  (select v ->> 'clicks' from e, jsonb_array_elements(j -> 'videos') v
   where v ->> 'video_id' = 'd0000000-0000-4000-8000-000000000001'),
  '2', 'Klicks je Video');
select throws_ok($$ select count(*) from public.affiliate_transactions $$, '42501', null,
  'Transaktionen nicht direkt lesbar');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna (kein Creator)
select throws_ok($$ select public.get_creator_earnings() $$, 'WL404', null, 'Nur für Creator');

-- ---------------------------------------------------------------------------
-- Auszahlung: nur bestätigt, nach Rückgabefrist, ab 25 €, verifiziertes Konto
-- ---------------------------------------------------------------------------
select pg_temp.as_service();
select is((select count(*)::int from public.creator_payout_prepare()), 0, 'Ohne Auszahlungskonto keine Auszahlung');
select pg_temp.logout();
insert into public.payout_accounts (account_id, stripe_account_id, status)
values ('a0000000-0000-4000-8000-000000000004', 'acct_eva', 'verified');

select pg_temp.as_service();
select is((select count(*)::int from public.creator_payout_prepare()), 0, 'Unter 25 € (21 €): noch nicht');
select public.affiliate_store_transactions('mock', jsonb_build_array(
  jsonb_build_object('external_id', 't5', 'sub_id', (select click from resolved where name = 'ohne_einwilligung'),
                     'commission_cents', 1000, 'status', 'confirmed', 'occurred_at', now() - interval '35 days')));
create temp table p1 as select * from public.creator_payout_prepare();
select is((select amount_cents from p1), 2800, 'Ab 25 €: Auszahlung über 28 €');
select is((select stripe_account_id from p1), 'acct_eva', 'auf Evas Express-Konto');

-- Überweisung fehlgeschlagen: Beträge wieder frei, nächster Versuch möglich
select public.creator_payout_complete((select payout_id from p1), null, false, 'insufficient balance');
create temp table p2 as select * from public.creator_payout_prepare();
select is((select amount_cents from p2), 2800, 'Nach Fehlschlag erneut vorbereitet');
select public.creator_payout_complete((select payout_id from p2), 'tr_1', true);
select is((select count(*)::int from public.creator_payout_prepare()), 0, 'Ausgezahlt: nichts mehr offen');

-- Ausgezahlte Transaktionen ändert ein späterer Abgleich nicht mehr
select public.affiliate_store_transactions('mock', jsonb_build_array(
  jsonb_build_object('external_id', 't5', 'commission_cents', 1, 'status', 'rejected', 'occurred_at', now())));
select pg_temp.logout();
select is((pg_temp.tx('t5')).creator_cents, 700, 'Ausgezahlt bleibt ausgezahlt');

select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select is((public.get_creator_earnings() -> 'totals' ->> 'paid_cents'), '2800', 'Dashboard: 28 € ausgezahlt');

-- ---------------------------------------------------------------------------
-- Admin: Einnahmen und Amazon-Umsatz
-- ---------------------------------------------------------------------------
select throws_ok($$ select public.admin_set_amazon_revenue(current_date, 100) $$, '42501', null,
  'Amazon-Umsatz nur durch Admins');
select pg_temp.login('a0000000-0000-4000-8000-0000000000ad');
select public.admin_set_amazon_revenue(current_date, 4321, 'PartnerNet Dezember');
create temp table rv as select public.admin_get_revenue(60) as j;
select is((select j ->> 'amazon_cents' from rv), '4321', 'Amazon-Gesamtumsatz in der Übersicht');
select is((select j ->> 'clicks' from rv), '3', 'Klicks in der Übersicht');
select is((select j ->> 'creator_share_cents' from rv), '3640', 'Creator-Anteile (840 + 2100 + 700)');

select * from finish();
rollback;
