-- =============================================================================
-- Meilenstein 3: Video-Feed
--   * Aufrufe (Verweildauer) und Teilen als Signale
--   * Regelbasierte Feed-Gewichtung in Postgres (Gewichte in app_settings)
--   * Kinderprofil: nur passende Altersgruppe, keine Werbung – im Backend erzwungen
--   * Reaktionen schließen sich gegenseitig aus (like / owned / not_interested)
--   * Kommentare mit Ratenbegrenzung, Melden mit automatischem Ausblenden
-- =============================================================================

insert into public.app_settings (key, value) values
  ('feed_weights', '{
     "interest": 3.0,
     "category_affinity": 1.0,
     "price_affinity": 0.5,
     "creator_affinity": 1.0,
     "friend_creator": 2.0,
     "popularity": 0.6,
     "freshness": 2.0,
     "freshness_days": 7,
     "seen_penalty": 4.0
   }'::jsonb),
  ('comments_per_hour', '30'::jsonb),
  ('reports_per_day', '20'::jsonb),
  ('report_hide_threshold', '3'::jsonb)
on conflict (key) do nothing;

-- ---------------------------------------------------------------------------
-- Signale: Aufrufe/Verweildauer und Teilen. Schreiben nur per RPC.
-- ---------------------------------------------------------------------------
create table public.video_views (
  profile_id    uuid not null references public.profiles (id) on delete cascade,
  video_id      uuid not null references public.videos (id) on delete cascade,
  watch_ms      integer not null default 0 check (watch_ms >= 0),
  view_count    integer not null default 1 check (view_count >= 1),
  completed     boolean not null default false,
  first_seen_at timestamptz not null default now(),
  last_seen_at  timestamptz not null default now(),
  primary key (profile_id, video_id)
);
create index video_views_video_idx on public.video_views (video_id);

create table public.video_shares (
  id         uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles (id) on delete cascade,
  video_id   uuid not null references public.videos (id) on delete cascade,
  channel    text not null default 'external' check (channel in ('external', 'chat')),
  created_at timestamptz not null default now()
);
create index video_shares_video_idx on public.video_shares (video_id);
create index video_shares_profile_idx on public.video_shares (profile_id, created_at desc);

alter table public.video_views enable row level security;
alter table public.video_shares enable row level security;

create policy "own views" on public.video_views
  for select to authenticated using (app.is_profile_manager(profile_id));
create policy "own shares" on public.video_shares
  for select to authenticated using (app.is_profile_manager(profile_id));

create index reactions_profile_idx on public.reactions (profile_id, type);
create index comments_profile_idx on public.comments (profile_id, created_at desc);
create unique index reports_once_per_target
  on public.reports (reporter_profile_id, target_type, target_id);
create index reports_target_idx on public.reports (target_type, target_id);

-- ---------------------------------------------------------------------------
-- Hilfsfunktionen
-- ---------------------------------------------------------------------------
create or replace function app.setting_int(p_key text, p_default int)
returns int
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((select (value #>> '{}')::int from public.app_settings where key = p_key), p_default);
$$;

-- Darf dieses Profil dieses Video sehen? Kinder: nur passende Altersgruppe, keine Werbung.
create or replace function app.video_fits_profile(p_video_id uuid, p_profile_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.videos v, public.profiles p
    where v.id = p_video_id and p.id = p_profile_id
      and (
        p.type = 'main'
        or (p.age_group is not null and p.age_group = any (v.age_groups) and not v.is_ad)
      )
  );
$$;

-- Akzeptierte Freunde eines Hauptprofils
create or replace function app.friend_ids(p_profile_id uuid)
returns setof uuid
language sql
stable
security definer
set search_path = ''
as $$
  select case when f.profile_a = p_profile_id then f.profile_b else f.profile_a end
  from public.friendships f
  where f.status = 'accepted' and (f.profile_a = p_profile_id or f.profile_b = p_profile_id);
$$;

-- ---------------------------------------------------------------------------
-- Reaktionen: Kinder nur auf passende Videos/Produkte; Typen schließen sich aus
-- ---------------------------------------------------------------------------
create or replace function app.guard_reaction()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if app.is_client_call() then
    if new.video_id is not null then
      if not app.can_view_video(new.video_id)
         or not app.video_fits_profile(new.video_id, new.profile_id)
         or not exists (select 1 from public.videos v
                        where v.id = new.video_id and v.product_id = new.product_id) then
        raise exception 'video not available for this profile' using errcode = 'WL404';
      end if;
    elsif exists (
      select 1 from public.profiles p, public.products pr
      where p.id = new.profile_id and pr.id = new.product_id
        and p.type = 'child' and pr.age_group is not null
        and pr.age_group is distinct from p.age_group
    ) then
      raise exception 'product not available for this profile' using errcode = 'WL404';
    end if;
  end if;
  return new;
end;
$$;
create trigger reactions_guard before insert on public.reactions
  for each row execute function app.guard_reaction();

-- Like, "hab ich schon" und "nicht mein Ding" schließen sich aus. Läuft nach dem
-- Guard; Löschen eines Likes entfernt per Trigger auch den Wunschlisten-Eintrag.
create or replace function app.reaction_exclusive()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.reactions r
  where r.profile_id = new.profile_id and r.product_id = new.product_id and r.type <> new.type;
  return new;
end;
$$;
create trigger reactions_exclusive before insert on public.reactions
  for each row execute function app.reaction_exclusive();

-- ---------------------------------------------------------------------------
-- Kommentare: Ratenbegrenzung (gilt auch für direkte Inserts)
-- ---------------------------------------------------------------------------
create or replace function app.limit_comments()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if app.is_client_call() then
    new.body := btrim(new.body);
    if (select count(*) from public.comments c
        where c.profile_id = new.profile_id and c.created_at > now() - interval '1 hour')
       >= app.setting_int('comments_per_hour', 30) then
      raise exception 'too many comments' using errcode = 'WL429';
    end if;
  end if;
  return new;
end;
$$;
create trigger comments_limit before insert on public.comments
  for each row execute function app.limit_comments();

-- ---------------------------------------------------------------------------
-- Melden: Tageslimit; ab Schwelle wird ausgeblendet und landet in der Prüfung
-- ---------------------------------------------------------------------------
create or replace function app.limit_reports()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if app.is_client_call() then
    new.reason := btrim(new.reason);
    if (select count(*) from public.reports r
        where r.reporter_profile_id = new.reporter_profile_id
          and r.created_at > now() - interval '1 day')
       >= app.setting_int('reports_per_day', 20) then
      raise exception 'too many reports' using errcode = 'WL429';
    end if;
  end if;
  return new;
end;
$$;
create trigger reports_limit before insert on public.reports
  for each row execute function app.limit_reports();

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
      update public.videos set status = 'review' where id = new.target_id and status = 'live';
    end if;
  end if;
  return null;
end;
$$;
create trigger reports_threshold after insert on public.reports
  for each row execute function app.apply_report_threshold();

-- ---------------------------------------------------------------------------
-- Feed
-- ---------------------------------------------------------------------------
create or replace function public.get_feed(
  p_profile_id uuid,
  p_tab        text default 'for_you',
  p_limit      int default 10,
  p_exclude    uuid[] default '{}'
)
returns table (
  video_id              uuid,
  playback_id           text,
  thumbnail_url         text,
  duration_ms           integer,
  caption               text,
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
  score                 double precision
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
      and not exists (
        select 1 from public.reactions r
        where r.profile_id = p_profile_id and r.product_id = v.product_id
          and r.type in ('owned', 'not_interested'))
      and not exists (
        select 1 from public.reports rp
        where rp.reporter_profile_id = v_main and rp.target_type = 'video' and rp.target_id = v.id)
  ),
  -- Signale des aktiven Profils: Kategorie, Preisspanne, Creator
  signals as (
    select coalesce(v.category_slug, pr.category_slug) as cat, v.price_range as pr_range,
           v.creator_profile_id as creator,
           case r.type when 'like' then 1.0 when 'owned' then 0.5 else -2.0 end as val
    from public.reactions r
    join public.products pr on pr.id = r.product_id
    left join public.videos v on v.id = r.video_id
    where r.profile_id = p_profile_id
    union all
    select v.category_slug, v.price_range, v.creator_profile_id, 1.0
    from public.saves s join public.videos v on v.id = s.video_id
    where s.profile_id = p_profile_id
    union all
    select v.category_slug, v.price_range, v.creator_profile_id, 1.0
    from public.video_shares sh join public.videos v on v.id = sh.video_id
    where sh.profile_id = p_profile_id
    union all
    -- Verweildauer: bis 0,5 für ganz angesehen
    select v.category_slug, v.price_range, v.creator_profile_id,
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
    select app.friend_ids(v_main) as id
  ),
  for_you as (
    select c.id,
      (case when exists (select 1 from public.profile_interests pi
                         where pi.profile_id = p_profile_id and pi.category_slug = c.category_slug)
            then (w ->> 'interest')::float else 0 end)
      + coalesce((select a from aff_cat where cat = c.category_slug), 0) * (w ->> 'category_affinity')::float
      + coalesce((select a from aff_price where pr_range = c.price_range), 0) * (w ->> 'price_affinity')::float
      + coalesce((select a from aff_creator where creator = c.creator_profile_id), 0) * (w ->> 'creator_affinity')::float
      + case when c.creator_profile_id in (select id from friends) then (w ->> 'friend_creator')::float else 0 end
      + ln(1 + (select count(*) from public.reactions r
                where r.video_id = c.id and r.type = 'like'
                  and r.created_at > now() - interval '30 days'))
        * (w ->> 'popularity')::float
      + exp(- extract(epoch from (now() - coalesce(c.published_at, c.created_at))) / 86400.0
            / greatest((w ->> 'freshness_days')::float, 1))
        * (w ->> 'freshness')::float
      -- schon gesehen oder schon auf der Wunschliste: nach hinten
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
  -- Freunde: eigene Videos von Freunden und Videos, die Freunde geliked haben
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
    v.id, v.playback_id, v.thumbnail_url, v.duration_ms, v.caption, v.is_ad, v.category_slug,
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
    p.score
  from picked p
  join public.videos v on v.id = p.id
  join public.profiles cp on cp.id = v.creator_profile_id
  join public.products pr on pr.id = v.product_id
  left join public.product_best_prices bp on bp.product_id = pr.id and bp.country = 'DE'
  left join public.profiles fp on fp.id = p.friend_id
  order by p.score desc, v.id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Aufrufe und Teilen
-- ---------------------------------------------------------------------------
create or replace function public.record_view(
  p_profile_id uuid, p_video_id uuid, p_watch_ms int, p_completed boolean default false
)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  if not app.is_profile_manager(p_profile_id) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if not app.can_view_video(p_video_id) or not app.video_fits_profile(p_video_id, p_profile_id) then
    raise exception 'video not found' using errcode = 'WL404';
  end if;
  insert into public.video_views as vv (profile_id, video_id, watch_ms, completed)
  values (p_profile_id, p_video_id, least(greatest(coalesce(p_watch_ms, 0), 0), 600000),
          coalesce(p_completed, false))
  on conflict (profile_id, video_id) do update
    set watch_ms     = least(vv.watch_ms + excluded.watch_ms, 3600000),
        view_count   = vv.view_count + 1,
        completed    = vv.completed or excluded.completed,
        last_seen_at = now();
end;
$$;

create or replace function public.record_share(p_profile_id uuid, p_video_id uuid, p_channel text default 'external')
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  if not app.is_profile_manager(p_profile_id) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if not app.can_view_video(p_video_id) or not app.video_fits_profile(p_video_id, p_profile_id) then
    raise exception 'video not found' using errcode = 'WL404';
  end if;
  if (select count(*) from public.video_shares
      where profile_id = p_profile_id and created_at > now() - interval '1 hour') >= 100 then
    return;  -- Signal nicht aufblähen; Teilen selbst passiert im Gerät
  end if;
  insert into public.video_shares (profile_id, video_id, channel)
  values (p_profile_id, p_video_id, coalesce(p_channel, 'external'));
end;
$$;

-- ---------------------------------------------------------------------------
-- Kommentare lesen (flach; Antworten haben parent_id). Ohne Blockierte und
-- ohne von mir Gemeldete ("Ausblenden").
-- ---------------------------------------------------------------------------
create or replace function public.get_comments(p_video_id uuid)
returns table (
  id                   uuid,
  parent_id            uuid,
  body                 text,
  created_at           timestamptz,
  author_profile_id    uuid,
  author_name          text,
  author_handle        text,
  author_avatar_url    text,
  author_avatar_preset text,
  like_count           integer,
  liked_by_me          boolean,
  is_mine              boolean,
  can_delete           boolean,
  by_creator           boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  v_me uuid := app.my_main_profile_id();
begin
  if v_me is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if not app.can_view_video(p_video_id) then
    raise exception 'video not found' using errcode = 'WL404';
  end if;

  return query
  select c.id, c.parent_id, c.body, c.created_at,
         p.id, p.name, p.handle::text, p.avatar_url, p.avatar_preset,
         (select count(*) from public.comment_likes cl where cl.comment_id = c.id)::int,
         exists (select 1 from public.comment_likes cl where cl.comment_id = c.id and cl.profile_id = v_me),
         c.profile_id = v_me,
         c.profile_id = v_me or v.creator_profile_id = v_me,
         c.profile_id = v.creator_profile_id
  from public.comments c
  join public.videos v on v.id = c.video_id
  join public.profiles p on p.id = c.profile_id
  where c.video_id = p_video_id
    and c.status = 'visible'
    and not app.is_blocked_between(v_me, c.profile_id)
    and not exists (
      select 1 from public.reports r
      where r.reporter_profile_id = v_me and r.target_type = 'comment' and r.target_id = c.id)
  order by c.parent_id nulls first, c.created_at
  limit 500;
end;
$$;

-- ---------------------------------------------------------------------------
-- Rechte: nur angemeldete Nutzer
-- ---------------------------------------------------------------------------
revoke all on function public.get_feed(uuid, text, int, uuid[]) from public, anon;
revoke all on function public.record_view(uuid, uuid, int, boolean) from public, anon;
revoke all on function public.record_share(uuid, uuid, text) from public, anon;
revoke all on function public.get_comments(uuid) from public, anon;
grant execute on function public.get_feed(uuid, text, int, uuid[]) to authenticated;
grant execute on function public.record_view(uuid, uuid, int, boolean) to authenticated;
grant execute on function public.record_share(uuid, uuid, text) to authenticated;
grant execute on function public.get_comments(uuid) to authenticated;
grant execute on function app.setting_int(text, int) to authenticated;
grant execute on function app.video_fits_profile(uuid, uuid) to authenticated;
grant execute on function app.friend_ids(uuid) to authenticated;
