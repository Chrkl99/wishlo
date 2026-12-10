-- =============================================================================
-- Suche, Produktseite, Freunde-Feed pro Person, Vormerkungen mit Profil,
-- Einschätzung "Könnte das passen?" und Zufriedenheit bei "Hab ich".
-- =============================================================================

-- ---------------------------------------------------------------------------
-- Zufriedenheit mit Dingen, die man schon hat (nur bei "owned")
-- ---------------------------------------------------------------------------
alter table public.reactions
  add column satisfaction text check (satisfaction in ('happy', 'okay', 'unhappy')),
  add constraint satisfaction_only_owned check (satisfaction is null or type = 'owned');

create or replace function public.rate_owned(p_profile_id uuid, p_product_id uuid, p_rating text)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  if app.my_main_profile_id() is null or not app.is_profile_manager(p_profile_id) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if p_rating is not null and p_rating not in ('happy', 'okay', 'unhappy') then
    raise exception 'invalid rating' using errcode = '22023', hint = 'rating';
  end if;
  update public.reactions set satisfaction = p_rating
  where profile_id = p_profile_id and product_id = p_product_id and type = 'owned';
  if not found then
    raise exception 'not owned' using errcode = 'WL404';
  end if;
end;
$$;

-- "Hab ich schon" liefert jetzt auch die Bewertung
drop function public.get_owned_products(uuid);
create or replace function public.get_owned_products(p_profile_id uuid)
returns table (product_id uuid, title text, brand text, image_url text, category_slug text,
               created_at timestamptz, satisfaction text)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
begin
  if app.my_main_profile_id() is null or not app.can_view_profile(p_profile_id) then
    raise exception 'profile not found' using errcode = 'WL404';
  end if;
  return query
  select pr.id, pr.title, pr.brand, pr.image_url, pr.category_slug, r.created_at, r.satisfaction
  from public.reactions r
  join public.products pr on pr.id = r.product_id
  where r.profile_id = p_profile_id and r.type = 'owned'
  order by r.created_at desc
  limit 500;
end;
$$;

-- ---------------------------------------------------------------------------
-- Vormerkungen nur für Profile, die man sehen darf (Freunde, öffentlich,
-- eigene Kinder). Sonst ließe sich über Vormerkungen nach Profilen raten.
-- ---------------------------------------------------------------------------
create or replace function app.check_earmark_target()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if app.is_client_call() and new.for_profile_id is not null
     and (tg_op = 'INSERT' or new.for_profile_id is distinct from old.for_profile_id) then
    if new.for_profile_id = new.profile_id or not app.can_view_profile(new.for_profile_id) then
      raise exception 'profile not found' using errcode = 'WL404';
    end if;
  end if;
  if app.is_client_call() and tg_op = 'UPDATE'
     and (new.product_id is distinct from old.product_id or new.profile_id is distinct from old.profile_id) then
    raise exception 'only the person can change' using errcode = 'insufficient_privilege';
  end if;
  return new;
end;
$$;
create trigger earmarks_target before insert or update on public.earmarks
  for each row execute function app.check_earmark_target();

-- Alle eigenen Vormerkungen (für die Übersicht und "Deine Vormerkungen für …")
create or replace function public.get_my_earmarks()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', e.id,
    'product_id', pr.id,
    'product_title', pr.title,
    'product_brand', pr.brand,
    'product_image_url', pr.image_url,
    'price_from_cents', bp.total_cents,
    'currency', bp.currency,
    'video_id', e.video_id,
    'thumbnail_url', v.thumbnail_url,
    'for_profile_id', case when fp.id is not null and app.can_view_profile(fp.id) then fp.id end,
    'for_name', case when fp.id is not null and app.can_view_profile(fp.id) then fp.name else e.for_label end,
    'for_avatar_url', case when app.can_view_profile(fp.id) then fp.avatar_url end,
    'for_avatar_preset', case when app.can_view_profile(fp.id) then fp.avatar_preset end,
    'created_at', e.created_at
  ) order by e.created_at desc), '[]'::jsonb)
  from public.earmarks e
  join public.products pr on pr.id = e.product_id
  left join public.videos v on v.id = e.video_id
  left join public.profiles fp on fp.id = e.for_profile_id
  left join public.product_best_prices bp on bp.product_id = pr.id and bp.country = 'DE'
  where e.profile_id = app.my_main_profile_id();
$$;

-- Freie Vormerkung ("Mama") nachträglich mit dem echten Profil verknüpfen.
-- Gibt es für das Produkt schon eine Vormerkung für dieses Profil, wird zusammengelegt.
create or replace function public.link_earmark(p_earmark_id uuid, p_profile_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me uuid := app.my_main_profile_id();
  e public.earmarks;
begin
  select * into e from public.earmarks where id = p_earmark_id and profile_id = v_me;
  if not found then
    raise exception 'earmark not found' using errcode = 'WL404';
  end if;
  if p_profile_id is null or p_profile_id = v_me or not app.can_view_profile(p_profile_id) then
    raise exception 'profile not found' using errcode = 'WL404';
  end if;
  if exists (select 1 from public.earmarks x
             where x.profile_id = v_me and x.product_id = e.product_id
               and x.for_profile_id = p_profile_id and x.id <> e.id) then
    delete from public.earmarks where id = e.id;
  else
    update public.earmarks set for_profile_id = p_profile_id, for_label = null where id = e.id;
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Einschätzung: Könnte das Produkt der Person gefallen?
-- Nutzt nur, was der Fragende ohnehin sehen darf: Likes, "hab ich" (mit
-- Bewertung), sichtbare Wunschlisten, Interessen, Altersgruppe.
-- "Nicht mein Ding" und Gespeichertes bleiben privat und fließen nicht ein.
-- ---------------------------------------------------------------------------
insert into public.app_settings (key, value) values
  ('gift_fit', '{"min_signals": 3, "good": 3, "maybe": 1}'::jsonb)
on conflict (key) do nothing;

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
             where r.profile_id = t.id and r.product_id = pr.id and r.type = 'like')
     or exists (select 1 from public.wishlist_items wi
                join public.wishlists w on w.id = wi.wishlist_id
                where w.profile_id = t.id and wi.product_id = pr.id
                  and (wi.hidden = false or app.is_profile_manager(t.id))
                  and app.can_view_wishlist(w.id)) then
    return jsonb_build_object('verdict', 'wished', 'name', t.name, 'reasons', '[]'::jsonb);
  end if;

  -- Wie viel wissen wir überhaupt?
  select count(*) into v_signals from public.reactions r
  where r.profile_id = t.id and r.type in ('like', 'owned');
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
    select count(*) into v_same
    from public.reactions r join public.products p2 on p2.id = r.product_id
    where r.profile_id = t.id and p2.id <> pr.id
      and (r.type = 'like' or (r.type = 'owned' and coalesce(r.satisfaction, 'happy') <> 'unhappy'))
      and coalesce(p2.category_slug, (select v.category_slug from public.videos v where v.id = r.video_id)) = v_cat;
    if v_same > 0 then
      v_score := v_score + least(v_same, 3);
      reasons := reasons || jsonb_build_object('code', 'similar_likes', 'count', v_same, 'category', v_cat);
    end if;
  end if;

  if pr.brand is not null then
    select count(*) into v_brand
    from public.reactions r join public.products p2 on p2.id = r.product_id
    where r.profile_id = t.id and p2.id <> pr.id and r.type in ('like', 'owned')
      and lower(p2.brand) = lower(pr.brand);
    if v_brand > 0 then
      v_score := v_score + 1;
      reasons := reasons || jsonb_build_object('code', 'brand', 'brand', pr.brand);
    end if;
  end if;

  -- Wie zufrieden sind andere, die es haben? (anonym, erst ab 3 Bewertungen)
  select count(*) filter (where satisfaction = 'happy'), count(*) filter (where satisfaction is not null)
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

-- ---------------------------------------------------------------------------
-- Suche
-- ---------------------------------------------------------------------------
create or replace function app.search_norm(p text)
returns text
language sql
immutable
set search_path = ''
as $$
  select replace(replace(replace(extensions.unaccent(lower(btrim(coalesce(p, '')))), '\', '\\'), '%', '\%'), '_', '\_');
$$;

-- Personen: wie search_profiles (Freunde, öffentliche und Freunde-Profile zum
-- Anfragen), dazu die eigenen Kinderprofile. Kinder anderer nie.
create or replace function public.search_people(p_query text)
returns table (
  profile_id uuid,
  type public.profile_type,
  name text,
  handle text,
  avatar_url text,
  avatar_preset text,
  relation text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_me uuid := app.my_main_profile_id();
  v_q text := app.search_norm(ltrim(btrim(coalesce(p_query, '')), '@'));
begin
  if v_me is null or char_length(v_q) < 2 then
    return;
  end if;
  return query
    select x.id, x.type, x.name, x.handle, x.avatar_url, x.avatar_preset, x.relation
    from (
      select p.id, p.type, p.name, p.handle::text as handle, p.avatar_url, p.avatar_preset,
             case when p.type = 'child' then 'own_child' else app.relation_to(p.id) end as relation,
             (p.handle::text = v_q) as exact,
             (p.handle::text like v_q || '%' or extensions.unaccent(lower(p.name)) like v_q || '%') as prefix
      from public.profiles p
      where p.id <> v_me
        and p.deleted_at is null
        and (
          (p.type = 'main' and p.onboarded_at is not null and p.visibility <> 'link'
           and not app.is_blocked_between(p.id, v_me))
          or (p.type = 'child' and app.is_profile_manager(p.id))
        )
        and (p.handle::text like v_q || '%' or extensions.unaccent(lower(p.name)) like '%' || v_q || '%')
    ) x
    order by x.exact desc, (x.relation in ('friend', 'own_child')) desc, x.prefix desc, x.name
    limit 20;
end;
$$;

-- Geschenke: Titel, Marke, GTIN sowie Tags/Text der Videos dazu
create or replace function public.search_gifts(p_query text, p_limit int default 20)
returns table (
  product_id uuid,
  title text,
  brand text,
  image_url text,
  category_slug text,
  price_from_cents integer,
  currency text,
  video_count integer,
  thumbnail_url text
)
language sql
stable
security definer
set search_path = ''
as $$
  with q as (
    select btrim(coalesce(p_query, '')) as raw, app.search_norm(p_query) as norm
  ),
  hits as (
    select p.id,
      case
        when p.gtin = q.raw then 0
        when extensions.unaccent(lower(p.title)) like q.norm || '%' then 1
        when extensions.unaccent(lower(p.title)) like '%' || q.norm || '%'
          or extensions.unaccent(lower(coalesce(p.brand, ''))) like '%' || q.norm || '%' then 2
        else 3
      end as rank
    from public.products p, q
    where app.my_main_profile_id() is not null
      and char_length(q.raw) >= 2
      and (
        p.gtin = q.raw
        or extensions.unaccent(lower(p.title)) like '%' || q.norm || '%'
        or extensions.unaccent(lower(coalesce(p.brand, ''))) like '%' || q.norm || '%'
        or exists (
          select 1 from public.videos v
          where v.product_id = p.id and v.status = 'live'
            and (extensions.unaccent(lower(coalesce(v.caption, ''))) like '%' || q.norm || '%'
                 or exists (select 1 from unnest(v.tags) tg
                            where extensions.unaccent(lower(tg)) like q.norm || '%')))
      )
  )
  select p.id, p.title, p.brand, p.image_url,
         coalesce(p.category_slug, (select v.category_slug from public.videos v
                                    where v.product_id = p.id and v.status = 'live' limit 1)),
         bp.total_cents, bp.currency::text,
         (select count(*) from public.videos v where v.product_id = p.id and v.status = 'live')::int,
         (select v.thumbnail_url from public.videos v
          where v.product_id = p.id and v.status = 'live'
          order by v.published_at desc nulls last limit 1)
  from hits h
  join public.products p on p.id = h.id
  left join public.product_best_prices bp on bp.product_id = p.id and bp.country = 'DE'
  order by h.rank, p.title
  limit least(greatest(coalesce(p_limit, 20), 1), 50);
$$;

-- Videos: Titel, Text-Overlay, Tags, Produkt. Gleiche Filter wie der Feed
-- (live, nicht blockiert, nicht selbst gemeldet).
create or replace function public.search_videos(p_query text, p_limit int default 20)
returns table (
  video_id uuid,
  playback_id text,
  thumbnail_url text,
  caption text,
  creator_profile_id uuid,
  creator_name text,
  creator_handle text,
  product_id uuid,
  product_title text,
  price_from_cents integer,
  currency text,
  like_count integer
)
language sql
stable
security definer
set search_path = ''
as $$
  with q as (select app.search_norm(p_query) as norm, app.my_main_profile_id() as me)
  select v.id, v.playback_id, v.thumbnail_url, v.caption, cp.id, cp.name, cp.handle::text, pr.id, pr.title,
         bp.total_cents, bp.currency::text,
         (select count(*) from public.reactions r where r.video_id = v.id and r.type = 'like')::int
  from public.videos v
  cross join q
  join public.profiles cp on cp.id = v.creator_profile_id
  join public.products pr on pr.id = v.product_id
  left join public.product_best_prices bp on bp.product_id = pr.id and bp.country = 'DE'
  where q.me is not null
    and char_length(btrim(coalesce(p_query, ''))) >= 2
    and v.status = 'live'
    and not app.is_blocked_between(q.me, v.creator_profile_id)
    and not exists (select 1 from public.reports rp
                    where rp.reporter_profile_id = q.me and rp.target_type = 'video' and rp.target_id = v.id)
    and (extensions.unaccent(lower(coalesce(v.caption, ''))) like '%' || q.norm || '%'
         or extensions.unaccent(lower(coalesce(v.overlay_text, ''))) like '%' || q.norm || '%'
         or extensions.unaccent(lower(pr.title)) like '%' || q.norm || '%'
         or exists (select 1 from unnest(v.tags) tg where extensions.unaccent(lower(tg)) like q.norm || '%'))
  order by v.published_at desc nulls last
  limit least(greatest(coalesce(p_limit, 20), 1), 50);
$$;

-- ---------------------------------------------------------------------------
-- Produktseite: Produkt, Preis, Videos, eigene Reaktionen, Zufriedenheit
-- ---------------------------------------------------------------------------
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
  v_happy int; v_okay int; v_unhappy int;
begin
  if v_me is null or not app.is_profile_manager(p_profile_id) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  select * into pr from public.products where id = p_product_id;
  if not found then
    raise exception 'product not found' using errcode = 'WL404';
  end if;
  select count(*) filter (where satisfaction = 'happy'),
         count(*) filter (where satisfaction = 'okay'),
         count(*) filter (where satisfaction = 'unhappy')
  into v_happy, v_okay, v_unhappy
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
    'owned', exists (select 1 from public.reactions r
                     where r.profile_id = p_profile_id and r.product_id = pr.id and r.type = 'owned'),
    'my_satisfaction', (select r.satisfaction from public.reactions r
                        where r.profile_id = p_profile_id and r.product_id = pr.id and r.type = 'owned'),
    'earmarked', exists (select 1 from public.earmarks e where e.profile_id = v_me and e.product_id = pr.id),
    -- anonym und erst ab 3 Bewertungen, damit niemand einzelnen zugeordnet werden kann
    'satisfaction', case when v_happy + v_okay + v_unhappy >= 3 then
      jsonb_build_object('happy', v_happy, 'okay', v_okay, 'unhappy', v_unhappy) end,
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
-- Feed: im Tab "Freunde" optional nur ein bestimmter Freund
-- ---------------------------------------------------------------------------
drop function public.get_feed(uuid, text, int, uuid[]);

create or replace function public.get_feed(
  p_profile_id uuid,
  p_tab        text default 'for_you',
  p_limit      int default 10,
  p_exclude    uuid[] default '{}',
  p_friend_id  uuid default null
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
  ),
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
    select f.id from (select app.friend_ids(v_main) as id) f
    where p_friend_id is null or f.id = p_friend_id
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
-- Rechte
-- ---------------------------------------------------------------------------
revoke all on function public.rate_owned(uuid, uuid, text) from public, anon;
revoke all on function public.get_owned_products(uuid) from public, anon;
revoke all on function public.get_my_earmarks() from public, anon;
revoke all on function public.link_earmark(uuid, uuid) from public, anon;
revoke all on function public.get_gift_fit(uuid, uuid) from public, anon;
revoke all on function public.search_people(text) from public, anon;
revoke all on function public.search_gifts(text, int) from public, anon;
revoke all on function public.search_videos(text, int) from public, anon;
revoke all on function public.get_product_page(uuid, uuid) from public, anon;
revoke all on function public.get_feed(uuid, text, int, uuid[], uuid) from public, anon;

grant execute on function public.rate_owned(uuid, uuid, text) to authenticated;
grant execute on function public.get_owned_products(uuid) to authenticated;
grant execute on function public.get_my_earmarks() to authenticated;
grant execute on function public.link_earmark(uuid, uuid) to authenticated;
grant execute on function public.get_gift_fit(uuid, uuid) to authenticated;
grant execute on function public.search_people(text) to authenticated;
grant execute on function public.search_gifts(text, int) to authenticated;
grant execute on function public.search_videos(text, int) to authenticated;
grant execute on function public.get_product_page(uuid, uuid) to authenticated;
grant execute on function public.get_feed(uuid, text, int, uuid[], uuid) to authenticated;
