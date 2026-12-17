-- Verschenkt -> "Hat es gefallen?" -> fließt in Empfehlungen ein.
begin;
create extension if not exists pgtap with schema extensions;
select plan(23);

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
create function pg_temp.traits(p uuid) returns void language sql as $$
  select public.set_profile_traits(p, '{age:30_49,leisure:cozy,style:classic,social:quiet,gift:useful}')::text
  where true;
$$;
create function pg_temp.give(p_for uuid, p_product uuid) returns uuid language plpgsql as $$
declare v uuid;
begin
  insert into public.earmarks (profile_id, product_id, for_profile_id)
  values (app.my_main_profile_id(), p_product, p_for) returning id into v;
  return public.mark_gift_given(v);
end $$;

-- ---------------------------------------------------------------------------
-- Profil ohne App: Pfleger beantwortet die Rückfrage
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
insert into ids (k, id) select 'opa', (public.create_contact_profile('Opa')).id;
select pg_temp.traits(pg_temp.id('opa'));
insert into ids (k, id) select 'fb_opa', pg_temp.give(pg_temp.id('opa'), 'c0000000-0000-4000-8000-000000000007');

select is((select count(*)::int from public.earmarks where for_profile_id = pg_temp.id('opa')), 0,
  'verschenkte Idee verschwindet aus den Ideen');
select ok(exists (select 1 from public.get_owned_products(pg_temp.id('opa'))
                  where product_id = 'c0000000-0000-4000-8000-000000000007'),
  'steht jetzt unter "Hat Opa schon"');
select is((select r ->> 'recipient_name' from jsonb_array_elements(public.get_gift_feedback_requests()) r
           where (r ->> 'id')::uuid = pg_temp.id('fb_opa')), 'Opa', 'Carla wird gefragt, wie es Opa gefallen hat');
select lives_ok(format('select public.answer_gift_feedback(%L, %L, %L)', pg_temp.id('fb_opa'), '1', 'Zu kompliziert'),
  'Carla: hat Opa nicht gefallen');
select is((select satisfaction || '|' || comment from public.reactions
           where profile_id = pg_temp.id('opa') and product_id = 'c0000000-0000-4000-8000-000000000007'
             and type = 'owned'), '1|Zu kompliziert', 'Bewertung landet bei Opa');
select is(jsonb_array_length(public.get_gift_feedback_requests()), 0, 'Rückfrage ist erledigt');
select throws_ok(format('select public.answer_gift_feedback(%L, %L)', pg_temp.id('fb_opa'), '5'),
  'WL404', null, 'nur einmal beantworten');

select pg_temp.login('a0000000-0000-4000-8000-000000000003');  -- David
insert into ids (k, id) select 'tante', (public.create_contact_profile('Tante')).id;
select pg_temp.traits(pg_temp.id('tante'));
insert into ids (k, id) select 'fb_tante', pg_temp.give(pg_temp.id('tante'), 'c0000000-0000-4000-8000-000000000007');
select throws_ok(format('select public.answer_gift_feedback(%L, %L)', pg_temp.id('fb_opa'), '5'),
  'WL404', null, 'fremde Rückfragen nicht beantworten');
select lives_ok(format('select public.answer_gift_feedback(%L, %L)', pg_temp.id('fb_tante'), '2'),
  'David: hat Tante auch nicht gefallen');
insert into ids (k, id) select 'fb_tante2', pg_temp.give(pg_temp.id('tante'), 'c0000000-0000-4000-8000-000000000013');
select lives_ok(format('select public.answer_gift_feedback(%L, %L)', pg_temp.id('fb_tante2'), '5'),
  'David: das andere Geschenk kam super an');

-- ---------------------------------------------------------------------------
-- Fließt in die Empfehlung für Mama (gleicher Steckbrief) ein
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
insert into ids (k, id) select 'mama', (public.create_contact_profile('Mama')).id;
select pg_temp.traits(pg_temp.id('mama'));
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000007', pg_temp.id('mama')),
  jsonb_build_object('verdict', 'unlikely', 'name', 'Mama',
    'reasons', jsonb_build_array(jsonb_build_object('code', 'similar_people_unhappy', 'count', 2))),
  'zwei Leuten wie Mama hat es nicht gefallen: passt eher nicht, mit Grund');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000013', pg_temp.id('mama')) ->> 'verdict',
  'no_match', 'eine gute Erfahrung reicht noch nicht (anonym erst ab 2)');

select pg_temp.logout();
insert into public.reactions (profile_id, product_id, type)
values (pg_temp.pid('carla'), 'c0000000-0000-4000-8000-000000000013', 'wish');
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000013', pg_temp.id('mama')) -> 'reasons',
  jsonb_build_array(jsonb_build_object('code', 'similar_people', 'count', 2)),
  'gute Erfahrung + Wunsch: zwei Leute wie Mama');
select ok(exists (select 1 from public.get_feed(pg_temp.pid('anna'), 'friends', 10, '{}', pg_temp.id('mama'))
                  where product_id = 'c0000000-0000-4000-8000-000000000013' and friend_activity = 'suggested'),
  'und taucht in Entdecken für Mama auf');
select ok(not exists (select 1 from public.get_feed(pg_temp.pid('anna'), 'friends', 10, '{}', pg_temp.id('mama'))
                      where product_id = 'c0000000-0000-4000-8000-000000000007'),
  'was Leuten wie Mama nicht gefallen hat, wird nicht vorgeschlagen');

-- ---------------------------------------------------------------------------
-- Beschenkte mit App werden selbst gefragt
-- ---------------------------------------------------------------------------
insert into ids (k, id) select 'fb_carla', pg_temp.give(pg_temp.pid('carla'), 'c0000000-0000-4000-8000-000000000008');
select is(jsonb_array_length(public.get_gift_feedback_requests()), 0, 'Anna fragt nicht für Carla');
select throws_ok(format('select public.answer_gift_feedback(%L, %L)', pg_temp.id('fb_carla'), '5'),
  'WL404', null, 'und kann nicht für sie antworten');
insert into public.earmarks (profile_id, product_id, for_label)
values (pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000008', 'Nachbarin');
select throws_ok(format('select public.mark_gift_given(%L)',
                        (select id from public.earmarks where for_label = 'Nachbarin')),
  'WL404', null, 'Ideen ohne Profil lassen sich nicht abfragen');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
select is((select r ->> 'giver_name' || '|' || (r ->> 'is_me') from jsonb_array_elements(public.get_gift_feedback_requests()) r),
  'Anna|true', 'Carla wird gefragt, wie ihr Annas Geschenk gefällt');
select ok(not exists (select 1 from public.reactions where profile_id = pg_temp.pid('carla')
                      and product_id = 'c0000000-0000-4000-8000-000000000008'),
  'vor der Antwort steht nichts in ihrem Profil');
select lives_ok(format('select public.answer_gift_feedback(%L, %L, %L)', pg_temp.id('fb_carla'), '5', 'Liebe es!'),
  'Carla: gefällt mir sehr');
select is((select satisfaction || '|' || comment from public.reactions where profile_id = pg_temp.pid('carla')
           and product_id = 'c0000000-0000-4000-8000-000000000008' and type = 'owned'), '5|Liebe es!',
  'jetzt unter "Hab ich schon" mit 5 Sternen');

select pg_temp.login('a0000000-0000-4000-8000-000000000003');  -- David
select is((select count(*)::int from public.gift_feedback where id = pg_temp.id('fb_carla')), 0,
  'Unbeteiligte sehen die Rückfrage nicht');

select pg_temp.logout();
select * from finish();
rollback;
