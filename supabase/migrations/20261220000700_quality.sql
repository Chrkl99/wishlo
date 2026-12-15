-- =============================================================================
-- Creator-Programm, Schritt 7: Qualitätskontrolle
--
-- * Melden mit Grund (neue Gründe für Videos, optional Freitext). Ab 3
--   Meldungen (verschiedene Profile) geht ein Video offline zurück in die
--   Prüfung – jetzt mit Prüfgrund "reported" und Eintrag im Moderationsprotokoll.
-- * Verhaltensdaten fürs Ranking: Sehdauer, schnelles Wegwischen, Abschlüsse
--   (je Aufruf), Likes, Merken, Teilen, Klicks, Meldungen (stündlich). Daraus ein
--   Qualitätswert je Video, der in den Feed einfließt. Die Zähler je Video sind
--   ohne Personenbezug; die persönliche Sehhistorie nur mit Einwilligung.
-- * Vorbereitet, nicht gebaut: KI-Prüfung, Vertrauensstufen, Verwarnungen
--   (siehe docs/DECISIONS.md). Hier nur Kennzahlen und Einstellungen dafür.
-- =============================================================================

insert into public.app_settings (key, value) values
  ('quick_skip_ms', '2000'::jsonb),             -- kürzer gesehen = schnell weggewischt
  ('quality_prior_views', '20'::jsonb),         -- Glättung für Videos mit wenigen Aufrufen
  ('quality_weights', '{"completion": 2.0, "skip": 2.0, "like": 10.0, "click": 10.0, "report": 0.5,
                        "prior_completion": 0.3, "prior_skip": 0.3, "prior_like": 0.05, "prior_click": 0.03}'::jsonb),
  -- vorbereitet: Vertrauensstufen (noch nicht aktiv)
  ('trust_auto_live_enabled', 'false'::jsonb),
  ('trust_auto_live_after', '10'::jsonb),
  ('trust_spot_check_percent', '10'::jsonb)
on conflict (key) do nothing;

update public.app_settings set value = value || '{"quality": 1.0}'::jsonb
where key = 'feed_weights' and not (value ? 'quality');

alter type public.video_reject_reason add value if not exists 'reported';

-- Freitext zur Meldung (z. B. bei "Sonstiges")
alter table public.reports
  add column details text check (char_length(details) <= 500);

-- ---------------------------------------------------------------------------
-- Ab Schwellwert offline: Prüfgrund und Protokoll
-- ---------------------------------------------------------------------------
create or replace function app.apply_report_threshold()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count int;
begin
  select count(distinct r.reporter_profile_id) into v_count
  from public.reports r
  where r.target_type = new.target_type and r.target_id = new.target_id
    and r.status in ('open', 'in_review');

  if v_count >= app.setting_int('report_hide_threshold', 3) then
    if new.target_type = 'comment' then
      update public.comments set status = 'hidden' where id = new.target_id and status = 'visible';
    elsif new.target_type = 'video' then
      update public.videos set status = 'review', review_reason = 'reported'
      where id = new.target_id and status = 'live';
      if found then
        update public.reports set status = 'in_review'
        where target_type = 'video' and target_id = new.target_id and status = 'open';
        insert into public.moderation_events (video_id, provider, verdict, reasons)
        values (new.target_id, 'reports', 'review',
                array(select distinct r.reason from public.reports r
                      where r.target_type = 'video' and r.target_id = new.target_id
                        and r.status in ('open', 'in_review')));
      end if;
    end if;
  end if;
  return null;
end;
$$;

-- ---------------------------------------------------------------------------
-- Verhaltensdaten je Video (ohne Personenbezug)
-- ---------------------------------------------------------------------------
create table public.video_stats (
  video_id      uuid primary key references public.videos (id) on delete cascade,
  views         integer not null default 0,
  watch_ms      bigint not null default 0,
  completions   integer not null default 0,
  quick_skips   integer not null default 0,
  likes         integer not null default 0,
  saves         integer not null default 0,
  shares        integer not null default 0,
  clicks        integer not null default 0,
  reports       integer not null default 0,
  quality_score real,
  updated_at    timestamptz not null default now()
);
alter table public.video_stats enable row level security;
revoke all on public.video_stats from anon, authenticated;

-- Aufruf melden. Zähler je Video immer (anonym); persönliche Sehhistorie
-- (für "schon gesehen" und Vorlieben) nur mit Einwilligung (p_personal).
drop function public.record_view(uuid, uuid, int, boolean);
create or replace function public.record_view(
  p_profile_id uuid,
  p_video_id   uuid,
  p_watch_ms   int,
  p_completed  boolean default false,
  p_personal   boolean default false
)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_ms   int := least(greatest(coalesce(p_watch_ms, 0), 0), 600000);
  v_done boolean := coalesce(p_completed, false);
begin
  if not app.is_profile_manager(p_profile_id) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if not app.can_view_video(p_video_id) or not app.video_fits_profile(p_video_id, p_profile_id) then
    raise exception 'video not found' using errcode = 'WL404';
  end if;

  insert into public.video_stats as s (video_id, views, watch_ms, completions, quick_skips)
  values (p_video_id, 1, v_ms, case when v_done then 1 else 0 end,
          case when not v_done and v_ms < app.setting_int('quick_skip_ms', 2000) then 1 else 0 end)
  on conflict (video_id) do update
    set views       = s.views + 1,
        watch_ms    = s.watch_ms + excluded.watch_ms,
        completions = s.completions + excluded.completions,
        quick_skips = s.quick_skips + excluded.quick_skips;

  if coalesce(p_personal, false) then
    insert into public.video_views as vv (profile_id, video_id, watch_ms, completed)
    values (p_profile_id, p_video_id, v_ms, v_done)
    on conflict (profile_id, video_id) do update
      set watch_ms     = least(vv.watch_ms + excluded.watch_ms, 3600000),
          view_count   = vv.view_count + 1,
          completed    = vv.completed or excluded.completed,
          last_seen_at = now();
  end if;
end;
$$;
revoke all on function public.record_view(uuid, uuid, int, boolean, boolean) from public, anon;
grant execute on function public.record_view(uuid, uuid, int, boolean, boolean) to authenticated;

-- Likes, Merken, Teilen, Klicks, Meldungen zählen und Qualitätswert berechnen.
-- Raten mit Glättung (Bayes): wenige Aufrufe -> nahe am Durchschnitt.
-- Wert ungefähr zwischen -3 und 3; 0 = durchschnittlich.
create or replace function app.refresh_video_stats()
returns integer
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  w jsonb := coalesce((select value from public.app_settings where key = 'quality_weights'), '{}');
  m float := app.setting_int('quality_prior_views', 20);
  n int;
begin
  insert into public.video_stats (video_id)
  select v.id from public.videos v where v.status = 'live'
  on conflict do nothing;

  update public.video_stats s set
    likes   = (select count(*) from public.reactions r where r.video_id = s.video_id and r.type = 'like'),
    saves   = (select count(*) from public.saves sv where sv.video_id = s.video_id),
    shares  = (select count(*) from public.video_shares sh where sh.video_id = s.video_id),
    clicks  = (select count(*) from public.clicks c where c.video_id = s.video_id),
    reports = (select count(distinct r.reporter_profile_id) from public.reports r
               where r.target_type = 'video' and r.target_id = s.video_id and r.status <> 'rejected'),
    updated_at = now()
  where exists (select 1 from public.videos v where v.id = s.video_id and v.status = 'live');
  get diagnostics n = row_count;

  update public.video_stats s set quality_score = greatest(least(
      ((s.completions + (w ->> 'prior_completion')::float * m) / (s.views + m) - (w ->> 'prior_completion')::float)
        * (w ->> 'completion')::float
    - ((s.quick_skips + (w ->> 'prior_skip')::float * m) / (s.views + m) - (w ->> 'prior_skip')::float)
        * (w ->> 'skip')::float
    + ((s.likes + (w ->> 'prior_like')::float * m) / (s.views + m) - (w ->> 'prior_like')::float)
        * (w ->> 'like')::float
    + ((s.clicks + (w ->> 'prior_click')::float * m) / (s.views + m) - (w ->> 'prior_click')::float)
        * (w ->> 'click')::float
    - s.reports * (w ->> 'report')::float
    , 3), -3)
  where exists (select 1 from public.videos v where v.id = s.video_id and v.status = 'live');
  return n;
end;
$$;
revoke all on function app.refresh_video_stats() from public, anon, authenticated;

select cron.schedule('video-stats', '7 * * * *', 'select app.refresh_video_stats()');

-- ---------------------------------------------------------------------------
-- Vorbereitet: Vertrauensstufen (nicht aktiv, nicht in der Prüfung verdrahtet)
-- Geeignet = mindestens trust_auto_live_after freigegebene Videos und keins,
-- das je wegen Meldungen offline ging oder nach Veröffentlichung entfernt wurde.
-- ---------------------------------------------------------------------------
create or replace function app.creator_trust(p_profile_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'approved_videos', coalesce(c.approved_videos, 0),
    'problem_videos', p.n,
    'eligible', coalesce(c.approved_videos, 0) >= app.setting_int('trust_auto_live_after', 10) and p.n = 0,
    'enabled', coalesce((select (value #>> '{}')::boolean from public.app_settings
                         where key = 'trust_auto_live_enabled'), false)
  )
  from (select count(distinct e.video_id)::int as n
        from public.moderation_events e
        join public.videos v on v.id = e.video_id
        where v.creator_profile_id = p_profile_id
          and (e.provider = 'reports' or (e.provider = 'admin' and e.verdict = 'reject'
                                          and v.published_at is not null))) p
  left join public.creators c on c.profile_id = p_profile_id;
$$;
revoke all on function app.creator_trust(uuid) from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Feed: Qualitätswert als weiteres Signal (Gewicht feed_weights.quality)
-- ---------------------------------------------------------------------------
create or replace function public.get_feed(
  p_profile_id uuid,
  p_tab        text default 'for_you',
  p_limit      int default 10,
  p_exclude    uuid[] default '{}',
  p_friend_id  uuid default null,
  p_budget     public.price_band[] default null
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
  owned                 boolean,
  saved                 boolean,
  earmarked             boolean,
  friend_profile_id     uuid,
  friend_name           text,
  friend_activity       text,
  score                 double precision,
  price_band            public.price_band,
  price_merchant        text,
  price_fetched_at      timestamptz,
  price_is_today        boolean,
  kind                  public.video_kind,
  brand                 text,
  discount_code         text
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
           case r.type when 'like' then 1.0 when 'owned' then 0.5 else -2.0 end as val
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
                          where r.profile_id = p_profile_id and r.product_id = c.product_id and r.type = 'like')
             then (w ->> 'seen_penalty')::float else 0 end
      as score,
      null::uuid as friend_id,
      null::text as activity
    from cand c
    where p_tab = 'for_you'
  ),
  friend_act as (
    select c.id, c.creator_profile_id as friend_id, coalesce(c.published_at, c.created_at) as at,
           'created'::text as activity
    from cand c join friends f on f.id = c.creator_profile_id
    where p_tab = 'friends'
    union all
    select c.id, r.profile_id, r.created_at, 'liked'
    from cand c
    join public.reactions r on r.video_id = c.id and r.type = 'like'
    join friends f on f.id = r.profile_id
    where p_tab = 'friends' and app.can_view_profile(r.profile_id)
    union all
    -- Bei einem bestimmten Freund: auch Wünsche, die er nicht über dieses
    -- Video geliked hat (neuestes Video zum Produkt)
    select x.id, x.profile_id, x.created_at, x.activity from (
      select distinct on (r.product_id) c.id, r.profile_id, r.created_at, 'liked'::text as activity
      from public.reactions r
      join cand c on c.product_id = r.product_id
      where p_tab = 'friends' and p_friend_id is not null
        and r.profile_id = p_friend_id and r.type = 'like'
      order by r.product_id, c.published_at desc nulls last
    ) x
  ),
  friends_tab as (
    select distinct on (fa.id) fa.id, extract(epoch from fa.at)::float as score, fa.friend_id, fa.activity
    from friend_act fa
    order by fa.id, fa.at desc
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
            where r.profile_id = p_profile_id and r.product_id = v.product_id and r.type = 'owned'),
    exists (select 1 from public.saves s where s.profile_id = p_profile_id and s.video_id = v.id),
    exists (select 1 from public.earmarks e where e.profile_id = v_main and e.product_id = v.product_id),
    fp.id, fp.name, p.activity,
    p.score,
    v.price_band, bp.merchant, bp.fetched_at,
    bp.fetched_at is not null and (bp.fetched_at at time zone 'Europe/Berlin')::date = app.berlin_today(),
    v.kind, v.brand, v.discount_code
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

-- ---------------------------------------------------------------------------
-- Prüf-Warteschlange: Meldungen mit Freitext, Prüfgrund (z. B. "reported")
-- und Kennzahlen zur Vertrauensstufe des Creators (vorbereitet)
-- ---------------------------------------------------------------------------
create or replace function public.admin_get_review_queue(p_limit integer default 100)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  return coalesce((
    select jsonb_agg(item || jsonb_build_object(
             'kind', v.kind, 'brand', v.brand, 'discount_code', v.discount_code,
             'review_reason', v.review_reason,
             'creator_trust', app.creator_trust(v.creator_profile_id),
             'reports', (select coalesce(jsonb_agg(jsonb_build_object('reason', r.reason, 'details', r.details,
                                                                      'created_at', r.created_at)
                                                   order by r.created_at desc), '[]'::jsonb)
                         from public.reports r
                         where r.target_type = 'video' and r.target_id = v.id
                           and r.status in ('open', 'in_review')))
           order by ord)
    from jsonb_array_elements(app.admin_get_review_queue_v1(p_limit)) with ordinality as q(item, ord)
    join public.videos v on v.id = (item ->> 'id')::uuid
  ), '[]'::jsonb);
end;
$$;
