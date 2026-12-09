-- =============================================================================
-- Meilenstein 4: Upload
--   * Videos entstehen nur über begin_video_upload (prüft Profil, Produkt,
--     Länge, Tags, Tageslimit); keine direkten Inserts aus der App
--   * Kürzen/Cover/Text-Overlay als Daten am Video (Mux schneidet, die App zeichnet)
--   * Moderationsergebnis mit Begründung (DSA) – Status setzt nur das Backend
--   * Produktsuche (Titel, Marke, EAN) für "Produkt verknüpfen"
-- =============================================================================

create extension if not exists pg_trgm with schema extensions;

insert into public.app_settings (key, value) values
  ('uploads_per_day', '10'::jsonb),
  ('upload_max_source_ms', '600000'::jsonb),     -- Quelle bis 10 min, Ergebnis max. 60 s
  ('product_links_per_day', '30'::jsonb)
on conflict (key) do nothing;

-- ---------------------------------------------------------------------------
-- Neue Felder an videos
-- ---------------------------------------------------------------------------
alter table public.videos
  add column overlay_text       text check (char_length(overlay_text) <= 80),
  add column trim_start_ms      integer check (trim_start_ms >= 0),
  add column trim_end_ms        integer,
  add column cover_time_ms      integer check (cover_time_ms >= 0),
  add column upload_id          text,           -- Mux Direct-Upload-ID
  add column moderation_reason  text,           -- Begründung bei review/removed (für den Creator)
  add column moderated_at       timestamptz,
  add constraint video_trim_range check (
    trim_start_ms is null or trim_end_ms is null
    or (trim_end_ms - trim_start_ms between 1000 and 60000)
  ),
  add constraint video_tags_limit check (cardinality(tags) <= 10);

-- Verlauf aller Moderationsentscheidungen (nur Backend; Admin-Ansicht in M9)
create table public.moderation_events (
  id         uuid primary key default gen_random_uuid(),
  video_id   uuid not null references public.videos (id) on delete cascade,
  provider   text not null,
  verdict    text not null check (verdict in ('ok', 'review', 'reject')),
  reasons    text[] not null default '{}',
  created_at timestamptz not null default now()
);
create index moderation_events_video_idx on public.moderation_events (video_id, created_at desc);
alter table public.moderation_events enable row level security;
-- keine Policies: nur Service-Rolle

-- Produkte, die über einen Link angelegt wurden
create unique index products_source_url_unique on public.products (source_url) where source_url is not null;
create index products_title_trgm_idx on public.products using gin (lower(title) extensions.gin_trgm_ops);

-- ---------------------------------------------------------------------------
-- Schreibschutz: Status-, Stream- und Moderationsfelder setzt nur das Backend.
-- Ändert der Creator Text oder Tags eines sichtbaren Videos, wird es neu geprüft.
-- ---------------------------------------------------------------------------
drop policy "upload video" on public.videos;

create or replace function app.guard_video_write()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if app.is_client_call() then
    if tg_op = 'INSERT' then
      -- Nur noch über begin_video_upload (security definer, kein Client-Aufruf)
      raise exception 'videos are created via begin_video_upload'
        using errcode = 'insufficient_privilege';
    end if;
    if new.status is distinct from old.status
       or new.published_at is distinct from old.published_at
       or new.stream_id is distinct from old.stream_id
       or new.playback_id is distinct from old.playback_id
       or new.thumbnail_url is distinct from old.thumbnail_url
       or new.duration_ms is distinct from old.duration_ms
       or new.upload_id is distinct from old.upload_id
       or new.moderation_reason is distinct from old.moderation_reason
       or new.moderated_at is distinct from old.moderated_at
       or new.trim_start_ms is distinct from old.trim_start_ms
       or new.trim_end_ms is distinct from old.trim_end_ms
       or new.cover_time_ms is distinct from old.cover_time_ms
       or new.is_ad is distinct from old.is_ad and old.is_ad
       or new.creator_profile_id is distinct from old.creator_profile_id then
      raise exception 'video status and stream fields are managed by the backend'
        using errcode = 'insufficient_privilege';
    end if;
    if old.status = 'live' and (
         new.caption is distinct from old.caption
         or new.overlay_text is distinct from old.overlay_text
         or new.tags is distinct from old.tags
         or new.product_id is distinct from old.product_id) then
      new.status := 'review';
      new.moderation_reason := 'edited';
    end if;
  end if;
  return new;
end;
$$;

-- ---------------------------------------------------------------------------
-- Tags säubern: klein, ohne #, ohne Leerzeichen, eindeutig, max. 10 × 30 Zeichen
-- ---------------------------------------------------------------------------
create or replace function app.clean_tags(p_tags text[])
returns text[]
language sql
immutable
set search_path = ''
as $$
  select coalesce(array_agg(t order by first_pos), '{}')
  from (
    select t, min(pos) as first_pos
    from (
      select left(regexp_replace(lower(btrim(raw)), '^#+|\s+', '', 'g'), 30) as t, pos
      from unnest(coalesce(p_tags, '{}')) with ordinality as u(raw, pos)
    ) x
    where t <> ''
    group by t
  ) y;
$$;

-- ---------------------------------------------------------------------------
-- Upload beginnen: prüft alles und legt das Video als "processing" an.
-- Aufruf durch die Edge Function create-upload mit dem JWT des Nutzers.
-- ---------------------------------------------------------------------------
create or replace function public.begin_video_upload(
  p_product_id     uuid,
  p_source_ms      integer,
  p_trim_start_ms  integer default 0,
  p_trim_end_ms    integer default null,
  p_cover_time_ms  integer default null,
  p_caption        text default null,
  p_overlay_text   text default null,
  p_category_slug  text default null,
  p_occasions      public.occasion[] default '{}',
  p_age_groups     public.age_group[] default '{}',
  p_price_range    public.price_range default null,
  p_tags           text[] default '{}',
  p_is_ad          boolean default false
)
returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me    uuid := app.my_main_profile_id();
  v_start int := coalesce(p_trim_start_ms, 0);
  v_end   int := coalesce(p_trim_end_ms, p_source_ms);
  v_tags  text[] := app.clean_tags(p_tags);
  v_id    uuid;
begin
  if v_me is null or not exists (
    select 1 from public.profiles where id = v_me and onboarded_at is not null
  ) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if not exists (select 1 from public.products where id = p_product_id) then
    raise exception 'product not found' using errcode = 'WL404';
  end if;
  if p_source_ms is null or p_source_ms < 1000
     or p_source_ms > app.setting_int('upload_max_source_ms', 600000) then
    raise exception 'invalid source length' using errcode = '22023', hint = 'duration';
  end if;
  if v_start < 0 or v_end > p_source_ms or v_end - v_start < 1000 or v_end - v_start > 60000 then
    raise exception 'clip must be 1–60 s' using errcode = '22023', hint = 'trim';
  end if;
  if p_cover_time_ms is not null and (p_cover_time_ms < v_start or p_cover_time_ms > v_end) then
    raise exception 'cover outside clip' using errcode = '22023', hint = 'cover';
  end if;
  if char_length(btrim(coalesce(p_caption, ''))) > 300 then
    raise exception 'caption too long' using errcode = '22023', hint = 'caption';
  end if;
  if char_length(btrim(coalesce(p_overlay_text, ''))) > 80 then
    raise exception 'overlay too long' using errcode = '22023', hint = 'overlay';
  end if;
  if cardinality(v_tags) > 10 then
    raise exception 'too many tags' using errcode = '22023', hint = 'tags';
  end if;
  if p_category_slug is not null
     and not exists (select 1 from public.categories where slug = p_category_slug) then
    raise exception 'unknown category' using errcode = '22023', hint = 'category';
  end if;
  if (select count(*) from public.videos
      where creator_profile_id = v_me and created_at > now() - interval '1 day')
     >= app.setting_int('uploads_per_day', 10) then
    raise exception 'too many uploads' using errcode = 'WL429';
  end if;

  insert into public.videos (
    creator_profile_id, product_id, caption, overlay_text, category_slug, occasions, age_groups,
    price_range, tags, is_ad, status, trim_start_ms, trim_end_ms, cover_time_ms
  ) values (
    v_me, p_product_id, nullif(btrim(p_caption), ''), nullif(btrim(p_overlay_text), ''),
    coalesce(p_category_slug, (select category_slug from public.products where id = p_product_id)),
    coalesce(p_occasions, '{}'), coalesce(p_age_groups, '{}'), p_price_range, v_tags,
    coalesce(p_is_ad, false), 'processing',
    case when v_start = 0 and v_end = p_source_ms then null else v_start end,
    case when v_start = 0 and v_end = p_source_ms then null else v_end end,
    p_cover_time_ms
  )
  returning id into v_id;
  return v_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Moderationsergebnis anwenden (nur Backend): ok -> live, review -> review,
-- reject -> removed. Mit Begründung für den Creator und Verlauf.
-- ---------------------------------------------------------------------------
create or replace function public.apply_moderation(
  p_video_id uuid, p_provider text, p_verdict text, p_reasons text[] default '{}'
)
returns public.video_status
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_status public.video_status;
begin
  if p_verdict not in ('ok', 'review', 'reject') then
    raise exception 'unknown verdict' using errcode = '22023', hint = 'verdict';
  end if;
  insert into public.moderation_events (video_id, provider, verdict, reasons)
  values (p_video_id, p_provider, p_verdict, coalesce(p_reasons, '{}'));

  update public.videos v set
    status = case p_verdict when 'ok' then 'live' when 'review' then 'review' else 'removed' end::public.video_status,
    published_at = case when p_verdict = 'ok' then coalesce(v.published_at, now()) else v.published_at end,
    moderation_reason = case when p_verdict = 'ok' then null
                             else array_to_string(coalesce(p_reasons, '{}'), ', ') end,
    moderated_at = now()
  where v.id = p_video_id and v.status <> 'removed'
  returning v.status into v_status;

  if not found then
    raise exception 'video not found' using errcode = 'WL404';
  end if;
  return v_status;
end;
$$;

-- ---------------------------------------------------------------------------
-- Produktsuche: Titel/Marke (ohne Akzente, Teilwörter) oder EAN
-- ---------------------------------------------------------------------------
create or replace function public.search_products(p_query text)
returns table (
  id               uuid,
  title            text,
  brand            text,
  gtin             text,
  category_slug    text,
  image_url        text,
  price_from_cents integer
)
language sql
stable
security definer
set search_path = ''
as $$
  with q as (
    select btrim(coalesce(p_query, '')) as raw,
           extensions.unaccent(lower(btrim(coalesce(p_query, '')))) as norm
  )
  select p.id, p.title, p.brand, p.gtin, p.category_slug, p.image_url, bp.total_cents
  from public.products p, q
  left join lateral (
    select b.total_cents from public.product_best_prices b
    where b.product_id = p.id and b.country = 'DE'
  ) bp on true
  where app.my_main_profile_id() is not null
    and char_length(q.raw) >= 2
    and (
      (q.raw ~ '^[0-9]{8,14}$' and p.gtin = q.raw)
      or extensions.unaccent(lower(p.title)) like '%' || q.norm || '%'
      or extensions.unaccent(lower(coalesce(p.brand, ''))) like '%' || q.norm || '%'
    )
  order by (p.gtin = q.raw) desc nulls last,
           (extensions.unaccent(lower(p.title)) like q.norm || '%') desc,
           p.title
  limit 20;
$$;

-- Tageslimit für Produkt-Links (Edge Function product-from-link prüft hierüber)
create table public.product_link_requests (
  id         uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles (id) on delete cascade,
  url        text not null,
  created_at timestamptz not null default now()
);
create index product_link_requests_profile_idx on public.product_link_requests (profile_id, created_at desc);
alter table public.product_link_requests enable row level security;

create or replace function public.register_product_link_request(p_url text)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me uuid := app.my_main_profile_id();
begin
  if v_me is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if p_url is null or p_url !~* '^https?://' or char_length(p_url) > 2000 then
    raise exception 'invalid url' using errcode = '22023', hint = 'url';
  end if;
  if (select count(*) from public.product_link_requests
      where profile_id = v_me and created_at > now() - interval '1 day')
     >= app.setting_int('product_links_per_day', 30) then
    raise exception 'too many product links' using errcode = 'WL429';
  end if;
  insert into public.product_link_requests (profile_id, url) values (v_me, p_url);
end;
$$;

-- ---------------------------------------------------------------------------
-- Rechte
-- ---------------------------------------------------------------------------
revoke all on function public.begin_video_upload(uuid, integer, integer, integer, integer, text, text, text,
  public.occasion[], public.age_group[], public.price_range, text[], boolean) from public, anon;
grant execute on function public.begin_video_upload(uuid, integer, integer, integer, integer, text, text, text,
  public.occasion[], public.age_group[], public.price_range, text[], boolean) to authenticated;

revoke all on function public.apply_moderation(uuid, text, text, text[]) from public, anon, authenticated;
grant execute on function public.apply_moderation(uuid, text, text, text[]) to service_role;

revoke all on function public.search_products(text) from public, anon;
grant execute on function public.search_products(text) to authenticated;

revoke all on function public.register_product_link_request(text) from public, anon;
grant execute on function public.register_product_link_request(text) to authenticated;

grant execute on function app.clean_tags(text[]) to authenticated, service_role;


-- ---------------------------------------------------------------------------
-- Feed liefert zusätzlich den Text-Overlay (Rückgabetyp ändert sich -> neu anlegen)
-- ---------------------------------------------------------------------------
drop function public.get_feed(uuid, text, int, uuid[]);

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

revoke all on function public.get_feed(uuid, text, int, uuid[]) from public, anon;
grant execute on function public.get_feed(uuid, text, int, uuid[]) to authenticated;
