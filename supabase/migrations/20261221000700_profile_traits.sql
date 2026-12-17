-- =============================================================================
-- Steckbrief (Fragebogen) für Profile ohne App
--
-- Wer kein Wishlo hat, kann nichts liken. Statt einer Liste "könnte gefallen"
-- füllt der Pfleger einen kurzen Steckbrief aus (Charaktereigenschaften).
-- Vorschläge entstehen aus dem, was sich Leute mit denselben Eigenschaften
-- wünschen. Hauptprofile füllen denselben Steckbrief freiwillig aus.
-- Gezeigt wird nur anonym und gesammelt (mindestens 2 Personen je Produkt).
-- =============================================================================

-- Feste Antwortschlüssel "frage:antwort"; "topic" erlaubt bis zu 3 Antworten,
-- alle anderen Fragen genau eine.
create or replace function app.is_trait_key(p text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select p = any (array[
    'age:18_29', 'age:30_49', 'age:50_64', 'age:65_plus',
    'leisure:cozy', 'leisure:active', 'leisure:travel', 'leisure:creative',
    'style:practical', 'style:classic', 'style:modern', 'style:quirky',
    'social:quiet', 'social:outgoing',
    'gift:experience', 'gift:useful', 'gift:personal', 'gift:treat',
    'topic:cooking', 'topic:garden', 'topic:tech', 'topic:books',
    'topic:sport', 'topic:beauty', 'topic:music', 'topic:home'
  ]);
$$;

create table public.profile_traits (
  profile_id uuid not null references public.profiles (id) on delete cascade,
  trait      text not null check (app.is_trait_key(trait)),
  created_at timestamptz not null default now(),
  primary key (profile_id, trait)
);

alter table public.profile_traits enable row level security;

-- Lesen nur für die Pfleger des Profils; geschrieben wird nur über set_profile_traits
create policy profile_traits_select on public.profile_traits
  for select to authenticated using (app.is_profile_manager(profile_id));
revoke insert, update, delete on public.profile_traits from authenticated;

insert into public.app_settings (key, value)
values ('trait_match', '{"min_traits": 3, "min_shared": 3, "min_peers": 2}')
on conflict (key) do nothing;

create or replace function app.trait_cfg(p_key text, p_default int)
returns int
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((select (value ->> p_key)::int from public.app_settings where key = 'trait_match'), p_default);
$$;

create or replace function app.is_my_contact(p_profile_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.profiles p
                 where p.id = p_profile_id and p.type = 'contact' and p.deleted_at is null)
     and app.is_profile_manager(p_profile_id);
$$;

-- Steckbrief speichern (ersetzt die bisherigen Antworten)
create or replace function public.set_profile_traits(p_profile_id uuid, p_traits text[])
returns text[]
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_traits text[] := array(select distinct t from unnest(coalesce(p_traits, '{}')) t order by t);
  v_type   public.profile_type;
begin
  select type into v_type from public.profiles where id = p_profile_id and deleted_at is null;
  if v_type is null or not app.is_profile_manager(p_profile_id) then
    raise exception 'profile not found' using errcode = 'WL404';
  end if;
  if v_type = 'child' then
    raise exception 'no traits for children' using errcode = '22023', hint = 'traits';
  end if;
  if exists (select 1 from unnest(v_traits) t where not app.is_trait_key(t)) then
    raise exception 'unknown trait' using errcode = '22023', hint = 'traits';
  end if;
  if exists (select 1 from unnest(v_traits) t
             group by split_part(t, ':', 1)
             having count(*) > case split_part(t, ':', 1) when 'topic' then 3 else 1 end) then
    raise exception 'too many answers' using errcode = '22023', hint = 'traits';
  end if;

  delete from public.profile_traits where profile_id = p_profile_id and not (trait = any (v_traits));
  insert into public.profile_traits (profile_id, trait)
  select p_profile_id, t from unnest(v_traits) t
  on conflict do nothing;
  return v_traits;
end;
$$;

create or replace function public.get_profile_traits(p_profile_id uuid)
returns text[]
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not app.is_profile_manager(p_profile_id) then
    raise exception 'profile not found' using errcode = 'WL404';
  end if;
  return array(select trait from public.profile_traits where profile_id = p_profile_id order by trait);
end;
$$;

-- Leute mit ähnlichem Steckbrief und wie viele Antworten sie teilen
create or replace function app.trait_peers(p_target uuid)
returns table (profile_id uuid, shared int)
language sql
stable
security definer
set search_path = ''
as $$
  select pt.profile_id, count(*)::int
  from public.profile_traits pt
  join public.profile_traits mine on mine.trait = pt.trait and mine.profile_id = p_target
  join public.profiles p on p.id = pt.profile_id
  where pt.profile_id <> p_target and p.type = 'main' and p.deleted_at is null
    and (select count(*) from public.profile_traits x where x.profile_id = p_target)
        >= app.trait_cfg('min_traits', 3)
  group by pt.profile_id
  having count(*) >= app.trait_cfg('min_shared', 3);
$$;

-- Was sich diese Leute wünschen (anonym, erst ab min_peers Personen je Produkt)
create or replace function app.trait_suggestions(p_target uuid, p_limit int default 10)
returns table (product_id uuid, score int, reason jsonb)
language sql
stable
security definer
set search_path = ''
as $$
  with peers as (select * from app.trait_peers(p_target)),
  wished as (
    select r.product_id, count(distinct r.profile_id)::int as people, sum(pe.shared)::int as score
    from public.reactions r
    join peers pe on pe.profile_id = r.profile_id
    join public.products pr on pr.id = r.product_id and pr.custom_profile_id is null
    where r.type = 'wish'
      and exists (select 1 from public.videos v
                  where v.product_id = r.product_id and v.status = 'live' and not v.is_ad)
      and not exists (select 1 from public.reactions o
                      where o.profile_id = p_target and o.product_id = r.product_id
                        and o.type in ('wish', 'owned', 'not_interested'))
      and not exists (select 1 from public.wishlist_items wi
                      join public.wishlists wl on wl.id = wi.wishlist_id
                      where wl.profile_id = p_target and wi.product_id = r.product_id)
    group by r.product_id
    having count(distinct r.profile_id) >= app.trait_cfg('min_peers', 2)
  )
  select w.product_id, w.score, jsonb_build_object('code', 'similar_people', 'count', w.people)
  from wished w
  order by w.score desc, w.people desc, w.product_id
  limit least(greatest(coalesce(p_limit, 10), 1), 50);
$$;

-- Bisherige Vorschläge (aus Likes) bleiben für Profile mit App
alter function app.suggestions_for(uuid, int) rename to suggestions_from_likes;

create or replace function app.suggestions_for(p_target uuid, p_limit int default 10)
returns table (product_id uuid, score int, reason jsonb)
language sql
stable
security definer
set search_path = ''
as $$
  select s.* from app.trait_suggestions(p_target, p_limit) s
  where exists (select 1 from public.profiles p where p.id = p_target and p.type = 'contact')
  union all
  select s.* from app.suggestions_from_likes(p_target, p_limit) s
  where not exists (select 1 from public.profiles p where p.id = p_target and p.type = 'contact');
$$;

-- Einschätzung: Profile ohne App nie aus Likes, sondern aus dem Steckbrief
alter function public.get_gift_fit(uuid, uuid) set schema app;
alter function app.get_gift_fit(uuid, uuid) rename to gift_fit_from_likes;

create or replace function public.get_gift_fit(p_product_id uuid, p_for_profile_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  t        public.profiles;
  v_traits int;
  v_people int;
begin
  if app.my_main_profile_id() is null
     or p_for_profile_id = app.my_main_profile_id()
     or not app.can_view_profile(p_for_profile_id) then
    raise exception 'profile not found' using errcode = 'WL404';
  end if;
  select * into t from public.profiles where id = p_for_profile_id;
  if t.type <> 'contact' then
    return app.gift_fit_from_likes(p_product_id, p_for_profile_id);
  end if;
  if not exists (select 1 from public.products where id = p_product_id) then
    raise exception 'product not found' using errcode = 'WL404';
  end if;

  if exists (select 1 from public.reactions r
             where r.profile_id = t.id and r.product_id = p_product_id and r.type = 'owned') then
    return jsonb_build_object('verdict', 'owned', 'name', t.name, 'reasons', '[]'::jsonb);
  end if;
  if exists (select 1 from public.wishlist_items wi
             join public.wishlists w on w.id = wi.wishlist_id
             where w.profile_id = t.id and wi.product_id = p_product_id
               and app.can_view_wishlist(w.id)) then
    return jsonb_build_object('verdict', 'wished', 'name', t.name, 'reasons', '[]'::jsonb);
  end if;

  select count(*) into v_traits from public.profile_traits where profile_id = t.id;
  if v_traits < app.trait_cfg('min_traits', 3) then
    return jsonb_build_object('verdict', 'needs_traits', 'name', t.name, 'reasons', '[]'::jsonb);
  end if;

  select count(distinct r.profile_id) into v_people
  from public.reactions r join app.trait_peers(t.id) pe on pe.profile_id = r.profile_id
  where r.product_id = p_product_id and r.type = 'wish';
  if v_people >= app.trait_cfg('min_peers', 2) then
    return jsonb_build_object('verdict', 'good', 'name', t.name,
      'reasons', jsonb_build_array(jsonb_build_object('code', 'similar_people', 'count', v_people)));
  end if;
  return jsonb_build_object('verdict', 'no_match', 'name', t.name, 'reasons', '[]'::jsonb);
end;
$$;

revoke all on function app.is_my_contact(uuid) from public, anon, authenticated;
revoke all on function app.trait_cfg(text, int) from public, anon, authenticated;
revoke all on function app.trait_peers(uuid) from public, anon, authenticated;
revoke all on function app.trait_suggestions(uuid, int) from public, anon, authenticated;
revoke all on function app.suggestions_for(uuid, int) from public, anon, authenticated;
revoke all on function app.suggestions_from_likes(uuid, int) from public, anon, authenticated;
revoke all on function app.gift_fit_from_likes(uuid, uuid) from public, anon, authenticated;
revoke all on function public.set_profile_traits(uuid, text[]) from public, anon;
grant execute on function public.set_profile_traits(uuid, text[]) to authenticated;
revoke all on function public.get_profile_traits(uuid) from public, anon;
grant execute on function public.get_profile_traits(uuid) to authenticated;
revoke all on function public.get_gift_fit(uuid, uuid) from public, anon;
grant execute on function public.get_gift_fit(uuid, uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Feed: im Tab "Freunde" auch eigene Profile ohne App wählbar
-- (ihre Wünsche + was sich Leute mit gleichem Steckbrief wünschen)
-- ---------------------------------------------------------------------------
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
