-- Likes sind privat; Freunde sehen nur den Geschmack ("Mag schon 2 Sachen aus Küche").
begin;
create extension if not exists pgtap with schema extensions;
select plan(12);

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

create function pg_temp.friend_feed() returns table (activity text, code text, category text, cnt int)
language sql as $$
  select f.friend_activity, f.friend_reason ->> 'code', f.friend_reason ->> 'category',
         (f.friend_reason ->> 'count')::int
  from public.get_feed(pg_temp.pid('carla'), 'friends', 30, '{}', pg_temp.pid('anna'), null, 'might_like') f
$$;
create function pg_temp.all_friends() returns table (activity text, name text)
language sql as $$
  select f.friend_activity, f.friend_name
  from public.get_feed(pg_temp.pid('carla'), 'friends', 30, '{}', null, null, null) f
$$;

-- Carla (befreundet mit Anna)
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select is((select count(*)::int from public.reactions where profile_id = pg_temp.pid('anna') and type = 'like'), 0,
  'Annas Likes sieht Carla nicht');
select ok((select count(*) from public.reactions where profile_id = pg_temp.pid('anna') and type = 'wish') > 0,
  'Annas Wünsche sieht Carla weiterhin');
select is((select count(*)::int from public.reactions where profile_id = pg_temp.pid('carla') and type = 'like'), 1,
  'die eigenen Likes sieht Carla');
select is((select count(*)::int from pg_temp.friend_feed() where activity = 'liked'), 0,
  'kein "Anna gefällt das" im Freunde-Feed');
select is((select count(*)::int from pg_temp.all_friends() where activity = 'liked'), 0,
  'auch nicht bei "Alle"');
create temp table base as
  select count(*)::int as n from pg_temp.friend_feed() where code = 'similar_likes' and category = 'kitchen';
select is((select n from base), 0,
  'ein einzelnes Like pro Kategorie verrät noch keinen Geschmack');

-- Anna liked mehr aus der Küche
select pg_temp.logout();
insert into public.reactions (profile_id, product_id, type, video_id)
select pg_temp.pid('anna'), v.product_id, 'like', v.id
from public.videos v
where v.status = 'live' and v.category_slug = 'kitchen'
on conflict do nothing;

select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select ok((select count(*) from pg_temp.friend_feed() where code = 'similar_likes' and category = 'kitchen')
          > (select n from base),
  'Anna mag viel aus der Küche: "Könnte Anna gefallen"');
select ok((select min(cnt) from pg_temp.friend_feed() where code = 'similar_likes') >= 2,
  'mit Anzahl als Grund ("Mag schon 2 Sachen aus Küche")');
select is((select count(*)::int from pg_temp.friend_feed() where code = 'similar_likes' and activity <> 'suggested'), 0,
  'als Vorschlag, nicht als Like');
select is((select count(*)::int from public.reactions where profile_id = pg_temp.pid('anna') and type = 'like'), 0,
  'die einzelnen Likes bleiben trotzdem unsichtbar');

-- Schwelle kommt aus app_settings
select pg_temp.logout();
update public.app_settings set value = '{"min_likes": 50}' where key = 'friend_taste';
select pg_temp.login('a0000000-0000-4000-8000-000000000002');
select is((select count(*)::int from pg_temp.friend_feed() where code = 'similar_likes'), 0,
  'Schwelle aus app_settings.friend_taste');

-- Nicht befreundet: keine Likes
select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select is((select count(*)::int from public.reactions where profile_id = pg_temp.pid('anna') and type = 'like'), 0,
  'Fremde sehen Annas Likes nicht');

select * from finish();
rollback;
