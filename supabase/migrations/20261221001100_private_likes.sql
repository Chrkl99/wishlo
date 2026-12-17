-- Likes sind privat: Nur wer das Profil verwaltet, sieht seine Likes.
-- Freunde sehen weiter Wünsche und "Hab ich schon". Likes wirken nur noch
-- anonym: im eigenen Feed, in Zählern und als Geschmack ("Könnte Carla
-- gefallen · Mag schon 3 Sachen aus Küche"), nie als "Carla gefällt das".

drop policy "reactions visible" on public.reactions;
create policy "reactions visible" on public.reactions
  for select to authenticated using (
    app.is_profile_manager(profile_id)
    or (type in ('wish', 'owned') and app.can_view_profile(profile_id))
  );

-- Ab so vielen Likes in einer Kategorie gilt sie als Geschmack des Freundes
insert into public.app_settings (key, value)
values ('friend_taste', '{"min_likes": 2}')
on conflict (key) do nothing;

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
  v_min_likes int := greatest(coalesce(
    (select (value ->> 'min_likes')::int from public.app_settings where key = 'friend_taste'), 2), 1);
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
  if p_friend_id is not null and (p_tab <> 'friends' or not (
       (app.are_friends(v_main, p_friend_id) and app.can_view_profile(p_friend_id))
       or app.is_my_contact(p_friend_id))) then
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
    union
    select p_friend_id where p_friend_id is not null and app.is_my_contact(p_friend_id)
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
    -- Geschmack aus Likes: Likes selbst bleiben privat. Gezeigt werden Videos
    -- aus Kategorien, aus denen der Freund viel mag ("Mag schon 3 Sachen aus Küche").
    select n.id, lc.profile_id, lc.last_at, 'suggested',
           jsonb_build_object('code', 'similar_likes', 'category', lc.cat, 'count', lc.cnt)
    from (
      select r.profile_id, coalesce(pr.category_slug, rv.category_slug) as cat,
             count(*)::int as cnt, max(r.created_at) as last_at
      from public.reactions r
      join friends f on f.id = r.profile_id
      join public.products pr on pr.id = r.product_id
      left join public.videos rv on rv.id = r.video_id
      where r.type = 'like'
      group by 1, 2
      having count(*) >= v_min_likes
    ) lc
    join cand c on c.category_slug = lc.cat
    join newest n on n.id = c.id
    where p_tab = 'friends' and coalesce(p_friend_mode, 'might_like') = 'might_like'
      and lc.cat is not null
      and app.can_view_profile(lc.profile_id)
      and not exists (
        select 1 from public.reactions r2
        where r2.profile_id = lc.profile_id and r2.product_id = c.product_id
          and r2.type in ('owned', 'not_interested'))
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
           'suggested',
           -- "Mag schon 1 Sache aus …" ist kein Geschmack: Grund erst ab der Schwelle
           case when s.reason ->> 'code' = 'similar_likes'
                     and coalesce((s.reason ->> 'count')::int, 0) < v_min_likes
                then null else s.reason end
    from app.suggestions_for(p_friend_id, 10) s
    join newest n on n.product_id = s.product_id
    where p_tab = 'friends' and p_friend_id is not null and coalesce(p_friend_mode, 'might_like') = 'might_like'
  ),
  -- je Video die wichtigste Aktivität: Wunsch vor eigenem Video vor Vorschlag
  friends_tab as (
    select distinct on (fa.id) fa.id, extract(epoch from fa.at)::float as score, fa.friend_id, fa.activity, fa.reason
    from friend_act fa
    order by fa.id,
      case fa.activity when 'wished' then 0 when 'created' then 1 else 2 end,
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
