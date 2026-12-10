-- Meilenstein 7: Geschenkgruppen und Zahlung
-- Geldberechnung, Ablauf (starten, beitreten, Gäste, zahlen, Ziel senken,
-- auszahlen, erstatten, Beleg), Rollen, Fristen und vor allem: Der Beschenkte
-- sieht nichts davon.
begin;
create extension if not exists pgtap with schema extensions;
select plan(111);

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

-- Zwischenwerte (Gruppen-IDs, Gast-Geheimnis) über Rollenwechsel hinweg
create temp table v (k text primary key, val text);
grant all on v to authenticated, anon, service_role;
create function pg_temp.put(p_k text, p_v text) returns void language sql as $$
  insert into v values (p_k, p_v) on conflict (k) do update set val = excluded.val
$$;
create function pg_temp.get(p_k text) returns text language sql as $$ select val from v where k = p_k $$;
create function pg_temp.gid(p_k text) returns uuid language sql as $$ select val::uuid from v where k = p_k $$;

-- Konten: anna=1, carla=2, david=3, eva=4
-- ---------------------------------------------------------------------------
-- Geldberechnung
-- ---------------------------------------------------------------------------
select is(app.payout_fee_cents(30000), 285, 'Auszahlungskosten bei 300 €: 2,00 + 0,75 + 0,10 € (SPEC-Beispiel)');
select is((select array[target_cents, fee_cents] from app.target_for(29715)), array[30000, 285],
  'Zielbetrag rechnet die Kosten auf den Topf ein: 297,15 € werden 300,00 €');
select is((select target_cents from app.target_for(12999)), 13243, 'Ziel für 129,99 €');
select ok((select target_cents - fee_cents = 12999 from app.target_for(12999)),
  'Nach Abzug der Auszahlungskosten bleibt genau das Geschenk');
select is(app.service_fee_cents(2500, 'card'), 64, 'Kartengebühr auf 25 €: 1,5 % + 0,25 € vom Gesamtbetrag');
select ok(2500 + 64 - (25 + ceil((2500 + 64) * 0.015)) >= 2500,
  'Nach der Stripe-Gebühr kommt der volle Anteil im Topf an');
select is(app.service_fee_cents(2500, 'sepa_debit'), 35, 'SEPA: fest 0,35 €');
select is(app.service_fee_cents(2500, 'paypal'), null, 'PayPal ist bis zur Freigabe abgeschaltet');
select is(app.split_proportional(100, array[1, 1, 1]), array[34, 33, 33], 'Erstattung anteilig, Restcent vorne');
select is(app.split_proportional(130, array[3579, 3579]), array[65, 65], 'Überschuss je zur Hälfte');
select is((select sum(x)::int from unnest(app.split_proportional(1001, array[7, 13, 29, 51])) x), 1001,
  'Anteilige Aufteilung ergibt immer genau die Summe');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select is((public.quote_gift_group(29715, 0, 6) ->> 'target_cents')::int, 30000, 'Vorschau: Ziel 300 €');
select is((public.quote_gift_group(29715, 0, 6) ->> 'per_member_cents')::int, 5000, 'Vorschau: 50 € pro Person');
select throws_ok($$ select public.quote_gift_group(0) $$, '22023', null, 'Kein Geschenk ohne Betrag');
select throws_ok($$ select public.quote_gift_group(1000, 2000) $$, '22023', null, 'Puffer höchstens so groß wie das Geschenk');

-- ---------------------------------------------------------------------------
-- Starten: Carla für David (befreundet), 100 € + 5 € Puffer
-- ---------------------------------------------------------------------------
select lives_ok($$ select pg_temp.put('g1', public.start_gift_group(pg_temp.pid('david'),
                     p_title => 'Kamera für David', p_gift_cents => 10000, p_buffer_cents => 500)::text) $$,
  'Carla startet eine Gruppe für ihren Freund David');
select is((public.get_gift_group(pg_temp.gid('g1')) ->> 'target_cents')::int, 10737,
  'Ziel = 105 € + Auszahlungskosten');
select is((public.get_gift_group(pg_temp.gid('g1')) ->> 'is_organizer')::boolean, true, 'Carla ist Organisatorin');
select is((public.get_gift_group(pg_temp.gid('g1')) ->> 'my_share_cents')::int, 10737, 'Allein trägt sie alles');
select is((public.get_gift_group(pg_temp.gid('g1')) ->> 'payout_account'), 'none', 'Noch kein Auszahlungskonto');
select ok(char_length(public.get_gift_group(pg_temp.gid('g1')) ->> 'invite_token') >= 32, 'Einladungslink vorhanden');
select pg_temp.put('t1', public.get_gift_group(pg_temp.gid('g1')) ->> 'invite_token');
select throws_ok($$ select public.start_gift_group(pg_temp.pid('carla'), p_gift_cents => 1000) $$,
  '42501', null, 'Keine Gruppe für sich selbst');
select throws_ok($$ select public.start_gift_group(pg_temp.pid('david'), p_gift_cents => 1000,
                     p_deadline => now() - interval '1 day') $$,
  '22023', null, 'Frist muss in der Zukunft liegen');
select throws_ok($$ update public.gift_groups set target_cents = 1 where id = pg_temp.gid('g1') $$,
  '42501', null, 'Gruppen ändert die App nicht direkt');

-- ---------------------------------------------------------------------------
-- Der Beschenkte (David) sieht nichts – auch nicht mit dem Link
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select is((select count(*)::int from public.gift_groups where id = pg_temp.gid('g1')), 0, 'David sieht die Gruppe nicht');
select is((select count(*)::int from public.group_members where group_id = pg_temp.gid('g1')), 0, 'David sieht keine Mitglieder');
select throws_ok($$ select public.get_gift_group(pg_temp.gid('g1')) $$, 'WL404', null, 'Details: nicht gefunden');
select is(public.get_group_invite(pg_temp.get('t1')), null, 'Einladungslink zeigt David nichts');
select throws_ok($$ select public.join_gift_group(p_invite_token => pg_temp.get('t1')) $$, 'WL404', null,
  'David kann nicht per Link beitreten');
select ok(not exists (select 1 from jsonb_array_elements(public.get_gift_groups()) g
                      where g ->> 'id' = pg_temp.get('g1')), 'Nicht in Davids Gruppenliste');

-- ---------------------------------------------------------------------------
-- Anna tritt per Link bei, ein Gast im Browser
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is(public.join_gift_group(p_invite_token => pg_temp.get('t1')), pg_temp.gid('g1'), 'Anna tritt per Link bei');
select is(public.join_gift_group(p_invite_token => pg_temp.get('t1')), pg_temp.gid('g1'), 'Zweimal beitreten schadet nicht');
select is((public.get_gift_group(pg_temp.gid('g1')) ->> 'my_share_cents')::int, 5368, 'Anna: Hälfte (abgerundet)');
select is((select sum(share_cents)::int from public.group_members where group_id = pg_temp.gid('g1')), 10737,
  'Anteile ergeben genau das Ziel');

select pg_temp.anon();
select is(public.get_group_invite(pg_temp.get('t1')) ->> 'organizer_name', 'Carla', 'Link zeigt Gästen die Organisatorin');
select is(public.get_group_invite(pg_temp.get('t1')) -> 'guest', 'null'::jsonb, 'Ohne Geheimnis kein Gastanteil');
select throws_ok($$ select public.join_gift_group_as_guest(pg_temp.get('t1'), 'David', 'DAVID@example.com') $$,
  'WL404', null, 'Der Beschenkte kommt auch als Gast nicht hinein');
select throws_ok($$ select public.join_gift_group_as_guest(pg_temp.get('t1'), 'Oma', 'keine-mail') $$,
  '22023', null, 'Gäste brauchen eine gültige E-Mail');
select lives_ok($$ select pg_temp.put('s1', public.join_gift_group_as_guest(pg_temp.get('t1'), 'Oma Gerda', 'oma@example.com')) $$,
  'Oma tritt als Gast bei');
select is((public.get_group_invite(pg_temp.get('t1'), pg_temp.get('s1')) -> 'guest' ->> 'share_cents')::int, 3579,
  'Gast sieht ihren Anteil (ein Drittel)');
select throws_ok($$ select count(*) from public.group_members $$, '42501', null, 'Gäste lesen keine Tabellen direkt');
select throws_ok($$ select public.prepare_guest_payment(pg_temp.get('t1'), 'falsches-geheimnis-0123456789', 'card') $$,
  'WL404', null, 'Ohne richtiges Geheimnis keine Zahlung');

-- ---------------------------------------------------------------------------
-- Zahlen: Gast per Karte, Anna per SEPA
-- ---------------------------------------------------------------------------
select pg_temp.put('p1', public.prepare_guest_payment(pg_temp.get('t1'), pg_temp.get('s1'), 'card') ->> 'payment_id');
select is((select (public.prepare_guest_payment(pg_temp.get('t1'), pg_temp.get('s1'), 'card') ->> 'fee_cents')::int), 80,
  'Gebühr getrennt: 80 Cent auf 35,79 €');
select throws_ok($$ select public.attach_checkout_session(pg_temp.gid('p1'), 'cs_x') $$, '42501', null,
  'Checkout zuordnen darf nur das Backend');

select pg_temp.service();
-- der erste vorbereitete Checkout wurde durch den zweiten ersetzt
select is((select status::text from public.payments where id = pg_temp.gid('p1')), 'failed',
  'Ein neuer Checkout verwirft den alten');
select pg_temp.put('p1', (select id::text from public.payments where status = 'pending'
                          and member_id = (select id from public.group_members where guest_name = 'Oma Gerda')));
select lives_ok($$ select public.attach_checkout_session(pg_temp.gid('p1'), 'cs_test_oma') $$, 'Backend ordnet Checkout zu');
select is(public.apply_stripe_event('evt_1', 'checkout.session.completed',
            '{"id":"cs_test_oma","payment_status":"paid","amount_total":3658,"payment_intent":"pi_oma"}'),
  'amount_mismatch', 'Falscher Betrag wird nicht verbucht');
select is(public.apply_stripe_event('evt_2', 'checkout.session.completed',
            '{"id":"cs_test_oma","payment_status":"paid","amount_total":3659,"payment_intent":"pi_oma"}'),
  'succeeded', 'Zahlung verbucht');
select is(public.apply_stripe_event('evt_2', 'checkout.session.completed',
            '{"id":"cs_test_oma","payment_status":"paid","amount_total":3659,"payment_intent":"pi_oma"}'),
  'duplicate', 'Dasselbe Ereignis ein zweites Mal: nichts passiert');
select is((select collected_cents from public.gift_groups where id = pg_temp.gid('g1')), 3579,
  'Topf zählt nur den Anteil (Gebühr geht an Stripe)');
select is(public.apply_stripe_event('evt_3', 'payment_intent.created', '{"id":"pi_x"}'), 'ignored',
  'Unbekannte Ereignisse werden quittiert');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((select count(*)::int from public.payments where group_id = pg_temp.gid('g1') and status = 'succeeded'), 1,
  'Anna sieht die Zahlungsliste');
select pg_temp.put('p2', public.prepare_payment(pg_temp.gid('g1'), 'sepa_debit') ->> 'payment_id');
select is((select fee_cents from public.payments where id = pg_temp.gid('p2')), 35, 'SEPA-Gebühr 0,35 €');
select throws_ok($$ select public.prepare_payment(pg_temp.gid('g1'), 'paypal') $$, '22023', null, 'PayPal noch nicht');

select pg_temp.service();
select public.attach_checkout_session(pg_temp.gid('p2'), 'cs_test_anna');
select is(public.apply_stripe_event('evt_4', 'checkout.session.completed',
            '{"id":"cs_test_anna","payment_status":"unpaid","amount_total":3614,"payment_intent":"pi_anna"}'),
  'processing', 'Lastschrift läuft noch');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((public.get_gift_group(pg_temp.gid('g1')) ->> 'my_processing')::boolean, true, 'Anna sieht: in Bearbeitung');
select throws_ok($$ select public.leave_gift_group(pg_temp.gid('g1')) $$, 'WL409', null,
  'Wer zahlt, kann nicht mehr austreten');

select pg_temp.service();
select is(public.apply_stripe_event('evt_5', 'checkout.session.async_payment_succeeded',
            '{"id":"cs_test_anna","payment_status":"paid","amount_total":3614,"payment_intent":"pi_anna"}'),
  'succeeded', 'Lastschrift eingegangen');
select is((select collected_cents from public.gift_groups where id = pg_temp.gid('g1')), 7158, 'Topf: 71,58 €');

-- ---------------------------------------------------------------------------
-- Ziel senken (vor der Frist), reicht der Topf -> funded
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.update_gift_group(pg_temp.gid('g1'), p_gift_cents => 5000) $$, '42501', null,
  'Nur die Organisatorin ändert das Ziel');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select lives_ok($$ select public.update_gift_group(pg_temp.gid('g1'), p_gift_cents => 6800, p_buffer_cents => 0) $$,
  'Carla senkt das Ziel auf 68 €');
select is((select status::text from public.gift_groups where id = pg_temp.gid('g1')), 'funded',
  'Topf reicht: Ziel erreicht');
select is((select target_cents from public.gift_groups where id = pg_temp.gid('g1')), 7028, 'Neues Ziel 70,28 €');
select ok(exists (select 1 from public.notifications where kind = 'group_funded' and group_id = pg_temp.gid('g1')),
  'Carla bekommt den Hinweis "Ziel erreicht"');

-- ---------------------------------------------------------------------------
-- Auszahlung: erst mit geprüftem Konto (KYC), Überschuss anteilig zurück
-- ---------------------------------------------------------------------------
select throws_ok($$ select public.prepare_payout(pg_temp.gid('g1')) $$, 'WL409', 'payout account not verified',
  'Ohne Identitätsprüfung keine Auszahlung');
select pg_temp.service();
select public.save_payout_account('a0000000-0000-4000-8000-000000000002', 'acct_carla', 'pending');
select is(public.apply_stripe_event('evt_6', 'account.updated',
            '{"id":"acct_carla","payouts_enabled":true,"details_submitted":true}'), 'account',
  'Stripe meldet: Konto geprüft');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select is(public.get_payout_account() ->> 'status', 'verified', 'Carla sieht ihr geprüftes Konto');
select pg_temp.put('po', public.prepare_payout(pg_temp.gid('g1'), true) ->> 'payout_id');
select is((select amount_cents from public.payouts where id = pg_temp.gid('po')), 6800, 'Ausgezahlt wird das Geschenk');
select is((select array_agg(amount_cents order by amount_cents)::int[] from public.refunds
           where group_id = pg_temp.gid('g1')), array[65, 65],
  'Überschuss 1,30 € je zur Hälfte zurück');
select is((public.prepare_payout(pg_temp.gid('g1')) ->> 'payout_id'), pg_temp.get('po'),
  'Erneuter Versuch nutzt dieselbe Auszahlung');
select throws_ok($$ select public.complete_payout(pg_temp.gid('po'), 'tr_1', true) $$, '42501', null,
  'Auszahlung bestätigt nur das Backend');

select pg_temp.service();
select public.complete_payout(pg_temp.gid('po'), 'tr_1', true);
select is((select status::text from public.gift_groups where id = pg_temp.gid('g1')), 'paid_out', 'Ausgezahlt');
select is(jsonb_array_length(public.claim_pending_refunds()), 2, 'Zwei Erstattungen zur Bearbeitung');
select is(jsonb_array_length(public.claim_pending_refunds()), 0, 'Nicht doppelt vergeben');
select lives_ok($$ select public.complete_refund(r.id, 're_' || r.id, 'succeeded')
                   from public.refunds r where r.group_id = pg_temp.gid('g1') $$, 'Erstattungen durch');
select is((select collected_cents from public.gift_groups where id = pg_temp.gid('g1')), 7028,
  'Topf nach Erstattung = Ziel');

-- Beleg
insert into storage.objects (bucket_id, name) values ('receipts', pg_temp.get('g1') || '/beleg.jpg');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select throws_ok($$ select public.attach_group_receipt(pg_temp.gid('g1'), 'andere-gruppe/beleg.jpg') $$, '22023', null,
  'Beleg nur aus dem Ordner der Gruppe');
select lives_ok($$ select public.attach_group_receipt(pg_temp.gid('g1'), pg_temp.get('g1') || '/beleg.jpg') $$,
  'Carla lädt den Beleg hoch');
select is((select status::text from public.gift_groups where id = pg_temp.gid('g1')), 'completed', 'Gruppe abgeschlossen');
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((select count(*)::int from storage.objects where bucket_id = 'receipts'), 1, 'Mitglieder sehen den Beleg');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select is((select count(*)::int from storage.objects where bucket_id = 'receipts'), 0, 'David sieht den Beleg nicht');
select is((select count(*)::int from public.notifications), 0, 'David bekommt keinen einzigen Hinweis');
select is((select count(*)::int from public.payouts), 0, 'David sieht keine Auszahlung');
select is((select count(*)::int from public.refunds), 0, 'David sieht keine Erstattung');

-- ---------------------------------------------------------------------------
-- Aus einem Wunsch: Status "Gruppe sammelt", für David unsichtbar
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select pg_temp.put('item', (select wi.id::text from public.wishlist_items wi join public.wishlists w on w.id = wi.wishlist_id
                            where w.profile_id = pg_temp.pid('david') limit 1));
select pg_temp.put('g2', public.start_gift_group(p_item_id => pg_temp.gid('item'), p_gift_cents => 4000)::text);
select is((select status from public.get_wishlist_items((select wishlist_id from public.wishlist_items
           where id = pg_temp.gid('item'))) where item_id = pg_temp.gid('item')), 'group',
  'Der Wunsch zeigt "Gruppe sammelt"');
select throws_ok($$ select public.cancel_reservation(pg_temp.gid('item')) $$, 'WL404', null,
  'Gruppen-Reservierung lässt sich nicht einfach zurücknehmen');
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select throws_ok($$ select public.reserve_wishlist_item(pg_temp.gid('item')) $$, 'WL409', null,
  'Den Wunsch kann niemand mehr extra reservieren');
select is((select group_id from public.get_wishlist_items((select wishlist_id from public.wishlist_items
           where id = pg_temp.gid('item'))) where item_id = pg_temp.gid('item')), pg_temp.gid('g2'),
  'Freunde sehen die Gruppe am Wunsch …');
select is(public.join_gift_group(pg_temp.gid('g2')), pg_temp.gid('g2'), '… und können direkt mitmachen');
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select is((select status from public.get_wishlist_items((select wishlist_id from public.wishlist_items
           where id = pg_temp.gid('item'))) where item_id = pg_temp.gid('item')), null,
  'David sieht an seinem Wunsch nichts');

-- Organisator übergeben, freie Aufteilung, Anstupsen, Abbruch mit Erstattung
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select throws_ok($$ select public.set_group_split(pg_temp.gid('g2'), 'custom',
                     jsonb_build_object((select id from public.group_members where group_id = pg_temp.gid('g2') and role = 'organizer')::text, 1000)) $$,
  '22023', null, 'Freie Aufteilung braucht alle offenen Mitglieder');
select lives_ok($$ select public.set_group_split(pg_temp.gid('g2'), 'custom',
                     (select jsonb_object_agg(id::text, case when role = 'organizer' then 1000
                                              else (select target_cents from public.gift_groups where id = pg_temp.gid('g2')) - 1000 end)
                      from public.group_members where group_id = pg_temp.gid('g2'))) $$,
  'Freie Aufteilung, Summe = Ziel');
select is(public.nudge_group_members(pg_temp.gid('g2')), 1, 'Anstupsen erreicht Anna');
select throws_ok($$ select public.nudge_group_members(pg_temp.gid('g2')) $$, 'WL429', null, 'Nicht im Minutentakt');
select lives_ok($$ select public.transfer_group_organizer(pg_temp.gid('g2'),
                     (select id from public.group_members where group_id = pg_temp.gid('g2') and profile_id = pg_temp.pid('anna'))) $$,
  'Carla übergibt die Organisation an Anna');
select throws_ok($$ select public.cancel_gift_group(pg_temp.gid('g2')) $$, '42501', null, 'Carla ist jetzt nur Mitglied');
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((public.get_gift_group(pg_temp.gid('g2')) ->> 'is_organizer')::boolean, true, 'Anna organisiert jetzt');
select is(public.cancel_gift_group(pg_temp.gid('g2')), 0, 'Anna bricht ab (noch nichts gezahlt)');
select is((select count(*)::int from public.reservations where wishlist_item_id = pg_temp.gid('item')), 0,
  'Der Wunsch ist wieder frei');

-- ---------------------------------------------------------------------------
-- Kinderliste per Link: Eva (keine Freundin) startet, Mutter Anna sieht die Gruppe
-- ---------------------------------------------------------------------------
select pg_temp.logout();
select pg_temp.put('benitem', (select wi.id::text from public.wishlist_items wi
                               where wi.wishlist_id = 'e0000000-0000-4000-8000-000000000001'
                                 and wi.product_id = 'c0000000-0000-4000-8000-000000000005'));
select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select throws_ok($$ select public.start_gift_group(p_item_id => pg_temp.gid('benitem'), p_gift_cents => 2000) $$,
  'WL404', null, 'Ohne Link kein Zugriff auf die Kinderliste');
select lives_ok($$ select pg_temp.put('g3', public.start_gift_group(p_item_id => pg_temp.gid('benitem'),
                     p_share_token => 'seed-share-token-ben-birthday-2027-0123456789abcdef', p_gift_cents => 2000)::text) $$,
  'Mit dem Link darf Eva eine Gruppe für Ben starten');
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select ok(exists (select 1 from jsonb_array_elements(public.get_gift_groups()) g
                  where g ->> 'id' = pg_temp.get('g3') and (g ->> 'is_member')::boolean = false),
  'Mutter Anna sieht die Gruppe für ihr Kind (ohne Mitglied zu sein)');
select is(public.join_gift_group(pg_temp.gid('g3')), pg_temp.gid('g3'), 'Anna kann mitmachen');

-- Frist verpasst: alles zurück (auch eine später eingehende Lastschrift)
select pg_temp.put('p3', public.prepare_payment(pg_temp.gid('g3'), 'card') ->> 'payment_id');
select pg_temp.service();
select public.attach_checkout_session(pg_temp.gid('p3'), 'cs_test_g3');
select public.apply_stripe_event('evt_7', 'checkout.session.completed',
  jsonb_build_object('id', 'cs_test_g3', 'payment_status', 'paid', 'payment_intent', 'pi_g3',
                     'amount_total', (select amount_cents + fee_cents from public.payments where id = pg_temp.gid('p3'))));
select pg_temp.logout();
update public.group_members set joined_at = now() - interval '3 days' where group_id = pg_temp.gid('g3');
select pg_temp.service();
select ok(public.create_group_reminders() >= 1, 'Erinnerung an Eva (seit 3 Tagen nicht gezahlt)');
select is(public.create_group_reminders(), 0, 'Jede Erinnerung nur einmal');
select pg_temp.logout();
update public.gift_groups set deadline = now() - interval '1 minute' where id = pg_temp.gid('g3');
select pg_temp.service();
select ok(public.close_expired_gift_groups() >= 1, 'Abgelaufene Gruppe wird geschlossen');
select is((select status::text || '/' || closed_reason from public.gift_groups where id = pg_temp.gid('g3')),
  'refunded/goal_missed', 'Ziel verfehlt: Status erstattet');
select is((select count(*)::int from public.refunds where group_id = pg_temp.gid('g3') and reason = 'goal_missed'), 1,
  'Annas Zahlung geht automatisch zurück');

select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select ok(exists (select 1 from jsonb_array_elements(public.get_notifications()) n where n ->> 'kind' = 'group_closed'),
  'Eva bekommt den Hinweis, dass die Gruppe geschlossen wurde');
select lives_ok($$ select public.mark_notifications_read() $$, 'Hinweise als gelesen markieren');

-- Realtime: Fortschritt live, RLS gilt dort auch
select is((select array_agg(tablename::text order by tablename) from pg_publication_tables
           where pubname = 'supabase_realtime' and tablename in ('gift_groups', 'group_members', 'payments')),
  array['gift_groups', 'payments'], 'Fortschritt und Zahlungen sind live');

select * from finish();
rollback;
