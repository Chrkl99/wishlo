-- =============================================================================
-- Testdaten für die lokale Entwicklung (supabase db reset)
-- Login für alle: Passwort "wishlo-dev-123"
--
--   Anna  (@anna)   – Mutter von Ben (Kinderprofil), hat Geburtstag -> Gruppe für sie
--   Carla (@carla)  – Freundin von Anna, Organisatorin der Gruppe für Anna
--   David (@david)  – Freund von Anna und Carla, Mitglied der Gruppe
--   Eva   (@eva)    – öffentliche Creatorin, mit niemandem befreundet
--   Moderation (admin@example.com) – Admin für die Melde-Warteschlange (web/admin)
--
-- Die pgTAP-Tests in supabase/tests bauen auf diesen Daten auf.
-- =============================================================================

-- ---------------------------------------------------------------------------
-- Konten (Trigger legt accounts + Hauptprofil + Standard-Wunschliste an)
-- ---------------------------------------------------------------------------
insert into auth.users (
  instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
  raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
  confirmation_token, email_change, email_change_token_new, recovery_token
)
select
  '00000000-0000-0000-0000-000000000000', u.id, 'authenticated', 'authenticated', u.email,
  extensions.crypt('wishlo-dev-123', extensions.gen_salt('bf')), now(),
  '{"provider":"email","providers":["email"]}'::jsonb,
  jsonb_build_object('name', u.name, 'handle', u.handle),
  now(), now(), '', '', '', ''
from (values
  ('a0000000-0000-4000-8000-000000000001'::uuid, 'anna@example.com',  'Anna',  'anna'),
  ('a0000000-0000-4000-8000-000000000002'::uuid, 'carla@example.com', 'Carla', 'carla'),
  ('a0000000-0000-4000-8000-000000000003'::uuid, 'david@example.com', 'David', 'david'),
  ('a0000000-0000-4000-8000-000000000004'::uuid, 'eva@example.com',   'Eva',   'eva'),
  ('a0000000-0000-4000-8000-0000000000ad'::uuid, 'admin@example.com', 'Moderation', 'wishlo_team')
) as u(id, email, name, handle);

insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
select gen_random_uuid(), u.id, u.id::text,
       jsonb_build_object('sub', u.id::text, 'email', u.email, 'email_verified', true),
       'email', now(), now(), now()
from auth.users u
where u.id::text like 'a0000000-0000-4000-8000-%';

-- Profile ergänzen
update public.profiles set birth_day = 14, birth_month = 1, birth_year = 1990, bio = 'Liebt Kaffee und Bücher.'
 where handle = 'anna';
update public.profiles set birth_day = 3, birth_month = 6 where handle = 'carla';
update public.profiles set birth_day = 22, birth_month = 9, birth_year = 1988 where handle = 'david';
update public.profiles set visibility = 'public', bio = 'Ich zeige euch Geschenkideen unter 50 €.' where handle = 'eva';
update public.profiles set onboarded_at = now() where type = 'main';
update public.profiles set avatar_preset = 'fox' where handle = 'anna';

-- Kinderprofil Ben (verwaltet von Anna)
insert into public.profiles (id, account_id, type, name, birth_day, birth_month, birth_year, visibility, avatar_preset)
values ('b0000000-0000-4000-8000-0000000000b1', 'a0000000-0000-4000-8000-000000000001',
        'child', 'Ben', 5, 3, 2019, 'link', 'rocket');

insert into public.profile_interests (profile_id, category_slug)
select p.id, c from public.profiles p, unnest(array['books', 'kitchen', 'outdoor']) c where p.handle = 'anna'
union all
select 'b0000000-0000-4000-8000-0000000000b1'::uuid, c from unnest(array['toys', 'games', 'outdoor']) c;

insert into public.profile_details (profile_id, clothing_size, shoe_size, favorite_colors, dislikes)
select id, 'M', '39', array['blau', 'grün'], array['Duftkerzen'] from public.profiles where handle = 'anna';

insert into public.profile_addresses (profile_id, recipient, street, postal_code, city)
select id, 'Anna Beispiel', 'Musterstraße 1', '10115', 'Berlin' from public.profiles where handle = 'anna';

-- ---------------------------------------------------------------------------
-- Freundschaften
-- ---------------------------------------------------------------------------
insert into public.friendships (profile_a, profile_b, status)
select a.id, b.id, s::public.friendship_status
from (values ('carla', 'anna', 'accepted'), ('david', 'anna', 'accepted'),
             ('carla', 'david', 'accepted'), ('david', 'eva', 'pending')) f(x, y, s)
join public.profiles a on a.handle = f.x
join public.profiles b on b.handle = f.y;

insert into public.follows (follower_id, creator_id)
select a.id, b.id from public.profiles a, public.profiles b
where a.handle in ('anna', 'carla') and b.handle = 'eva';

-- ---------------------------------------------------------------------------
-- Produkte, Angebote, Videos
-- ---------------------------------------------------------------------------
insert into public.products (id, title, brand, gtin, category_slug, age_group) values
  ('c0000000-0000-4000-8000-000000000001', 'Siebträger-Espressomaschine', 'Barista Co.', '4000000000013', 'kitchen', null),
  ('c0000000-0000-4000-8000-000000000002', 'E-Reader mit Leselicht',      'Pageturn',    '4000000000020', 'books',   null),
  ('c0000000-0000-4000-8000-000000000003', 'Wanderrucksack 30 l',          'Trailhead',   '4000000000037', 'outdoor', null),
  ('c0000000-0000-4000-8000-000000000004', 'Klemmbaustein-Feuerwehr',      'Bauklotz',    '4000000000044', 'toys',    'age_6_9'),
  ('c0000000-0000-4000-8000-000000000005', 'Kinder-Fernglas',              'Entdecker',   '4000000000051', 'outdoor', 'age_6_9');

-- Shop-Preise der Seed-Videos (werden unten zu shop_links der Videos)
create temp table seed_offers (product_id uuid, merchant text, price_cents int, shipping_cents int,
                               delivery_time text, url text, affiliate_url text);
insert into seed_offers (product_id, merchant, price_cents, shipping_cents, delivery_time, url, affiliate_url) values
  ('c0000000-0000-4000-8000-000000000001', 'Shop Nord',  12999,   0, '1–2 Tage', 'https://example.com/a1', 'https://example.com/aff/a1'),
  ('c0000000-0000-4000-8000-000000000001', 'Shop Süd',   12499, 495, '3–5 Tage', 'https://example.com/a2', 'https://example.com/aff/a2'),
  ('c0000000-0000-4000-8000-000000000002', 'Shop Nord',   9999,   0, '1–2 Tage', 'https://example.com/b1', 'https://example.com/aff/b1'),
  ('c0000000-0000-4000-8000-000000000003', 'Outdoorhaus', 7990, 390, '2–3 Tage', 'https://example.com/c1', 'https://example.com/aff/c1'),
  ('c0000000-0000-4000-8000-000000000004', 'Spielwelt',   2999,   0, '1–2 Tage', 'https://example.com/d1', 'https://example.com/aff/d1'),
  ('c0000000-0000-4000-8000-000000000005', 'Spielwelt',   1999, 299, '1–2 Tage', 'https://example.com/e1', 'https://example.com/aff/e1');

insert into public.videos (id, creator_profile_id, product_id, playback_id, duration_ms, caption, category_slug,
                           occasions, age_groups, price_range, tags, is_ad, status, published_at)
select v.id::uuid, p.id, v.product_id::uuid, v.playback, v.dur, v.caption, v.cat,
       v.occ::public.occasion[], v.ages::public.age_group[], v.pr::public.price_range, v.tags, v.ad,
       v.st::public.video_status, case when v.st = 'live' then now() end
from (values
  ('d0000000-0000-4000-8000-000000000001', 'eva',   'c0000000-0000-4000-8000-000000000001', 'mock-playback-1', 42000,
   'Perfekter Espresso zu Hause', 'kitchen', '{birthday,christmas}', '{}', 'r100_250', array['kaffee'], false, 'live'),
  ('d0000000-0000-4000-8000-000000000002', 'eva',   'c0000000-0000-4000-8000-000000000002', 'mock-playback-2', 30000,
   'Für Leseratten', 'books', '{birthday}', '{}', 'r50_100', array['lesen'], true, 'live'),
  ('d0000000-0000-4000-8000-000000000003', 'carla', 'c0000000-0000-4000-8000-000000000003', 'mock-playback-3', 55000,
   'Mein Lieblingsrucksack', 'outdoor', '{any}', '{}', 'r50_100', array['wandern'], false, 'live'),
  ('d0000000-0000-4000-8000-000000000004', 'eva',   'c0000000-0000-4000-8000-000000000004', 'mock-playback-4', 25000,
   'Feuerwehr zum Selberbauen', 'toys', '{birthday,christmas}', '{age_6_9}', 'r25_50', array['bauen'], false, 'live'),
  ('d0000000-0000-4000-8000-000000000005', 'eva',   'c0000000-0000-4000-8000-000000000005', 'mock-playback-5', 20000,
   'Kleine Entdecker', 'outdoor', '{birthday}', '{age_6_9}', 'lt_25', array['natur'], false, 'review')
) v(id, handle, product_id, playback, dur, caption, cat, occ, ages, pr, tags, ad, st)
join public.profiles p on p.handle = v.handle;

-- Weitere Feed-Inhalte (Meilenstein 3). playback_id "mock-…" = Testvideo bis Mux steht.
insert into public.products (id, title, brand, gtin, category_slug, age_group) values
  ('c0000000-0000-4000-8000-000000000006', 'Kabellose Kopfhörer',        'Klangwerk',  '4000000000068', 'music',   null),
  ('c0000000-0000-4000-8000-000000000007', 'Smarte Leselampe',            'Lumo',       '4000000000075', 'home',    null),
  ('c0000000-0000-4000-8000-000000000008', 'Kartenspiel für Gruppen',     'Spielrunde', '4000000000082', 'games',   null),
  ('c0000000-0000-4000-8000-000000000009', 'Yogamatte aus Kork',          'Ruhepol',    '4000000000099', 'sports',  null),
  ('c0000000-0000-4000-8000-000000000010', 'Mini-Waffeleisen',            'Frühstück',  '4000000000105', 'kitchen', null),
  ('c0000000-0000-4000-8000-000000000011', 'Holz-Stapelturm',             'Kleinholz',  '4000000000112', 'toys',    'age_3_5'),
  ('c0000000-0000-4000-8000-000000000012', 'Detektiv-Set',                'Spürnase',   '4000000000129', 'games',   'age_6_9'),
  ('c0000000-0000-4000-8000-000000000013', 'Bausatz Roboterarm',          'Tüftler',    '4000000000136', 'tech',    'age_10_13'),
  ('c0000000-0000-4000-8000-000000000014', 'Sofortbildkamera',            'Moment',     '4000000000143', 'tech',    null);

insert into seed_offers (product_id, merchant, price_cents, shipping_cents, delivery_time, url, affiliate_url) values
  ('c0000000-0000-4000-8000-000000000006', 'Shop Nord',   7999,   0, '1–2 Tage', 'https://example.com/f1', 'https://example.com/aff/f1'),
  ('c0000000-0000-4000-8000-000000000007', 'Wohnwerk',    3499, 495, '2–4 Tage', 'https://example.com/g1', 'https://example.com/aff/g1'),
  ('c0000000-0000-4000-8000-000000000008', 'Spielwelt',   1499, 299, '1–2 Tage', 'https://example.com/h1', 'https://example.com/aff/h1'),
  ('c0000000-0000-4000-8000-000000000009', 'Sportlager',  4490,   0, '2–3 Tage', 'https://example.com/i1', 'https://example.com/aff/i1'),
  ('c0000000-0000-4000-8000-000000000010', 'Shop Süd',    2799, 395, '3–5 Tage', 'https://example.com/j1', 'https://example.com/aff/j1'),
  ('c0000000-0000-4000-8000-000000000011', 'Spielwelt',   2299,   0, '1–2 Tage', 'https://example.com/k1', 'https://example.com/aff/k1'),
  ('c0000000-0000-4000-8000-000000000012', 'Spielwelt',   1899, 299, '1–2 Tage', 'https://example.com/l1', 'https://example.com/aff/l1'),
  ('c0000000-0000-4000-8000-000000000013', 'Technikhaus', 5999,   0, '2–3 Tage', 'https://example.com/m1', 'https://example.com/aff/m1'),
  ('c0000000-0000-4000-8000-000000000014', 'Technikhaus', 8999,   0, '1–2 Tage', 'https://example.com/n1', 'https://example.com/aff/n1');

insert into public.videos (id, creator_profile_id, product_id, playback_id, duration_ms, caption, category_slug,
                           occasions, age_groups, price_range, tags, is_ad, status, published_at)
select v.id::uuid, p.id, v.product_id::uuid, v.playback, v.dur, v.caption, v.cat,
       v.occ::public.occasion[], v.ages::public.age_group[], v.pr::public.price_range, v.tags, v.ad,
       'live', now() - (v.days || ' days')::interval
from (values
  ('d0000000-0000-4000-8000-000000000006', 'eva',   'c0000000-0000-4000-8000-000000000006', 'mock-playback-6', 35000,
   'Ruhe im Zug', 'music', '{birthday,christmas}', '{age_14_17}', 'r50_100', array['musik'], false, 1),
  ('d0000000-0000-4000-8000-000000000007', 'carla', 'c0000000-0000-4000-8000-000000000007', 'mock-playback-7', 28000,
   'Gemütliche Leseecke', 'home', '{any}', '{}', 'r25_50', array['wohnen'], false, 2),
  ('d0000000-0000-4000-8000-000000000008', 'david', 'c0000000-0000-4000-8000-000000000008', 'mock-playback-8', 40000,
   'Spieleabend gerettet', 'games', '{birthday}', '{age_10_13,age_14_17}', 'lt_25', array['spieleabend'], false, 3),
  ('d0000000-0000-4000-8000-000000000009', 'eva',   'c0000000-0000-4000-8000-000000000009', 'mock-playback-9', 33000,
   'Morgenroutine', 'sports', '{any}', '{}', 'r25_50', array['yoga'], true, 4),
  ('d0000000-0000-4000-8000-000000000010', 'eva',   'c0000000-0000-4000-8000-000000000010', 'mock-playback-10', 22000,
   'Sonntagsfrühstück', 'kitchen', '{christmas}', '{}', 'r25_50', array['frühstück'], false, 6),
  ('d0000000-0000-4000-8000-000000000011', 'eva',   'c0000000-0000-4000-8000-000000000011', 'mock-playback-11', 18000,
   'Erstes Stapeln', 'toys', '{birthday}', '{age_3_5}', 'lt_25', array['kleinkind'], false, 2),
  ('d0000000-0000-4000-8000-000000000012', 'carla', 'c0000000-0000-4000-8000-000000000012', 'mock-playback-12', 26000,
   'Fall gelöst!', 'games', '{birthday,christmas}', '{age_6_9}', 'lt_25', array['rätsel'], false, 1),
  ('d0000000-0000-4000-8000-000000000013', 'eva',   'c0000000-0000-4000-8000-000000000013', 'mock-playback-13', 47000,
   'Selbst gebaut', 'tech', '{christmas}', '{age_10_13}', 'r50_100', array['basteln'], false, 5),
  ('d0000000-0000-4000-8000-000000000014', 'david', 'c0000000-0000-4000-8000-000000000014', 'mock-playback-14', 31000,
   'Erinnerungen zum Anfassen', 'tech', '{birthday,wedding}', '{}', 'r50_100', array['foto'], false, 0)
) v(id, handle, product_id, playback, dur, caption, cat, occ, ages, pr, tags, ad, days)
join public.profiles p on p.handle = v.handle;

-- Seed-Videos gelten als vor dem heutigen Tag hochgeladen (Tageslimit für Uploads)
update public.videos set created_at = coalesce(published_at, now()) - interval '1 day';

-- ---------------------------------------------------------------------------
-- Reaktionen (Wünsche füllen per Trigger die Standard-Wunschliste)
-- ---------------------------------------------------------------------------
insert into public.reactions (profile_id, product_id, type, video_id)
select p.id, r.product::uuid, r.t::public.reaction_type, r.video::uuid
from (values
  ('anna',  'c0000000-0000-4000-8000-000000000001', 'like',           'd0000000-0000-4000-8000-000000000001'),
  ('anna',  'c0000000-0000-4000-8000-000000000002', 'like',           'd0000000-0000-4000-8000-000000000002'),
  ('anna',  'c0000000-0000-4000-8000-000000000003', 'owned',          'd0000000-0000-4000-8000-000000000003'),
  ('david', 'c0000000-0000-4000-8000-000000000002', 'not_interested', 'd0000000-0000-4000-8000-000000000002'),
  ('carla', 'c0000000-0000-4000-8000-000000000010', 'like',           'd0000000-0000-4000-8000-000000000010'),
  ('david', 'c0000000-0000-4000-8000-000000000006', 'like',           'd0000000-0000-4000-8000-000000000006')
) r(handle, product, t, video)
join public.profiles p on p.handle = r.handle;

insert into public.reactions (profile_id, product_id, type, video_id) values
  ('b0000000-0000-4000-8000-0000000000b1', 'c0000000-0000-4000-8000-000000000004', 'like', 'd0000000-0000-4000-8000-000000000004'),
  ('b0000000-0000-4000-8000-0000000000b1', 'c0000000-0000-4000-8000-000000000005', 'like', null);

-- Bisherige Likes sind zugleich Wünsche (füllen per Trigger die Standard-Wunschliste)
insert into public.reactions (profile_id, product_id, type, video_id)
select profile_id, product_id, 'wish', video_id from public.reactions where type = 'like';

update public.wishlist_items wi set priority = 2, note = 'Am liebsten in Schwarz'
from public.wishlists w join public.profiles p on p.id = w.profile_id
where wi.wishlist_id = w.id and p.handle = 'anna' and wi.product_id = 'c0000000-0000-4000-8000-000000000001';

-- Kinderliste "Geburtstag 2027" mit Budget und Teilen-Link
insert into public.wishlists (id, profile_id, kind, title, occasion, budget_cents, share_token, share_expires_at)
values ('e0000000-0000-4000-8000-000000000001', 'b0000000-0000-4000-8000-0000000000b1', 'custom',
        'Geburtstag 2027', 'birthday', 3000,
        'seed-share-token-ben-birthday-2027-0123456789abcdef', '2030-01-01T00:00:00Z');

insert into public.wishlist_items (wishlist_id, product_id, priority, note) values
  ('e0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000004', 2, 'Lego, keine Duplo mehr'),
  ('e0000000-0000-4000-8000-000000000001', 'c0000000-0000-4000-8000-000000000005', 0, null);

-- ---------------------------------------------------------------------------
-- Privates: Speichern mit Ordner, Vormerkung
-- ---------------------------------------------------------------------------
insert into public.save_folders (id, profile_id, name)
select 'f0000000-0000-4000-8000-000000000001', id, 'Ideen für Anna' from public.profiles where handle = 'carla';

insert into public.saves (profile_id, video_id, folder_id)
select id, 'd0000000-0000-4000-8000-000000000003', 'f0000000-0000-4000-8000-000000000001'
from public.profiles where handle = 'carla';

insert into public.earmarks (profile_id, product_id, for_profile_id)
select c.id, 'c0000000-0000-4000-8000-000000000002', a.id
from public.profiles c, public.profiles a where c.handle = 'carla' and a.handle = 'anna';

-- ---------------------------------------------------------------------------
-- Reservierungen: Carla reserviert Annas E-Reader, David einen Eintrag auf Bens Liste
-- ---------------------------------------------------------------------------
insert into public.reservations (wishlist_item_id, reserved_by_profile_id)
select wi.id, c.id
from public.wishlist_items wi
join public.wishlists w on w.id = wi.wishlist_id
join public.profiles a on a.id = w.profile_id and a.handle = 'anna'
cross join public.profiles c
where c.handle = 'carla' and wi.product_id = 'c0000000-0000-4000-8000-000000000002';

insert into public.reservations (wishlist_item_id, guest_name, guest_email)
select wi.id, 'Oma Gerda', 'gerda@example.com'
from public.wishlist_items wi
where wi.wishlist_id = 'e0000000-0000-4000-8000-000000000001'
  and wi.product_id = 'c0000000-0000-4000-8000-000000000004';

-- ---------------------------------------------------------------------------
-- Geschenkgruppen
-- ---------------------------------------------------------------------------
-- Für Anna (Organisatorin Carla, Mitglied David)
-- Ziel: 12999 Geschenk + Auszahlungskosten auf den Topf (200 + 0,25 % + 10) = 13243 Cent
insert into public.gift_groups (id, recipient_profile_id, organizer_profile_id, product_id, title,
                                gift_cents, payout_fee_cents, target_cents, deadline, invite_token, collected_cents)
select '90000000-0000-4000-8000-000000000001', a.id, c.id, 'c0000000-0000-4000-8000-000000000001',
       'Espressomaschine für Anna', 12999, 244, 13243, make_date(extract(year from now())::int + 1, 1, 9),
       'seed-invite-anna-espresso-0123456789abcdef', 6621
from public.profiles a, public.profiles c where a.handle = 'anna' and c.handle = 'carla';

insert into public.group_members (group_id, profile_id, share_cents)
select '90000000-0000-4000-8000-000000000001', id, 6621 from public.profiles where handle = 'david';
update public.group_members set share_cents = 6622
where group_id = '90000000-0000-4000-8000-000000000001' and role = 'organizer';

insert into public.payments (group_id, member_id, amount_cents, fee_cents, method, provider_ref, status)
select gm.group_id, gm.id, 6621, 124, 'card', 'pi_seed_david_1', 'succeeded'
from public.group_members gm join public.profiles p on p.id = gm.profile_id
where gm.group_id = '90000000-0000-4000-8000-000000000001' and p.handle = 'david';
update public.group_members gm set paid_at = now()
from public.profiles p where p.id = gm.profile_id and p.handle = 'david'
  and gm.group_id = '90000000-0000-4000-8000-000000000001';

-- Für Ben (Organisator David, Mitglied Carla) – Anna als Mutter sieht sie (koordiniert)
insert into public.gift_groups (id, recipient_profile_id, organizer_profile_id, product_id, title,
                                gift_cents, payout_fee_cents, target_cents, deadline, invite_token)
select '90000000-0000-4000-8000-000000000002', 'b0000000-0000-4000-8000-0000000000b1', d.id,
       'c0000000-0000-4000-8000-000000000005', 'Fernglas für Ben', 2298, 217, 2515,
       make_date(extract(year from now())::int + 1, 1, 1), 'seed-invite-ben-fernglas-0123456789abcdef'
from public.profiles d where d.handle = 'david';

insert into public.group_members (group_id, profile_id, share_cents)
select '90000000-0000-4000-8000-000000000002', id, 1257 from public.profiles where handle = 'carla';
update public.group_members set share_cents = 1258
where group_id = '90000000-0000-4000-8000-000000000002' and role = 'organizer';

-- ---------------------------------------------------------------------------
-- Chat
-- ---------------------------------------------------------------------------
-- Der Chat der Geschenkgruppe entsteht automatisch mit der Gruppe (Mitglieder
-- folgen der Gruppe); hier nur ein Einzelchat Carla–Anna und Gruppenchat.
insert into public.conversations (id, type, direct_key, created_by)
select '80000000-0000-4000-8000-000000000002', 'direct',
       least(a.id, c.id)::text || '|' || greatest(a.id, c.id)::text, c.id
from public.profiles a, public.profiles c where a.handle = 'anna' and c.handle = 'carla';
insert into public.conversations (id, type, title, created_by)
select '80000000-0000-4000-8000-000000000003', 'group', 'Weihnachtswichteln', id
from public.profiles where handle = 'david';

insert into public.conversation_members (conversation_id, profile_id)
select '80000000-0000-4000-8000-000000000002'::uuid, id from public.profiles where handle in ('carla', 'anna')
union all
select '80000000-0000-4000-8000-000000000003'::uuid, id from public.profiles where handle in ('carla', 'david', 'anna');

insert into public.messages (conversation_id, sender_profile_id, type, body, created_at)
select c.id, p.id, 'text'::public.message_type, 'Ich hab schon eingezahlt!', now() - interval '2 hours'
from public.conversations c, public.profiles p
where c.gift_group_id = '90000000-0000-4000-8000-000000000001' and p.handle = 'david'
union all
select '80000000-0000-4000-8000-000000000002'::uuid, id, 'text'::public.message_type, 'Hast du am Samstag Zeit?', now() - interval '20 minutes'
from public.profiles where handle = 'carla'
union all
select '80000000-0000-4000-8000-000000000003'::uuid, id, 'text'::public.message_type, 'Wer zieht wen? 🎁', now() - interval '10 minutes'
from public.profiles where handle = 'david';

-- ---------------------------------------------------------------------------
-- Kommentare und Meldung
-- ---------------------------------------------------------------------------
insert into public.comments (id, video_id, profile_id, body)
select '70000000-0000-4000-8000-000000000001', 'd0000000-0000-4000-8000-000000000001', id, 'Welche Mühle nutzt du dazu?'
from public.profiles where handle = 'david';
insert into public.comments (video_id, profile_id, parent_id, body)
select 'd0000000-0000-4000-8000-000000000001', id, '70000000-0000-4000-8000-000000000001', 'Eine einfache Handmühle!'
from public.profiles where handle = 'eva';

insert into public.reports (reporter_profile_id, target_type, target_id, reason)
select id, 'video', 'd0000000-0000-4000-8000-000000000002', 'Werbung nicht gekennzeichnet?'
from public.profiles where handle = 'carla';

-- Shop-Links der Seed-Videos (Preise wie heute abgerufen). Werbe-Videos sind
-- gesponsert: Marke = Produktmarke, ein Link ohne Preis.
update public.videos v set kind = 'sponsored', brand = coalesce(pr.brand, 'Partner')
from public.products pr where pr.id = v.product_id and v.is_ad;

insert into public.shop_links (video_id, position, original_url, normalized_url, host, merchant, title,
                               price_cents, currency, availability, fetch_status, fetched_at, last_attempt_at)
select x.video_id, x.pos, x.url, x.url, 'example.com', x.merchant, x.title,
       case when x.kind = 'wishlo' then x.price_cents end, case when x.kind = 'wishlo' then 'EUR' end,
       'in_stock', 'ok', now(), now()
from (
  select v.id as video_id, v.kind, o.url, o.merchant, o.price_cents, pr.title,
         row_number() over (partition by v.id order by o.price_cents, o.url)::smallint as pos
  from public.videos v
  join seed_offers o on o.product_id = v.product_id
  join public.products pr on pr.id = v.product_id
) x
where x.kind = 'wishlo' or x.pos = 1;

-- ---------------------------------------------------------------------------
-- Admin (Melde-Warteschlange unter web /admin)
-- ---------------------------------------------------------------------------
update public.accounts set is_admin = true where id = 'a0000000-0000-4000-8000-0000000000ad';
update public.profiles set visibility = 'friends', onboarded_at = now()
where account_id = 'a0000000-0000-4000-8000-0000000000ad';

-- ---------------------------------------------------------------------------
-- Creator-Programm: Eva ist angenommene Creatorin, David hat sich beworben
-- (offen, für die Admin-Warteschlange). Anna und Carla sind normale Nutzerinnen.
-- ---------------------------------------------------------------------------
insert into public.creator_applications (id, profile_id, display_name, social_url, follower_count, description,
                                         guidelines_version, terms_version, status, decided_at)
select 'ca000000-0000-4000-8000-000000000001', id, 'Eva schenkt', 'https://www.instagram.com/eva.schenkt',
       12400, 'Ich zeige jede Woche Geschenkideen unter 50 € für Familie und Freunde.',
       '2026-12-15', '2026-12-15', 'accepted', now()
from public.profiles where handle = 'eva';
insert into public.creators (profile_id, display_name, commission_bp, application_id)
select id, 'Eva schenkt', 7000, 'ca000000-0000-4000-8000-000000000001' from public.profiles where handle = 'eva';

insert into public.creator_applications (id, profile_id, display_name, social_url, follower_count, description,
                                         guidelines_version, terms_version)
select 'ca000000-0000-4000-8000-000000000002', id, 'Davids Gadgets', 'https://www.tiktok.com/@davidsgadgets',
       3100, 'Technik-Gadgets und Outdoor-Kram, ehrlich getestet.', '2026-12-15', '2026-12-15'
from public.profiles where handle = 'david';

-- ---------------------------------------------------------------------------
-- Steckbriefe (für Vorschläge an Profile ohne App)
-- ---------------------------------------------------------------------------
insert into public.profile_traits (profile_id, trait)
select p.id, t from public.profiles p,
  unnest(array['age:30_49', 'leisure:cozy', 'style:classic', 'social:quiet', 'gift:useful', 'topic:cooking']) t
where p.handle in ('carla', 'david')
union all
select p.id, t from public.profiles p,
  unnest(array['age:30_49', 'leisure:active', 'style:modern', 'social:outgoing', 'gift:experience']) t
where p.handle = 'eva';
