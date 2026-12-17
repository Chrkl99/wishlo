-- Steckbrief für Profile ohne App: Vorschläge aus Wünschen von Leuten mit gleichen Eigenschaften.
begin;
create extension if not exists pgtap with schema extensions;
select plan(30);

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
-- ---------------------------------------------------------------------------
-- Steckbrief speichern
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
insert into ids (k, id) select 'mama', (public.create_contact_profile('Mama')).id;

select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000006', pg_temp.id('mama')) ->> 'verdict',
  'needs_traits', 'ohne Steckbrief: keine Einschätzung aus Likes, sondern Hinweis auf den Fragebogen');
select is((select count(*)::int from public.get_feed(pg_temp.pid('anna'), 'friends', 10, '{}', pg_temp.id('mama'))
           where friend_activity = 'suggested'), 0, 'ohne Steckbrief keine Vorschläge im Feed');

select throws_ok(format('select public.set_profile_traits(%L, %L)', pg_temp.id('mama'), '{age:30_49,foo:bar}'),
  '22023', null, 'nur bekannte Antworten');
select throws_ok(format('select public.set_profile_traits(%L, %L)', pg_temp.id('mama'), '{age:30_49,age:50_64}'),
  '22023', null, 'eine Antwort je Frage');
select throws_ok(format('select public.set_profile_traits(%L, %L)', pg_temp.id('mama'),
                        '{topic:cooking,topic:garden,topic:tech,topic:books}'),
  '22023', null, 'höchstens 3 Themen');
select throws_ok(format('select public.set_profile_traits(%L, %L)', 'b0000000-0000-4000-8000-0000000000b1',
                        '{age:30_49}'), '22023', null, 'kein Steckbrief für Kinder');

select is(public.set_profile_traits(pg_temp.id('mama'),
            '{age:30_49,leisure:cozy,style:classic,social:quiet,gift:personal,topic:cooking,topic:garden}'),
  '{age:30_49,gift:personal,leisure:cozy,social:quiet,style:classic,topic:cooking,topic:garden}'::text[],
  'Anna füllt den Steckbrief für Mama aus');
select is(public.get_profile_traits(pg_temp.id('mama')),
  '{age:30_49,gift:personal,leisure:cozy,social:quiet,style:classic,topic:cooking,topic:garden}'::text[],
  'und liest ihn wieder');
select lives_ok(format('select public.set_profile_traits(%L, %L)', pg_temp.id('mama'),
                       '{age:30_49,leisure:cozy,style:classic,social:quiet,gift:useful,topic:cooking}'),
  'Steckbrief ändern ersetzt die Antworten');
select is((select count(*)::int from public.profile_traits where profile_id = pg_temp.id('mama')), 6,
  'alte Antworten sind weg');
select throws_ok($$ insert into public.profile_traits (profile_id, trait)
                    select id, 'age:18_29' from public.profiles where handle = 'anna' $$,
  '42501', null, 'direkt schreiben ist nicht erlaubt');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
select throws_ok(format('select public.get_profile_traits(%L)', pg_temp.id('mama')),
  'WL404', null, 'andere lesen Mamas Steckbrief nicht');
select throws_ok(format('select public.set_profile_traits(%L, %L)', pg_temp.id('mama'), '{age:18_29}'),
  'WL404', null, 'und ändern ihn nicht');
select is((select count(*)::int from public.profile_traits where profile_id = pg_temp.id('mama')), 0,
  'Tabelle zeigt fremde Steckbriefe nicht');
select is((select count(*)::int from public.profile_traits), 6, 'Carla sieht nur ihren eigenen Steckbrief');
select throws_ok(format('select * from public.get_feed(%L, %L, 10, %L, %L)', pg_temp.pid('carla'), 'friends',
                        '{}', pg_temp.id('mama')), 'WL404', null, 'fremde Kontakte nicht im Feed wählbar');

-- ---------------------------------------------------------------------------
-- Vorschläge: Carla und David haben denselben Steckbrief wie Mama
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000006', pg_temp.id('mama')) ->> 'verdict',
  'no_match', 'nur eine passende Person wünscht es sich: noch keine Aussage (anonym erst ab 2)');
select is((select count(*)::int from public.get_feed(pg_temp.pid('anna'), 'friends', 10, '{}', pg_temp.id('mama'))
           where friend_activity = 'suggested'), 0, 'auch im Feed erst ab 2 Personen');

select pg_temp.logout();
insert into public.reactions (profile_id, product_id, video_id, type)
values (pg_temp.pid('carla'), 'c0000000-0000-4000-8000-000000000006', 'd0000000-0000-4000-8000-000000000006', 'wish'),
       (pg_temp.pid('eva'),   'c0000000-0000-4000-8000-000000000007', 'd0000000-0000-4000-8000-000000000007', 'wish'),
       (pg_temp.pid('david'), 'c0000000-0000-4000-8000-000000000007', 'd0000000-0000-4000-8000-000000000007', 'wish');

select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000006', pg_temp.id('mama')),
  jsonb_build_object('verdict', 'good', 'name', 'Mama',
                     'reasons', jsonb_build_array(jsonb_build_object('code', 'similar_people', 'count', 2))),
  'zwei Leute mit gleichem Steckbrief wünschen es sich: passt');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000007', pg_temp.id('mama')) ->> 'verdict',
  'no_match', 'Eva hat einen anderen Steckbrief und zählt nicht');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000001', pg_temp.id('mama')) ->> 'verdict',
  'no_match', 'Annas eigene Likes spielen für Mama keine Rolle');

select is((select array_agg(product_id::text || '|' || friend_activity || '|' || (friend_reason ->> 'code')
                            || '|' || (friend_reason ->> 'count'))
           from public.get_feed(pg_temp.pid('anna'), 'friends', 10, '{}', pg_temp.id('mama'))
           where friend_activity = 'suggested'),
  '{c0000000-0000-4000-8000-000000000006|suggested|similar_people|2}'::text[],
  'Entdecken mit Mama: Vorschlag aus den Wünschen von Leuten wie ihr');
select is((select friend_name from public.get_feed(pg_temp.pid('anna'), 'friends', 10, '{}', pg_temp.id('mama'))
           limit 1), 'Mama', 'mit ihrem Namen am Video');
select is((select count(*)::int from public.get_feed(pg_temp.pid('anna'), 'friends', 10, '{}', pg_temp.id('mama'))
           where friend_activity = 'liked'), 0, 'keine Likes für Mama');
select is((select count(*)::int from public.get_gift_suggestions(pg_temp.id('mama'), 12) g), 1,
  'Geschenkvorschläge für Mama ebenfalls aus dem Steckbrief');

-- Mamas eigene Wünsche erscheinen weiter
select lives_ok(format('select public.add_to_wishlist(%L, %L)',
                       (select id from public.get_wishlists(pg_temp.id('mama')) limit 1),
                       '{c0000000-0000-4000-8000-000000000006}'), 'Anna trägt das als Wunsch für Mama ein');
select is((select friend_activity from public.get_feed(pg_temp.pid('anna'), 'friends', 10, '{}', pg_temp.id('mama'))
           where product_id = 'c0000000-0000-4000-8000-000000000006'), 'wished',
  'jetzt als Wunsch von Mama, nicht mehr als Vorschlag');
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000006', pg_temp.id('mama')) ->> 'verdict',
  'wished', 'Einschätzung: wünscht sie sich');

-- Profile mit App bekommen weiter die Einschätzung aus Likes
select is(public.get_gift_fit('c0000000-0000-4000-8000-000000000006', pg_temp.pid('david')) ->> 'verdict',
  'wished', 'Freunde mit App: wie bisher');
select is((select count(*)::int from public.get_feed(pg_temp.pid('anna'), 'friends', 30) where friend_profile_id = pg_temp.id('mama')),
  0, 'ohne Auswahl bleibt der Tab bei Freunden');

select pg_temp.logout();
select * from finish();
rollback;
