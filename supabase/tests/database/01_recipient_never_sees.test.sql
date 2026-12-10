-- Regel 2: Der Beschenkte sieht nie, was für ihn geplant wird.
-- Gilt für Geschenkgruppen, Mitglieder, Zahlungen, Reservierungen und den Gruppenchat.
-- Eltern gehören NICHT zur Empfängerseite: Ist ihr Kind Empfänger, sehen sie
-- Gruppen und Reservierungen, um zu koordinieren, wer was kauft.
begin;
create extension if not exists pgtap with schema extensions;
select plan(30);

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
create function pg_temp.gift_chat() returns table(id uuid) language sql security definer as $$
  select c.id from public.conversations c where c.gift_group_id = '90000000-0000-4000-8000-000000000001'
$$;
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
-- Anna: Empfängerin von Gruppe 1, Mutter des Empfängers Ben (Gruppe 2)
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');

select is((select count(*)::int from public.gift_groups where id = '90000000-0000-4000-8000-000000000001'), 0,
  'Anna sieht die Geschenkgruppe für sich selbst nicht');
select is((select count(*)::int from public.group_members where group_id = '90000000-0000-4000-8000-000000000001'), 0,
  'Anna sieht die Mitglieder ihrer eigenen Gruppe nicht');
select is((select count(*)::int from public.payments where group_id = '90000000-0000-4000-8000-000000000001'), 0,
  'Anna sieht die Zahlungen für ihr eigenes Geschenk nicht');
select is((select count(*)::int from public.reservations r
           join public.wishlist_items wi on wi.id = r.wishlist_item_id
           join public.wishlists w on w.id = wi.wishlist_id
           where w.profile_id = pg_temp.pid('anna')), 0,
  'Anna sieht keine Reservierungen auf ihrer eigenen Liste');
select is((select count(*)::int from public.conversations where type = 'gift_group'), 0,
  'Anna sieht den Chat der Gruppe für sie nicht');
select is((select count(*)::int from public.messages
           where conversation_id = (select app_gc.id from pg_temp.gift_chat() app_gc)), 0,
  'Anna sieht keine Nachrichten aus dem Chat der Gruppe für sie');
select is((select count(*)::int from public.conversations where type = 'direct'), 1,
  'Anna sieht ihren normalen Einzelchat weiterhin');

-- Als Mutter koordiniert sie die Geschenke für Ben
select is((select count(*)::int from public.gift_groups where id = '90000000-0000-4000-8000-000000000002'), 1,
  'Anna sieht als Mutter die Geschenkgruppe für Ben');
select is((select count(*)::int from public.group_members where group_id = '90000000-0000-4000-8000-000000000002'), 2,
  'Anna sieht, wer in Bens Gruppe mitmacht');
select is((select count(*)::int from public.reservations r
           join public.wishlist_items wi on wi.id = r.wishlist_item_id
           where wi.wishlist_id = 'e0000000-0000-4000-8000-000000000001'), 1,
  'Anna sieht, wer was von Bens Liste kaufen will');
select is((select guest_name from public.reservations r
           join public.wishlist_items wi on wi.id = r.wishlist_item_id
           where wi.wishlist_id = 'e0000000-0000-4000-8000-000000000001'), 'Oma Gerda',
  'Anna sieht auch den Namen der Reservierenden');
select lives_ok(
  $$ select public.start_gift_group('b0000000-0000-4000-8000-0000000000b1', p_title => 'Fahrrad für Ben',
                                    p_gift_cents => 19900) $$,
  'Eltern können selbst eine Gruppe für ihr Kind starten');
select lives_ok(
  $$ insert into public.reservations (wishlist_item_id, reserved_by_profile_id)
     select wi.id, pg_temp.pid('anna') from public.wishlist_items wi
     where wi.wishlist_id = 'e0000000-0000-4000-8000-000000000001'
       and wi.product_id = 'c0000000-0000-4000-8000-000000000005' $$,
  'Eltern können einen Eintrag auf der Kinderliste selbst reservieren');

select throws_ok(
  $$ select public.start_gift_group(pg_temp.pid('anna'), p_gift_cents => 1000) $$,
  '42501', null,
  'Niemand kann eine Gruppe für sich selbst starten');
select throws_ok(
  $$ insert into public.gift_groups (recipient_profile_id, organizer_profile_id)
     values (pg_temp.pid('david'), pg_temp.pid('carla')) $$,
  '42501', null,
  'Gruppen entstehen nur über die Funktion, nie direkt aus der App');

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
           where conversation_id = (select app_gc.id from pg_temp.gift_chat() app_gc)), 1,
  'Carla liest den Geschenkgruppen-Chat');

select lives_ok(
  $$ select public.start_gift_group(pg_temp.pid('david'), p_title => 'Für David', p_gift_cents => 5000) $$,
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
-- Datenbank-Garantie: Der beschenkte Erwachsene kann nicht Mitglied werden (auch nicht per Backend)
-- ---------------------------------------------------------------------------
select pg_temp.logout();
select throws_ok(
  $$ insert into public.group_members (group_id, profile_id)
     values ('90000000-0000-4000-8000-000000000001', pg_temp.pid('anna')) $$,
  '23514', null,
  'Die Empfängerin selbst kann nicht Mitglied ihrer Gruppe werden');
select lives_ok(
  $$ insert into public.group_members (group_id, profile_id)
     values ('90000000-0000-4000-8000-000000000002', pg_temp.pid('anna')) $$,
  'Die Mutter kann Mitglied der Gruppe für ihr Kind werden');

-- ---------------------------------------------------------------------------
-- Überraschung ist keine Einstellung: Kinderlisten bleiben für Eltern sichtbar,
-- auch wenn jemand das Feld setzen will
-- ---------------------------------------------------------------------------
update public.wishlists set surprise_mode = true where id = 'e0000000-0000-4000-8000-000000000001';
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((select count(*)::int from public.reservations r
           where r.wishlist_id = 'e0000000-0000-4000-8000-000000000001' and r.guest_name = 'Oma Gerda'), 1,
  'Eltern sehen Reservierungen auf Bens Liste immer');

select * from finish();
rollback;
