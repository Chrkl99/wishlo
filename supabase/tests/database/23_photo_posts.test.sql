-- Foto-Beiträge: anlegen, Bilder hochladen, abschließen, aufräumen.
begin;
create extension if not exists pgtap with schema extensions;
select plan(21);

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
-- Link-Prüfung wie von der Edge Function (Service-Rolle) geschrieben
create function pg_temp.check(p_handle text, p_url text, p_status text, p_price int default null,
                              p_title text default 'Kopfhörer X', p_gtin text default null)
returns void language sql security definer as $$
  insert into public.link_checks (profile_id, input_url, normalized_url, host, merchant, title, gtin,
                                  price_cents, currency, availability, status, error)
  values (pg_temp.pid(p_handle), p_url, split_part(p_url, '?', 1), split_part(split_part(p_url, '/', 3), '?', 1),
          split_part(split_part(p_url, '/', 3), '?', 1),
          case when p_status = 'ok' then p_title end, p_gtin, p_price,
          case when p_price is not null then 'EUR' end,
          case when p_status = 'ok' then 'in_stock' else 'unknown' end::public.link_availability,
          p_status::public.link_fetch_status, case when p_status <> 'ok' then 'not_readable' end)
$$;
create function pg_temp.upload(p_kind text, p_links text[], p_brand text default null, p_code text default null,
                               p_w int default 1080, p_h int default 1920, p_ms int default 30000)
returns uuid language sql as $$
  select public.begin_creator_upload(p_kind::public.video_kind, p_links, p_ms, p_w, p_h, p_brand, p_code,
                                     p_caption => 'Test')
$$;
create function pg_temp.links(p_video uuid) returns text language sql security definer as $$
  select string_agg(position || ':' || original_url || ':' || coalesce(price_cents::text, '-'), ' | ' order by position)
  from public.shop_links where video_id = p_video
$$;
create function pg_temp.video(p_video uuid) returns public.videos language sql security definer as $$
  select * from public.videos where id = p_video
$$;


create function pg_temp.service() returns void language plpgsql as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', json_build_object('role', 'service_role')::text, true);
  execute 'set local role service_role';
end $$;
create temp table ids (k text primary key, id uuid);
grant all on ids to authenticated, anon, service_role;
create function pg_temp.id(p_k text) returns uuid language sql as $$ select id from ids where k = p_k $$;
create function pg_temp.put_image(p_video uuid, p_n int) returns void language sql as $$
  insert into storage.objects (bucket_id, name) values ('post-images', p_video || '/' || p_n || '.jpg')
$$;

select pg_temp.check('eva', 'https://shop-b.example/p/123', 'ok', 4599);

select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna (kein Creator)
select throws_ok($$ select public.begin_photo_upload('wishlo', array['https://shop-b.example/p/123'], 2) $$,
  '42501', 'creators only', 'Fotos nur für Creator');

select pg_temp.login('a0000000-0000-4000-8000-000000000004');  -- Eva (Creator)
select throws_ok($$ select public.begin_photo_upload('wishlo', array['https://shop-b.example/p/123'], 0) $$,
  '22023', '1 to 10 images', 'mindestens ein Bild');
select throws_ok($$ select public.begin_photo_upload('wishlo', array['https://shop-b.example/p/123'], 11) $$,
  '22023', '1 to 10 images', 'höchstens 10 Bilder');
insert into ids select 'p', public.begin_photo_upload('wishlo', array['https://shop-b.example/p/123'], 2,
                                                       p_caption => 'Drei Ideen fürs Bad');
select is((select media_type || '|' || image_count || '|' || status::text || '|' || coalesce(duration_ms::text, '-')
           from pg_temp.video(pg_temp.id('p'))), 'photos|2|processing|-', 'Foto-Beitrag angelegt');
select is(pg_temp.links(pg_temp.id('p')), '1:https://shop-b.example/p/123:4599', 'Links wie beim Video');
select is(public.photo_upload_pending(pg_temp.id('p')), 2, 'wartet auf 2 Bilder');

-- Hochladen nur in den eigenen Ordner, höchstens image_count Dateien
select lives_ok(format('select pg_temp.put_image(%L, 1)', pg_temp.id('p')), 'Bild 1');
select lives_ok(format('select pg_temp.put_image(%L, 2)', pg_temp.id('p')), 'Bild 2');
select throws_ok(format('select pg_temp.put_image(%L, 3)', pg_temp.id('p')), '42501', null, 'nicht mehr als angekündigt');
select pg_temp.login('a0000000-0000-4000-8000-000000000001');  -- Anna
select throws_ok(format('select pg_temp.put_image(%L, 9)', pg_temp.id('p')), '42501', null, 'nicht in fremde Beiträge');
select throws_ok(format('select public.photo_upload_pending(%L)', pg_temp.id('p')), 'WL404', null, 'fremder Beitrag');
select throws_ok(format('select public.complete_photo_upload(%L, array[%L])', pg_temp.id('p'), 'x'),
  '42501', null, 'abschließen nur das Backend');

-- Abschluss (Service-Rolle)
select pg_temp.service();
select throws_ok(format('select public.complete_photo_upload(%L, array[%L])', pg_temp.id('p'), 'https://x/1.jpg'),
  '22023', 'images missing', 'alle Bilder nötig');
select lives_ok(format('select public.complete_photo_upload(%L, array[%L, %L])', pg_temp.id('p'),
                       'https://x/1.jpg', 'https://x/2.jpg'), 'Bilder übernommen');
select is(public.apply_moderation(pg_temp.id('p'), 'rules', 'ok', '{}'), 'review',
  'wie Videos: danach in die Prüfung durch das Team');
select pg_temp.logout();
update public.videos set status = 'live', published_at = now() where id = pg_temp.id('p');  -- freigegeben
select is((select thumbnail_url from public.videos where id = pg_temp.id('p')), 'https://x/1.jpg', 'erstes Bild als Vorschau');
select pg_temp.login('a0000000-0000-4000-8000-000000000001');
select is((select image_urls from public.get_feed(pg_temp.pid('anna'), 'for_you', 30) where video_id = pg_temp.id('p')),
  array['https://x/1.jpg', 'https://x/2.jpg'], 'im Feed mit Bildern');

select pg_temp.login('a0000000-0000-4000-8000-000000000004');
select throws_ok(format('select public.photo_upload_pending(%L)', pg_temp.id('p')), 'WL409', null, 'schon abgeschlossen');
select throws_ok(format('select pg_temp.put_image(%L, 3)', pg_temp.id('p')), '42501', null, 'danach keine Bilder mehr');
select throws_ok(format('update public.videos set image_urls = array[%L] where id = %L', 'https://evil/x.jpg', pg_temp.id('p')),
  '42501', null, 'Bild-URLs nicht direkt änderbar');

-- Löschen räumt die Bilder auf
select pg_temp.logout();
delete from public.videos where id = pg_temp.id('p');
select is((select count(*)::int from public.media_cleanup where bucket = 'post-images'), 2, 'Bilder zum Löschen vorgemerkt');

select * from finish();
rollback;
