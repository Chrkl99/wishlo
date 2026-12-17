-- Wunsch getrennt vom Like, Sterne mit Satz, Feed-Modi im Tab "Freunde",
-- Foto-Beiträge und Geschenkvorschläge.
begin;
create extension if not exists pgtap with schema extensions;
select plan(34);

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


-- ---------------------------------------------------------------------------
-- Wunsch getrennt vom Like
-- ---------------------------------------------------------------------------
create function pg_temp.types(p_profile uuid, p_product uuid) returns text[] language sql security definer as $$
  select coalesce(array_agg(type::text order by type::text), '{}') from public.reactions
  where profile_id = p_profile and product_id = p_product
$$;
create function pg_temp.on_default(p_profile uuid, p_product uuid) returns boolean language sql security definer as $$
  select exists (select 1 from public.wishlist_items wi join public.wishlists w on w.id = wi.wishlist_id
                 where w.profile_id = p_profile and w.kind = 'default' and wi.product_id = p_product)
$$;

select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
-- c09: noch keine Reaktion
insert into public.reactions (profile_id, product_id, type, video_id)
values (pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000009', 'like', 'd0000000-0000-4000-8000-000000000009');
select ok(not pg_temp.on_default(pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000009'),
  'Ein Like landet nicht mehr in der Wunschliste');
insert into public.reactions (profile_id, product_id, type, video_id)
values (pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000009', 'wish', 'd0000000-0000-4000-8000-000000000009');
select ok(pg_temp.on_default(pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000009'),
  '"Wünsch ich mir" landet in der Standard-Wunschliste');
select is(pg_temp.types(pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000009'), array['like', 'wish'],
  'Like und Wunsch gleichzeitig');

insert into public.reactions (profile_id, product_id, type, video_id)
values (pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000009', 'owned', 'd0000000-0000-4000-8000-000000000009');
select is(pg_temp.types(pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000009'), array['like', 'owned'],
  '"Hab ich schon" nimmt den Wunsch zurück, das Like bleibt');
select ok(not pg_temp.on_default(pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000009'),
  'und entfernt ihn aus der Wunschliste');

insert into public.reactions (profile_id, product_id, type, video_id)
values (pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000009', 'wish', 'd0000000-0000-4000-8000-000000000009');
select is(pg_temp.types(pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000009'), array['like', 'wish'],
  'Wunsch nimmt "Hab ich schon" zurück');

insert into public.reactions (profile_id, product_id, type, video_id)
values (pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000009', 'not_interested', 'd0000000-0000-4000-8000-000000000009');
select is(pg_temp.types(pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000009'), array['not_interested'],
  '"Nicht mein Ding" nimmt Like und Wunsch zurück');

insert into public.reactions (profile_id, product_id, type, video_id)
values (pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000013', 'owned', 'd0000000-0000-4000-8000-000000000013'),
       (pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000013', 'not_interested', 'd0000000-0000-4000-8000-000000000013');
select is(pg_temp.types(pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000013'), array['not_interested', 'owned'],
  '"Nicht mein Ding" lässt "Hab ich schon" stehen');
insert into public.reactions (profile_id, product_id, type, video_id)
values (pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000013', 'like', 'd0000000-0000-4000-8000-000000000013');
select is(pg_temp.types(pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000013'), array['like', 'owned'],
  'Like nimmt "nicht mein Ding" zurück');

-- Sichtbarkeit: Freunde sehen Wünsche, "nicht mein Ding" bleibt privat
select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
select is((select count(*)::int from public.reactions where profile_id = pg_temp.pid('anna') and type = 'wish'), 2,
  'Carla sieht Annas Wünsche');
select is((select count(*)::int from public.reactions where profile_id = pg_temp.pid('anna') and type = 'not_interested'), 0,
  '"Nicht mein Ding" bleibt privat');

-- ---------------------------------------------------------------------------
-- Feed: wished, Foto-Beiträge
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((select wished from public.get_feed(pg_temp.pid('anna'), 'for_you', 30)
           where video_id = 'd0000000-0000-4000-8000-000000000002'), true, 'wished im Feed');
select is((select liked from public.get_feed(pg_temp.pid('anna'), 'for_you', 30)
           where video_id = 'd0000000-0000-4000-8000-000000000002'), true, 'liked unabhängig davon');
select pg_temp.logout();
update public.videos set media_type = 'photos', image_count = 2, image_urls = array['https://img.example/1.jpg', 'https://img.example/2.jpg']
where id = 'd0000000-0000-4000-8000-000000000007';
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((select image_urls from public.get_feed(pg_temp.pid('anna'), 'for_you', 30)
           where video_id = 'd0000000-0000-4000-8000-000000000007'),
  array['https://img.example/1.jpg', 'https://img.example/2.jpg'], 'Foto-Beitrag liefert seine Bilder');
select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla (Eigentümerin)
select throws_ok($$ update public.videos set image_urls = array['https://evil.example/x.jpg']
                    where id = 'd0000000-0000-4000-8000-000000000007' $$,
  '42501', null, 'Bilder setzt nur das Backend');
select pg_temp.logout();
select throws_ok($$ update public.videos set media_type = 'photos', image_count = 1, image_urls = '{}', status = 'live'
                    where id = 'd0000000-0000-4000-8000-000000000008' $$,
  '23514', null, 'Live-Foto-Beitrag braucht Bilder');

-- ---------------------------------------------------------------------------
-- Tab "Freunde": Modi und Gründe
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla schaut auf Anna
select ok((select bool_and(friend_activity = 'wished')
           from public.get_feed(pg_temp.pid('carla'), 'friends', 30, '{}', pg_temp.pid('anna'), null, 'wishes')),
  'Modus "Wünsche": nur Wünsche');
select ok(exists (select 1 from public.get_feed(pg_temp.pid('carla'), 'friends', 30, '{}', pg_temp.pid('anna'), null, 'wishes')
                  where product_id = 'c0000000-0000-4000-8000-000000000001'),
  'Annas Espresso-Wunsch ist dabei');
select ok((select bool_and(friend_activity in ('liked', 'suggested'))
           from public.get_feed(pg_temp.pid('carla'), 'friends', 30, '{}', pg_temp.pid('anna'), null, 'might_like')),
  'Modus "Könnte gefallen": Likes und Vorschläge');
select ok(exists (select 1 from public.get_feed(pg_temp.pid('carla'), 'friends', 30, '{}', pg_temp.pid('anna'), null, 'might_like')
                  where friend_activity = 'suggested')
          and not exists (select 1 from public.get_feed(pg_temp.pid('carla'), 'friends', 30, '{}', pg_temp.pid('anna'), null, 'might_like')
                  where friend_reason ->> 'code' = 'similar_likes' and (friend_reason ->> 'count')::int < 2),
  'Vorschläge; "Mag schon … aus" erst ab 2 Likes (seit Likes privat sind)');
select ok(not exists (select 1 from public.get_feed(pg_temp.pid('carla'), 'friends', 30, '{}', pg_temp.pid('anna'), null, 'might_like')
                      where friend_activity = 'suggested'
                        and product_id in (select product_id from public.reactions where profile_id = pg_temp.pid('anna'))),
  'Vorschläge nur für Dinge, die Anna noch nicht gelikt, gewünscht oder schon hat');
select throws_ok($$ select * from public.get_feed(pg_temp.pid('carla'), 'friends', 30, '{}', pg_temp.pid('anna'), null, 'alles') $$,
  '22023', null, 'unbekannter Modus');

-- ---------------------------------------------------------------------------
-- Sterne, Satz und Bewertungen
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
select lives_ok($$ select public.rate_owned(pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000003', '4',
                                            '  Super bequem, nur etwas schwer.  ') $$,
  '4 Sterne mit Satz');
select is(public.get_product_page('c0000000-0000-4000-8000-000000000003', pg_temp.pid('anna')) ->> 'my_comment',
  'Super bequem, nur etwas schwer.', 'eigener Satz (getrimmt)');
select throws_ok($$ select public.rate_owned(pg_temp.pid('anna'), 'c0000000-0000-4000-8000-000000000003', '6') $$,
  '22023', null, 'höchstens 5 Sterne');
select throws_ok(format('select public.rate_owned(%L, %L, %L, %L)', pg_temp.pid('anna'),
                        'c0000000-0000-4000-8000-000000000003', '3', repeat('x', 281)),
  '22023', null, 'Satz höchstens 280 Zeichen');

select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla
select is(public.get_product_page('c0000000-0000-4000-8000-000000000003', pg_temp.pid('carla')) -> 'reviews' -> 0 ->> 'comment',
  'Super bequem, nur etwas schwer.', 'Freundin sieht Annas Bewertung mit Satz');
select is((public.get_product_page('c0000000-0000-4000-8000-000000000003', pg_temp.pid('carla')) -> 'reviews' -> 0 ->> 'is_friend')::boolean,
  true, 'als Freundin markiert');
select is((public.get_product_page('c0000000-0000-4000-8000-000000000003', pg_temp.pid('carla')) -> 'reviews' -> 0 ->> 'rating')::int,
  4, 'mit Sternen');
select pg_temp.login('a0000000-0000-4000-8000-000000000004');  -- Eva (nicht befreundet, Anna privat)
select is(jsonb_array_length(public.get_product_page('c0000000-0000-4000-8000-000000000003', pg_temp.pid('eva')) -> 'reviews'),
  0, 'Fremde sehen keine Bewertungen privater Profile');

-- ---------------------------------------------------------------------------
-- Geschenkvorschläge für eine Person
-- ---------------------------------------------------------------------------
select pg_temp.login('a0000000-0000-4000-8000-000000000002');  -- Carla für Anna
select ok(jsonb_array_length(public.get_gift_suggestions(pg_temp.pid('anna'))) > 0, 'Vorschläge für Anna');
select ok((select bool_and(s -> 'reasons' -> 0 ->> 'code' is not null)
           from jsonb_array_elements(public.get_gift_suggestions(pg_temp.pid('anna'))) s),
  'jeder Vorschlag mit Grund');
select throws_ok($$ select public.get_gift_suggestions(pg_temp.pid('carla')) $$, 'WL404', null, 'nicht für sich selbst');
select throws_ok($$ select public.get_gift_suggestions('b0000000-0000-4000-8000-0000000000b1') $$,
  'WL404', null, 'nicht für fremde Kinder');

select * from finish();
rollback;
