-- Regel 2: Der Beschenkte sieht nie, was für ihn geplant wird.
-- Gilt für Geschenkgruppen, Mitglieder, Zahlungen, Reservierungen und den Gruppenchat –
-- auch für die Eltern, wenn ihr Kind der Empfänger ist.
begin;
create extension if not exists pgtap with schema extensions;
select plan(24);

-- Hilfsfunktionen (nur in dieser Transaktion)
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

-- Konten aus seed.sql
-- anna  a0000000-0000-4000-8000-000000000001   (Empfängerin Gruppe 1, Mutter von Ben)
-- carla a0000000-0000-4000-8000-000000000002   (Organisatorin Gruppe 1, Mitglied Gruppe 2)
-- david a0000000-0000-4000-8000-000000000003   (Mitglied Gruppe 1, Organisator Gruppe 2)
-- eva   a0000000-0000-4000-8000-000000000004   (unbeteiligt)
-- Gruppe 1 = für Anna, Gruppe 2 = für Ben

-- ---------------------------------------------------------------------------
-- Anna (Empfängerin und Mutter des Empfängers Ben)
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');

select is((select count(*)::int from public.gift_groups), 0,
  'Anna sieht keine Geschenkgruppe – weder für sich noch für ihr Kind');
select is((select count(*)::int from public.group_members), 0,
  'Anna sieht keine Gruppenmitglieder');
select is((select count(*)::int from public.payments), 0,
  'Anna sieht keine Zahlungen');
select is((select count(*)::int from public.reservations), 0,
  'Anna sieht keine Reservierungen auf ihren oder Bens Listen');
select is((select count(*)::int from public.conversations where type = 'gift_group'), 0,
  'Anna sieht den Geschenkgruppen-Chat nicht');
select is((select count(*)::int from public.messages
           where conversation_id = '80000000-0000-4000-8000-000000000001'), 0,
  'Anna sieht keine Nachrichten aus dem Geschenkgruppen-Chat');
select is((select count(*)::int from public.conversations where type = 'direct'), 1,
  'Anna sieht ihren normalen Einzelchat weiterhin');

select throws_ok(
  $$ insert into public.gift_groups (recipient_profile_id, organizer_profile_id)
     values ('b0000000-0000-4000-8000-0000000000b1', pg_temp.pid('anna')) $$,
  '42501', null,
  'Eltern können keine Gruppe für ihr eigenes Kind starten');

select throws_ok(
  $$ insert into public.gift_groups (recipient_profile_id, organizer_profile_id)
     values (pg_temp.pid('anna'), pg_temp.pid('carla')) $$,
  '42501', null,
  'Niemand kann im Namen eines anderen Profils eine Gruppe starten');

-- ---------------------------------------------------------------------------
-- Carla (Organisatorin Gruppe 1, Mitglied Gruppe 2)
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000002');

select is((select count(*)::int from public.gift_groups), 2,
  'Carla sieht beide Gruppen, in denen sie Mitglied ist');
select is((select count(*)::int from public.group_members
           where group_id = '90000000-0000-4000-8000-000000000001'), 2,
  'Carla sieht die Mitglieder der Gruppe für Anna');
select is((select count(*)::int from public.payments), 1,
  'Carla sieht die Zahlungsliste ihrer Gruppe');
select is((select count(*)::int from public.reservations), 1,
  'Carla sieht ihre Reservierung auf Annas Liste (Bens Liste kennt sie nicht ohne Link)');
select is((select count(*)::int from public.messages
           where conversation_id = '80000000-0000-4000-8000-000000000001'), 1,
  'Carla liest den Geschenkgruppen-Chat');

select lives_ok(
  $$ insert into public.gift_groups (recipient_profile_id, organizer_profile_id, title)
     values (pg_temp.pid('david'), pg_temp.pid('carla'), 'Für David') $$,
  'Carla kann eine Gruppe für ihren Freund David starten');
select is((select count(*)::int from public.group_members gm
           join public.gift_groups g on g.id = gm.group_id
           where g.title = 'Für David' and gm.role = 'organizer'), 1,
  'Die Starterin wird automatisch Organisatorin der neuen Gruppe');

select throws_ok(
  $$ update public.gift_groups set target_cents = 1 where id = '90000000-0000-4000-8000-000000000001' $$,
  '42501', null,
  'Zielbetrag setzt nur das Backend, nicht die App');

select throws_ok(
  $$ insert into public.payments (group_id, member_id, amount_cents)
     select group_id, id, 100 from public.group_members
     where group_id = '90000000-0000-4000-8000-000000000001' limit 1 $$,
  '42501', null,
  'Zahlungen schreibt nur das Backend (Stripe-Webhook)');

-- ---------------------------------------------------------------------------
-- David, Eva
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000003');
select is((select count(*)::int from public.gift_groups), 2,
  'David sieht beide Gruppen, in denen er Mitglied ist');

select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select is((select count(*)::int from public.gift_groups), 0,
  'Eva als Unbeteiligte sieht keine Gruppe');
select is((select count(*)::int from public.payments), 0,
  'Eva sieht keine Zahlungen');

-- ---------------------------------------------------------------------------
-- Datenbank-Garantie: Empfängerseite kann nicht Mitglied werden (auch nicht per Backend)
-- ---------------------------------------------------------------------------
select pg_temp.logout();
select throws_ok(
  $$ insert into public.group_members (group_id, profile_id)
     values ('90000000-0000-4000-8000-000000000001', pg_temp.pid('anna')) $$,
  '23514', null,
  'Die Empfängerin selbst kann nicht Mitglied ihrer Gruppe werden');
select throws_ok(
  $$ insert into public.group_members (group_id, profile_id)
     values ('90000000-0000-4000-8000-000000000002', pg_temp.pid('anna')) $$,
  '23514', null,
  'Die Mutter kann nicht Mitglied der Gruppe für ihr Kind werden');

-- ---------------------------------------------------------------------------
-- Kinderliste ohne Überraschung: Eltern dürfen Reservierungen sehen
-- ---------------------------------------------------------------------------
update public.wishlists set surprise_mode = false where id = 'e0000000-0000-4000-8000-000000000001';
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((select count(*)::int from public.reservations), 1,
  'Mit abgeschalteter Überraschung sieht Anna die Reservierung auf Bens Liste – aber nie auf ihrer eigenen');

select * from finish();
rollback;
