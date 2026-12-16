-- =============================================================================
-- Backend für den abgestimmten App-Stand (bisher nur in der Demo):
--   * "Wünsch ich mir" getrennt vom Like, neue Ausschlussregeln
--   * Zufriedenheit 1–5 Sterne mit kurzem Satz, Bewertungen auf der Produktseite
--   * Feed: wished, Foto-Beiträge, Grund im Tab "Freunde", Modi pro Freund
--   * Geschenkvorschläge für eine Person
-- =============================================================================

-- ---------------------------------------------------------------------------
-- 1. Wunsch statt Like füllt die Standard-Wunschliste
-- ---------------------------------------------------------------------------
create or replace function app.sync_like_to_wishlist()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' and new.type = 'wish' then
    insert into public.wishlist_items (wishlist_id, product_id)
    select w.id, new.product_id
    from public.wishlists w
    where w.profile_id = new.profile_id and w.kind = 'default'
    on conflict (wishlist_id, product_id) do nothing;
  elsif tg_op = 'DELETE' and old.type = 'wish' then
    delete from public.wishlist_items wi
    using public.wishlists w
    where wi.wishlist_id = w.id
      and w.profile_id = old.profile_id
      and w.kind = 'default'
      and wi.product_id = old.product_id;
  end if;
  return null;
end;
$$;

-- Wunsch aus der Standardliste gelöscht -> Reaktion "wish" zurücknehmen
create or replace function app.unlike_on_wish_removed()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.reactions r
  using public.wishlists w
  where w.id = old.wishlist_id and w.kind = 'default'
    and r.profile_id = w.profile_id and r.product_id = old.product_id and r.type = 'wish';
  return null;
end;
$$;

-- Ausschlussregeln:
--   Like steht für sich (nur "nicht mein Ding" nimmt es zurück).
--   Wunsch und "hab ich schon" schließen sich aus.
--   "Nicht mein Ding" nimmt Like und Wunsch zurück; "hab ich schon" bleibt.
create or replace function app.reaction_exclusive()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.reactions r
  where r.profile_id = new.profile_id and r.product_id = new.product_id
    and r.type = any (case new.type
      when 'like'           then array['not_interested']::public.reaction_type[]
      when 'wish'           then array['owned', 'not_interested']::public.reaction_type[]
      when 'owned'          then array['wish', 'not_interested']::public.reaction_type[]
      when 'not_interested' then array['like', 'wish']::public.reaction_type[]
    end);
  return new;
end;
$$;

-- Bisher war jedes Like zugleich ein Wunsch: Bestand übernehmen
insert into public.reactions (profile_id, product_id, type, video_id, created_at)
select r.profile_id, r.product_id, 'wish', r.video_id, r.created_at
from public.reactions r
where r.type = 'like'
on conflict do nothing;

-- Wünsche sind wie Likes Teil des sichtbaren Profils
drop policy "reactions visible" on public.reactions;
create policy "reactions visible" on public.reactions
  for select to authenticated using (
    app.is_profile_manager(profile_id)
    or (type in ('like', 'wish', 'owned') and app.can_view_profile(profile_id))
  );

-- ---------------------------------------------------------------------------
-- 2. Zufriedenheit: 1–5 Sterne ('1'…'5') und ein kurzer Satz
-- ---------------------------------------------------------------------------
alter table public.reactions drop constraint if exists reactions_satisfaction_check;
update public.reactions set satisfaction = case satisfaction
  when 'happy' then '5' when 'okay' then '3' when 'unhappy' then '1' else satisfaction end
where satisfaction is not null;
alter table public.reactions
  add constraint reactions_satisfaction_check check (satisfaction in ('1', '2', '3', '4', '5')),
  add column comment text check (char_length(comment) <= 280),
  add constraint comment_only_owned check (comment is null or type = 'owned');

-- Alte Dreistufen-Werte werden weiter angenommen und umgerechnet
create or replace function app.normalize_satisfaction(p text)
returns text
language sql
immutable
set search_path = ''
as $$
  select case p when 'happy' then '5' when 'okay' then '3' when 'unhappy' then '1' else p end;
$$;

create or replace function app.is_unhappy(p text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select coalesce(p in ('1', '2'), false);
$$;

create or replace function app.reaction_normalize()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.satisfaction := app.normalize_satisfaction(new.satisfaction);
  new.comment := nullif(btrim(new.comment), '');
  return new;
end;
$$;
create trigger reactions_normalize before insert or update on public.reactions
  for each row execute function app.reaction_normalize();

drop function public.rate_owned(uuid, uuid, text);
create or replace function public.rate_owned(p_profile_id uuid, p_product_id uuid, p_rating text,
                                             p_comment text default null)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_rating text := app.normalize_satisfaction(p_rating);
begin
  if app.my_main_profile_id() is null or not app.is_profile_manager(p_profile_id) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if v_rating is not null and v_rating not in ('1', '2', '3', '4', '5') then
    raise exception 'invalid rating' using errcode = '22023', hint = 'rating';
  end if;
  if char_length(btrim(p_comment)) > 280 then
    raise exception 'comment too long' using errcode = '22023', hint = 'comment';
  end if;
  -- Kinderprofile kommentieren nicht
  if p_comment is not null and exists (select 1 from public.profiles where id = p_profile_id and type = 'child') then
    raise exception 'children cannot comment' using errcode = 'insufficient_privilege';
  end if;
  update public.reactions set satisfaction = v_rating, comment = p_comment
  where profile_id = p_profile_id and product_id = p_product_id and type = 'owned';
  if not found then
    raise exception 'not owned' using errcode = 'WL404';
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- 3. Foto-Beiträge: Bilder statt Video (Upload über create-upload)
-- ---------------------------------------------------------------------------
alter table public.videos
  add column media_type text not null default 'video' check (media_type in ('video', 'photos')),
  add column image_urls text[] not null default '{}' check (cardinality(image_urls) <= 10),
  add constraint photos_have_images check (media_type = 'video' or status = 'processing'
                                           or cardinality(image_urls) > 0);

-- Medienfelder setzt nur das Backend
create or replace function app.guard_video_media()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if app.is_client_call() and (new.media_type is distinct from old.media_type
                               or new.image_urls is distinct from old.image_urls) then
    raise exception 'media fields are managed by the backend' using errcode = 'insufficient_privilege';
  end if;
  return new;
end;
$$;
create trigger videos_guard_media before update on public.videos
  for each row execute function app.guard_video_media();

-- ---------------------------------------------------------------------------
-- 4. Vorschläge für eine Person: Produkte mit Live-Video, die zu ihren
--    sichtbaren Likes, Wünschen, "hab ich" und Interessen passen.
--    "Nicht mein Ding" bleibt privat und fließt nicht ein.
-- ---------------------------------------------------------------------------
create or replace function app.suggestions_for(p_target uuid, p_limit int default 10)
returns table (product_id uuid, score int, reason jsonb)
language sql
stable
security definer
set search_path = ''
as $$
  with t as (select * from public.profiles where id = p_target),
  mine as (
    select r.product_id, r.type, r.satisfaction,
           coalesce(p.category_slug, (select v.category_slug from public.videos v where v.id = r.video_id)) as cat,
           lower(p.brand) as brand
    from public.reactions r join public.products p on p.id = r.product_id
    where r.profile_id = p_target and r.type in ('like', 'wish', 'owned')
  ),
  cand as (
    select distinct on (pr.id) pr.id, coalesce(pr.category_slug, v.category_slug) as cat, lower(pr.brand) as brand
    from public.products pr
    join public.videos v on v.product_id = pr.id and v.status = 'live' and not v.is_ad
    cross join t
    where pr.id not in (select m.product_id from mine m)
      and (t.type = 'main' or (t.age_group is not null and t.age_group = any (v.age_groups)))
    order by pr.id, v.published_at desc nulls last
  ),
  scored as (
    select c.id,
      (select count(distinct m.product_id)::int from mine m
       where m.cat = c.cat and (m.type <> 'owned' or not app.is_unhappy(m.satisfaction))) as same,
      exists (select 1 from public.profile_interests pi where pi.profile_id = p_target and pi.category_slug = c.cat)
        as interest,
      c.brand is not null and exists (select 1 from mine m where m.brand = c.brand) as brand_match,
      c.cat, c.brand
    from cand c
  )
  select s.id,
    (case when s.interest then 2 else 0 end) + least(s.same, 3) + (case when s.brand_match then 1 else 0 end),
    case
      when s.same > 0 then jsonb_build_object('code', 'similar_likes', 'count', s.same, 'category', s.cat)
      when s.interest then jsonb_build_object('code', 'interest', 'category', s.cat)
      else jsonb_build_object('code', 'brand', 'brand',
                              (select p.brand from public.products p where p.id = s.id))
    end
  from scored s
  where (case when s.interest then 2 else 0 end) + least(s.same, 3) + (case when s.brand_match then 1 else 0 end) >= 2
  order by 2 desc, s.id
  limit least(greatest(coalesce(p_limit, 10), 1), 50);
$$;
revoke all on function app.suggestions_for(uuid, int) from public, anon, authenticated;

-- Vorschläge für die Suche ("Ideen für …"): nur für Profile, die ich sehen darf
create or replace function public.get_gift_suggestions(p_for_profile_id uuid, p_limit int default 12)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_me uuid := app.my_main_profile_id();
begin
  if v_me is null or p_for_profile_id = v_me or not app.can_view_profile(p_for_profile_id) then
    raise exception 'profile not found' using errcode = 'WL404';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'product_id', pr.id, 'title', pr.title, 'brand', pr.brand, 'image_url', pr.image_url,
             'category_slug', coalesce(pr.category_slug, (s.reason ->> 'category')),
             'price_from_cents', b.total_cents, 'currency', b.currency,
             'video_count', (select count(*) from public.videos v where v.product_id = pr.id and v.status = 'live'),
             'thumbnail_url', (select v.thumbnail_url from public.videos v
                               where v.product_id = pr.id and v.status = 'live'
                               order by v.published_at desc nulls last limit 1),
             'verdict', case when s.score >= 3 then 'good' else 'maybe' end,
             'reasons', jsonb_build_array(s.reason))
           order by s.score desc, pr.id)
    from app.suggestions_for(p_for_profile_id, p_limit) s
    join public.products pr on pr.id = s.product_id
    left join public.product_best_prices b on b.product_id = pr.id and b.country = 'DE'
  ), '[]'::jsonb);
end;
$$;
revoke all on function public.get_gift_suggestions(uuid, int) from public, anon;
grant execute on function public.get_gift_suggestions(uuid, int) to authenticated;

-- ---------------------------------------------------------------------------
-- 5. "Könnte das passen?" und Produktseite mit Wunsch, Sternen und Bewertungen
-- ---------------------------------------------------------------------------
create or replace function public.get_gift_fit(p_product_id uuid, p_for_profile_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  cfg      jsonb := coalesce((select value from public.app_settings where key = 'gift_fit'), '{}');
  t        public.profiles;
  pr       public.products;
  v_cat    text;
  v_score  int := 0;
  v_signals int;
  v_same   int;
  v_brand  int;
  v_happy  int;
  v_rated  int;
  reasons  jsonb := '[]'::jsonb;
  v_owned  text;
begin
  if app.my_main_profile_id() is null
     or p_for_profile_id = app.my_main_profile_id()
     or not app.can_view_profile(p_for_profile_id) then
    raise exception 'profile not found' using errcode = 'WL404';
  end if;
  select * into t from public.profiles where id = p_for_profile_id;
  select * into pr from public.products where id = p_product_id;
  if not found then
    raise exception 'product not found' using errcode = 'WL404';
  end if;
  v_cat := coalesce(pr.category_slug, (
    select v.category_slug from public.videos v
    where v.product_id = pr.id and v.status = 'live' and v.category_slug is not null
    group by v.category_slug order by count(*) desc limit 1));

  -- Schon da?
  select coalesce(r.satisfaction, '') into v_owned from public.reactions r
  where r.profile_id = t.id and r.product_id = pr.id and r.type = 'owned';
  if found then
    return jsonb_build_object('verdict', 'owned', 'name', t.name, 'reasons', '[]'::jsonb);
  end if;

  -- Wünscht sich die Person genau das?
  if exists (select 1 from public.reactions r
             where r.profile_id = t.id and r.product_id = pr.id and r.type = 'wish')
     or exists (select 1 from public.wishlist_items wi
                join public.wishlists w on w.id = wi.wishlist_id
                where w.profile_id = t.id and wi.product_id = pr.id
                  and (wi.hidden = false or app.is_profile_manager(t.id))
                  and app.can_view_wishlist(w.id)) then
    return jsonb_build_object('verdict', 'wished', 'name', t.name, 'reasons', '[]'::jsonb);
  end if;

  -- Wie viel wissen wir überhaupt?
  select count(distinct r.product_id) into v_signals from public.reactions r
  where r.profile_id = t.id and r.type in ('like', 'wish', 'owned');
  v_signals := v_signals + (select count(*) from public.profile_interests pi where pi.profile_id = t.id);

  -- Kind: passende Altersgruppe?
  if t.type = 'child' and t.age_group is not null and pr.age_group is not null and pr.age_group <> t.age_group then
    v_score := v_score - 3;
    reasons := reasons || jsonb_build_object('code', 'age_mismatch');
  end if;

  if v_cat is not null then
    if exists (select 1 from public.profile_interests pi where pi.profile_id = t.id and pi.category_slug = v_cat) then
      v_score := v_score + 2;
      reasons := reasons || jsonb_build_object('code', 'interest', 'category', v_cat);
    end if;
    select count(distinct p2.id) into v_same
    from public.reactions r join public.products p2 on p2.id = r.product_id
    where r.profile_id = t.id and p2.id <> pr.id
      and (r.type in ('like', 'wish') or (r.type = 'owned' and not app.is_unhappy(r.satisfaction)))
      and coalesce(p2.category_slug, (select v.category_slug from public.videos v where v.id = r.video_id)) = v_cat;
    if v_same > 0 then
      v_score := v_score + least(v_same, 3);
      reasons := reasons || jsonb_build_object('code', 'similar_likes', 'count', v_same, 'category', v_cat);
    end if;
  end if;

  if pr.brand is not null then
    select count(distinct p2.id) into v_brand
    from public.reactions r join public.products p2 on p2.id = r.product_id
    where r.profile_id = t.id and p2.id <> pr.id and r.type in ('like', 'wish', 'owned')
      and lower(p2.brand) = lower(pr.brand);
    if v_brand > 0 then
      v_score := v_score + 1;
      reasons := reasons || jsonb_build_object('code', 'brand', 'brand', pr.brand);
    end if;
  end if;

  -- Wie zufrieden sind andere, die es haben? (anonym, erst ab 3 Bewertungen)
  select count(*) filter (where satisfaction in ('4', '5')), count(*) filter (where satisfaction is not null)
  into v_happy, v_rated
  from public.reactions where product_id = pr.id and type = 'owned';
  if v_rated >= 3 then
    if v_happy * 100 >= v_rated * 70 then
      v_score := v_score + 1;
      reasons := reasons || jsonb_build_object('code', 'owners_happy', 'percent', (v_happy * 100) / v_rated);
    elsif v_happy * 100 <= v_rated * 30 then
      v_score := v_score - 1;
      reasons := reasons || jsonb_build_object('code', 'owners_unhappy', 'percent', (v_happy * 100) / v_rated);
    end if;
  end if;

  if v_signals < coalesce((cfg ->> 'min_signals')::int, 3) and v_score < coalesce((cfg ->> 'good')::int, 3) then
    return jsonb_build_object('verdict', 'unknown', 'name', t.name, 'score', v_score,
                              'reasons', reasons || jsonb_build_object('code', 'few_signals'));
  end if;

  return jsonb_build_object(
    'verdict', case
      when v_score >= coalesce((cfg ->> 'good')::int, 3) then 'good'
      when v_score >= coalesce((cfg ->> 'maybe')::int, 1) then 'maybe'
      else 'unlikely' end,
    'name', t.name,
    'score', v_score,
    'reasons', reasons);
end;
$$;

create or replace function public.get_product_page(p_product_id uuid, p_profile_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_me uuid := app.my_main_profile_id();
  pr public.products;
  v_stars int[];
begin
  if v_me is null or not app.is_profile_manager(p_profile_id) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  select * into pr from public.products where id = p_product_id;
  if not found then
    raise exception 'product not found' using errcode = 'WL404';
  end if;
  select array[count(*) filter (where satisfaction = '1'), count(*) filter (where satisfaction = '2'),
               count(*) filter (where satisfaction = '3'), count(*) filter (where satisfaction = '4'),
               count(*) filter (where satisfaction = '5')]
  into v_stars
  from public.reactions where product_id = pr.id and type = 'owned';

  return jsonb_build_object(
    'id', pr.id,
    'title', pr.title,
    'brand', pr.brand,
    'image_url', pr.image_url,
    'category_slug', coalesce(pr.category_slug, (select v.category_slug from public.videos v
                                                 where v.product_id = pr.id and v.status = 'live' limit 1)),
    'price_from_cents', (select b.total_cents from public.product_best_prices b
                         where b.product_id = pr.id and b.country = 'DE'),
    'currency', (select b.currency from public.product_best_prices b
                 where b.product_id = pr.id and b.country = 'DE'),
    'liked', exists (select 1 from public.reactions r
                     where r.profile_id = p_profile_id and r.product_id = pr.id and r.type = 'like'),
    'wished', exists (select 1 from public.reactions r
                      where r.profile_id = p_profile_id and r.product_id = pr.id and r.type = 'wish'),
    'owned', exists (select 1 from public.reactions r
                     where r.profile_id = p_profile_id and r.product_id = pr.id and r.type = 'owned'),
    'my_satisfaction', (select r.satisfaction from public.reactions r
                        where r.profile_id = p_profile_id and r.product_id = pr.id and r.type = 'owned'),
    'my_comment', (select r.comment from public.reactions r
                   where r.profile_id = p_profile_id and r.product_id = pr.id and r.type = 'owned'),
    'earmarked', exists (select 1 from public.earmarks e where e.profile_id = v_me and e.product_id = pr.id),
    -- anonym und erst ab 3 Bewertungen, damit niemand einzelnen zugeordnet werden kann
    'satisfaction', case when v_stars[1] + v_stars[2] + v_stars[3] + v_stars[4] + v_stars[5] >= 3 then
      jsonb_build_object('stars', to_jsonb(v_stars)) end,
    -- Bewertungen mit Namen nur von Profilen, die ich ohnehin sehen darf
    -- (Freunde, öffentliche Profile); Freunde zuerst, höchstens 20
    'reviews', coalesce((
      select jsonb_agg(x.j order by x.friend desc, x.at desc)
      from (
        select jsonb_build_object('name', op.name, 'avatar_preset', op.avatar_preset,
                                  'rating', r.satisfaction::int, 'comment', r.comment,
                                  'is_friend', app.are_friends(v_me, op.id), 'created_at', r.created_at) as j,
               app.are_friends(v_me, op.id) as friend, r.created_at as at
        from public.reactions r
        join public.profiles op on op.id = r.profile_id
        where r.product_id = pr.id and r.type = 'owned' and r.satisfaction is not null
          and op.id <> p_profile_id and op.type = 'main'
          and not app.is_blocked_between(v_me, op.id)
          and app.can_view_profile(op.id)
        order by app.are_friends(v_me, op.id) desc, r.created_at desc
        limit 20
      ) x), '[]'::jsonb),
    'videos', coalesce((
      select jsonb_agg(jsonb_build_object(
        'video_id', v.id, 'playback_id', v.playback_id, 'thumbnail_url', v.thumbnail_url, 'caption', v.caption,
        'creator_name', cp.name, 'creator_handle', cp.handle::text,
        'like_count', (select count(*) from public.reactions r where r.video_id = v.id and r.type = 'like'))
        order by v.published_at desc nulls last)
      from public.videos v
      join public.profiles cp on cp.id = v.creator_profile_id
      where v.product_id = pr.id and v.status = 'live'
        and not app.is_blocked_between(v_me, v.creator_profile_id)
        and (exists (select 1 from public.profiles me where me.id = p_profile_id and me.type = 'main')
             or (not v.is_ad and exists (select 1 from public.profiles me
                                         where me.id = p_profile_id and me.age_group = any (v.age_groups))))
    ), '[]'::jsonb)
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- 6. Feed: wished, Foto-Beiträge, Grund und Modus im Tab "Freunde"
--    p_friend_mode: 'wishes' = seine Wünsche,
--    'might_like' = was ihm gefallen könnte (Likes + Vorschläge mit Grund)
-- ---------------------------------------------------------------------------
drop function public.get_feed(uuid, text, int, uuid[], uuid, public.price_band[]);

create or replace function public.get_feed(
  p_profile_id  uuid,
  p_tab         text default 'for_you',
  p_limit       int default 10,
  p_exclude     uuid[] default '{}',
  p_friend_id   uuid default null,
  p_budget      public.price_band[] default null,
  p_friend_mode text default null
)
returns table (
  video_id              uuid,
  playback_id           text,
  thumbnail_url         text,
  duration_ms           integer,
  caption               text,
  overlay_text          text,
  is_ad                 boolean,
  category_slug         text,
  price_range           public.price_range,
  published_at          timestamptz,
  creator_profile_id    uuid,
  creator_name          text,
  creator_handle        text,
  creator_avatar_url    text,
  creator_avatar_preset text,
  product_id            uuid,
  product_title         text,
  product_brand         text,
  product_image_url     text,
  price_from_cents      integer,
  currency              text,
  like_count            integer,
  comment_count         integer,
  liked                 boolean,
  wished                boolean,
  owned                 boolean,
  saved                 boolean,
  earmarked             boolean,
  friend_profile_id     uuid,
  friend_name           text,
  friend_activity       text,
  friend_reason         jsonb,
  score                 double precision,
  price_band            public.price_band,
  price_merchant        text,
  price_fetched_at      timestamptz,
  price_is_today        boolean,
  kind                  public.video_kind,
  brand                 text,
  discount_code         text,
  media_type            text,
  image_urls            text[]
)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  v_profile public.profiles;
  v_main    uuid := app.my_main_profile_id();
  w         jsonb := coalesce((select value from public.app_settings where key = 'feed_weights'), '{}');
  v_limit   int := least(greatest(coalesce(p_limit, 10), 1), 30);
begin
  if v_main is null or not app.is_profile_manager(p_profile_id) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if p_tab is null or p_tab not in ('for_you', 'friends') then
    raise exception 'unknown tab' using errcode = '22023', hint = 'tab';
  end if;
  if p_friend_mode is not null and p_friend_mode not in ('wishes', 'might_like') then
    raise exception 'unknown friend mode' using errcode = '22023', hint = 'friend_mode';
  end if;
  if p_friend_id is not null and (p_tab <> 'friends' or not app.are_friends(v_main, p_friend_id)
                                  or not app.can_view_profile(p_friend_id)) then
    raise exception 'profile not found' using errcode = 'WL404';
  end if;
  select * into v_profile from public.profiles where id = p_profile_id;

  return query
  with cand as (
    select v.*
    from public.videos v
    where v.status = 'live'
      and v.creator_profile_id <> v_main
      and not (v.id = any (coalesce(p_exclude, '{}')))
      and not app.is_blocked_between(v_main, v.creator_profile_id)
      and (v_profile.type = 'main'
           or (v_profile.age_group is not null and v_profile.age_group = any (v.age_groups) and not v.is_ad))
      -- bei einem bestimmten Freund auch zeigen, was man selbst schon hat
      and (p_friend_id is not null or not exists (
        select 1 from public.reactions r
        where r.profile_id = p_profile_id and r.product_id = v.product_id
          and r.type in ('owned', 'not_interested')))
      and not exists (
        select 1 from public.reports rp
        where rp.reporter_profile_id = v_main and rp.target_type = 'video' and rp.target_id = v.id)
      -- Budget-Filter (Preisband aus den aktuellen Preisen der Links)
      and (p_budget is null or cardinality(p_budget) = 0 or v.price_band = any (p_budget))
  ),
  signals as (
    select coalesce(v.category_slug, pr.category_slug) as cat, v.price_band as pr_range,
           v.creator_profile_id as creator,
           case r.type when 'like' then 1.0 when 'wish' then 1.5
                       when 'owned' then case when app.is_unhappy(r.satisfaction) then -1.0 else 0.5 end
                       else -2.0 end as val
    from public.reactions r
    join public.products pr on pr.id = r.product_id
    left join public.videos v on v.id = r.video_id
    where r.profile_id = p_profile_id
    union all
    select v.category_slug, v.price_band, v.creator_profile_id, 1.0
    from public.saves s join public.videos v on v.id = s.video_id
    where s.profile_id = p_profile_id
    union all
    select v.category_slug, v.price_band, v.creator_profile_id, 1.0
    from public.video_shares sh join public.videos v on v.id = sh.video_id
    where sh.profile_id = p_profile_id
    union all
    select v.category_slug, v.price_band, v.creator_profile_id,
           0.5 * least(vv.watch_ms::float / greatest(coalesce(v.duration_ms, 30000), 1), 1.0)
    from public.video_views vv join public.videos v on v.id = vv.video_id
    where vv.profile_id = p_profile_id
  ),
  aff_cat as (
    select cat, greatest(least(sum(val), 5), -5) as a from signals where cat is not null group by cat
  ),
  aff_price as (
    select pr_range, greatest(least(sum(val), 5), -5) as a from signals where pr_range is not null group by pr_range
  ),
  aff_creator as (
    select creator, greatest(least(sum(val), 5), -5) as a from signals group by creator
  ),
  friends as (
    select f.id from (select app.friend_ids(v_main) as id) f
    where p_friend_id is null or f.id = p_friend_id
  ),
  for_you as (
    select c.id,
      (case when exists (select 1 from public.profile_interests pi
                         where pi.profile_id = p_profile_id and pi.category_slug = c.category_slug)
            then (w ->> 'interest')::float else 0 end)
      + coalesce((select a from aff_cat where cat = c.category_slug), 0) * (w ->> 'category_affinity')::float
      + coalesce((select a from aff_price where pr_range = c.price_band), 0) * (w ->> 'price_affinity')::float
      + coalesce((select a from aff_creator where creator = c.creator_profile_id), 0) * (w ->> 'creator_affinity')::float
      + case when c.creator_profile_id in (select id from friends) then (w ->> 'friend_creator')::float else 0 end
      + ln(1 + (select count(*) from public.reactions r
                where r.video_id = c.id and r.type = 'like'
                  and r.created_at > now() - interval '30 days'))
        * (w ->> 'popularity')::float
      -- Qualität aus dem Verhalten aller Nutzer (stündlich berechnet, ohne Personenbezug)
      + coalesce((select vs.quality_score from public.video_stats vs where vs.video_id = c.id), 0)
        * coalesce((w ->> 'quality')::float, 0)
      + exp(- extract(epoch from (now() - coalesce(c.published_at, c.created_at))) / 86400.0
            / greatest((w ->> 'freshness_days')::float, 1))
        * (w ->> 'freshness')::float
      - case when exists (select 1 from public.video_views vv
                          where vv.profile_id = p_profile_id and vv.video_id = c.id)
               or exists (select 1 from public.reactions r
                          where r.profile_id = p_profile_id and r.product_id = c.product_id
                            and r.type in ('like', 'wish'))
             then (w ->> 'seen_penalty')::float else 0 end
      as score,
      null::uuid as friend_id,
      null::text as activity,
      null::jsonb as reason
    from cand c
    where p_tab = 'for_you'
  ),
  -- neuestes passendes Video je Produkt (für Wünsche und Vorschläge ohne Video)
  newest as (
    select distinct on (c.product_id) c.product_id, c.id
    from cand c
    order by c.product_id, c.published_at desc nulls last, c.id
  ),
  friend_act as (
    select c.id, c.creator_profile_id as friend_id, coalesce(c.published_at, c.created_at) as at,
           'created'::text as activity, null::jsonb as reason
    from cand c join friends f on f.id = c.creator_profile_id
    where p_tab = 'friends' and p_friend_mode is null
    union all
    -- Likes (über genau dieses Video; bei einem bestimmten Freund je Produkt)
    select coalesce(case when p_friend_id is null then r.video_id end, n.id), r.profile_id, r.created_at,
           'liked', null
    from public.reactions r
    join friends f on f.id = r.profile_id
    join newest n on n.product_id = r.product_id
    where p_tab = 'friends' and r.type = 'like'
      and coalesce(p_friend_mode, 'might_like') = 'might_like'
      and (p_friend_id is not null or r.video_id in (select c.id from cand c))
      and app.can_view_profile(r.profile_id)
    union all
    -- Wünsche: alle Listen des Freundes, die ich sehen darf (ohne ausgeblendete)
    select n.id, wl.profile_id, wi.created_at, 'wished', null
    from public.wishlist_items wi
    join public.wishlists wl on wl.id = wi.wishlist_id
    join friends f on f.id = wl.profile_id
    join newest n on n.product_id = wi.product_id
    where p_tab = 'friends' and coalesce(p_friend_mode, 'wishes') = 'wishes'
      and wi.product_id is not null and not wi.hidden
      and app.can_view_wishlist(wl.id)
    union all
    -- Vorschläge mit Grund (nur bei einem bestimmten Freund)
    select n.id, p_friend_id, now() - interval '1 day' * (row_number() over (order by s.score desc, s.product_id)),
           'suggested', s.reason
    from app.suggestions_for(p_friend_id, 10) s
    join newest n on n.product_id = s.product_id
    where p_tab = 'friends' and p_friend_id is not null and coalesce(p_friend_mode, 'might_like') = 'might_like'
  ),
  -- je Video die wichtigste Aktivität: Wunsch vor Like vor eigenem Video vor Vorschlag
  friends_tab as (
    select distinct on (fa.id) fa.id, extract(epoch from fa.at)::float as score, fa.friend_id, fa.activity, fa.reason
    from friend_act fa
    order by fa.id,
      case fa.activity when 'wished' then 0 when 'liked' then 1 when 'created' then 2 else 3 end,
      fa.at desc
  ),
  picked as (
    select * from for_you
    union all
    select * from friends_tab
    order by score desc, id
    limit v_limit
  )
  select
    v.id, v.playback_id, v.thumbnail_url, v.duration_ms, v.caption, v.overlay_text, v.is_ad, v.category_slug,
    v.price_range, v.published_at,
    cp.id, cp.name, cp.handle::text, cp.avatar_url, cp.avatar_preset,
    pr.id, pr.title, pr.brand, pr.image_url,
    bp.total_cents, bp.currency::text,
    (select count(*) from public.reactions r where r.video_id = v.id and r.type = 'like')::int,
    (select count(*) from public.comments cm where cm.video_id = v.id and cm.status = 'visible')::int,
    exists (select 1 from public.reactions r
            where r.profile_id = p_profile_id and r.product_id = v.product_id and r.type = 'like'),
    exists (select 1 from public.reactions r
            where r.profile_id = p_profile_id and r.product_id = v.product_id and r.type = 'wish'),
    exists (select 1 from public.reactions r
            where r.profile_id = p_profile_id and r.product_id = v.product_id and r.type = 'owned'),
    exists (select 1 from public.saves s where s.profile_id = p_profile_id and s.video_id = v.id),
    exists (select 1 from public.earmarks e where e.profile_id = v_main and e.product_id = v.product_id),
    fp.id, fp.name, p.activity, p.reason,
    p.score,
    v.price_band, bp.merchant, bp.fetched_at,
    bp.fetched_at is not null and (bp.fetched_at at time zone 'Europe/Berlin')::date = app.berlin_today(),
    v.kind, v.brand, v.discount_code,
    v.media_type, v.image_urls
  from picked p
  join public.videos v on v.id = p.id
  join public.profiles cp on cp.id = v.creator_profile_id
  join public.products pr on pr.id = v.product_id
  -- "ab": niedrigster aktueller Preis der eigenen Links (nur Wishlo-Videos)
  left join lateral (
    select x.price as total_cents, s.currency, coalesce(s.merchant, s.host) as merchant, s.fetched_at
    from public.shop_links s
    cross join lateral (
      select app.current_price(s.fetch_status, s.availability, s.price_cents, s.currency, s.fetched_at) as price
    ) x
    where s.video_id = v.id and v.kind = 'wishlo' and x.price is not null
    order by x.price, s.position
    limit 1
  ) bp on true
  left join public.profiles fp on fp.id = p.friend_id
  order by p.score desc, v.id;
end;
$$;

revoke all on function public.get_feed(uuid, text, int, uuid[], uuid, public.price_band[], text) from public, anon;
grant execute on function public.get_feed(uuid, text, int, uuid[], uuid, public.price_band[], text) to authenticated;

revoke all on function public.rate_owned(uuid, uuid, text, text) from public, anon;
grant execute on function public.rate_owned(uuid, uuid, text, text) to authenticated;
