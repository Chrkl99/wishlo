-- Rückfrage "Hat es gefallen?" nach Geschenkgruppen: erst 2 Wochen nach Abschluss bzw. Anlass.
begin;
create extension if not exists pgtap with schema extensions;
select plan(18);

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


create temp table ids (k text primary key, id uuid, t text);
grant all on ids to authenticated, anon, service_role;
create function pg_temp.id(p_k text) returns uuid language sql as $$ select id from ids where k = p_k $$;
create function pg_temp.tok(p_k text) returns text language sql as $$ select t from ids where k = p_k $$;
insert into ids (k, id) values ('g1', '90000000-0000-4000-8000-000000000001'),
                               ('g2', '90000000-0000-4000-8000-000000000002');

-- ---------------------------------------------------------------------------
-- Gruppe für Anna (Geburtstag 14.1.) wird ausgezahlt
-- ---------------------------------------------------------------------------
update public.gift_groups set status = 'paid_out', paid_out_at = now() where id = pg_temp.id('g1');
insert into ids (k, id) select 'fb1', id from public.gift_feedback where gift_group_id = pg_temp.id('g1');

select ok(pg_temp.id('fb1') is not null, 'nach der Auszahlung entsteht eine Rückfrage');
select is(extract(month from app.group_occasion_date(pg_temp.id('g1')))::int * 100
          + extract(day from app.group_occasion_date(pg_temp.id('g1')))::int, 114,
  'Anlass ohne Listendatum: Annas nächster Geburtstag');
select is((select due_at::date from public.gift_feedback where id = pg_temp.id('fb1')),
  greatest(current_date, app.group_occasion_date(pg_temp.id('g1'))) + 14,
  'fällig 2 Wochen nach dem Geburtstag');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna (Beschenkte)
select is(jsonb_array_length(public.get_gift_feedback_requests()), 0, 'Anna wird vorher nicht gefragt');
select is((select count(*)::int from public.gift_feedback), 0, 'und sieht die Rückfrage vorher auch nicht in der Tabelle');
select throws_ok(format('select public.answer_gift_feedback(%L, %L)', pg_temp.id('fb1'), '5'),
  'WL404', null, 'und kann sie nicht vorzeitig beantworten');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla (Organisatorin)
select is((select count(*)::int from public.gift_feedback where id = pg_temp.id('fb1')), 1,
  'die Organisatorin sieht, dass nachgefragt wird');
select is(jsonb_array_length(public.get_gift_feedback_requests()), 0, 'beantwortet sie aber nicht');

-- Zwei Wochen nach dem Anlass
select pg_temp.logout();
update public.gift_feedback set due_at = now() - interval '1 minute' where id = pg_temp.id('fb1');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((select r ->> 'giver_name' || '|' || (r ->> 'from_group') || '|' || (r ->> 'is_me')
           from jsonb_array_elements(public.get_gift_feedback_requests()) r),
  'Carla|true|true', 'jetzt: "Wie gefällt dir …? Gemeinsames Geschenk, organisiert von Carla"');
select lives_ok(format('select public.answer_gift_feedback(%L, %L, %L)', pg_temp.id('fb1'), '4', 'Läuft täglich'),
  'Anna bewertet');
select is((select satisfaction || '|' || comment from public.reactions where profile_id = pg_temp.pid('anna')
           and product_id = 'c0000000-0000-4000-8000-000000000001' and type = 'owned'), '4|Läuft täglich',
  'steht unter "Hab ich schon" mit 4 Sternen');

select pg_temp.logout();
update public.gift_groups set status = 'completed' where id = pg_temp.id('g1');
select is((select count(*)::int from public.gift_feedback where gift_group_id = pg_temp.id('g1')), 1,
  'Beleg hochladen fragt nicht ein zweites Mal');

-- ---------------------------------------------------------------------------
-- Gruppe für Ben mit Listendatum; Kind: Eltern antworten, ohne Kommentar
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
insert into ids (k, id)
select 'benlist', public.create_wishlist('b0000000-0000-4000-8000-0000000000b1', 'Einschulung', null, null,
                                         (current_date + 30)::date);
select pg_temp.logout();
insert into public.wishlist_items (wishlist_id, product_id)
values (pg_temp.id('benlist'), 'c0000000-0000-4000-8000-000000000005');
update public.gift_groups
set wishlist_item_id = (select id from public.wishlist_items where wishlist_id = pg_temp.id('benlist'))
where id = pg_temp.id('g2');

select is(app.group_occasion_date(pg_temp.id('g2')), current_date + 30, 'Anlass: Datum der Liste');
update public.wishlists set event_date = current_date - 10 where id = pg_temp.id('benlist');
select is(app.group_feedback_due(pg_temp.id('g2'))::date, current_date + 14,
  'Anlass schon vorbei: 2 Wochen nach Abschluss');
update public.wishlists set event_date = current_date + 30 where id = pg_temp.id('benlist');

update public.gift_groups set status = 'paid_out', paid_out_at = now() where id = pg_temp.id('g2');
select is((select due_at::date from public.gift_feedback where gift_group_id = pg_temp.id('g2')),
  current_date + 44, 'fällig 2 Wochen nach der Einschulung');
update public.gift_feedback set due_at = now() - interval '1 minute' where gift_group_id = pg_temp.id('g2');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((select r ->> 'recipient_name' from jsonb_array_elements(public.get_gift_feedback_requests()) r),
  'Ben', 'Anna wird für Ben gefragt');
select lives_ok(format('select public.answer_gift_feedback((select id from public.gift_feedback where gift_group_id = %L), %L, %L)',
                       pg_temp.id('g2'), '5', 'Super'), 'Anna bewertet für Ben');
select is((select satisfaction || '|' || coalesce(comment, '-') from public.reactions
           where profile_id = 'b0000000-0000-4000-8000-0000000000b1'
             and product_id = 'c0000000-0000-4000-8000-000000000005' and type = 'owned'), '5|-',
  'beim Kind nur Sterne, kein Kommentar');

select pg_temp.logout();
select * from finish();
rollback;
