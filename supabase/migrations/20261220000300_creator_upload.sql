-- =============================================================================
-- Creator-Programm, Schritt 3: Upload mit Videoart und Shop-Links
--   'wishlo'    = 1–3 Shop-Links, Preise werden ausgelesen (Preisvergleich)
--   'sponsored' = Marken-Deal: Marke, Link des Creators (unverändert), Rabattcode;
--                 automatisch als Werbung gekennzeichnet, kein Preisvergleich
-- Kein Produktkatalog mehr: Das Produkt entsteht aus dem ersten lesbaren Link.
-- Creator-Videos warten immer auf Prüfung; Videos des Wishlo-Teams gehen live.
-- =============================================================================

create type public.video_kind as enum ('wishlo', 'sponsored');
create type public.link_fetch_status as enum ('ok', 'failed', 'unavailable');
create type public.link_availability as enum ('in_stock', 'out_of_stock', 'unknown');

alter table public.videos
  add column kind          public.video_kind not null default 'wishlo',
  add column brand         text check (char_length(brand) between 1 and 80),
  add column discount_code text check (char_length(discount_code) between 1 and 40),
  add constraint sponsored_has_brand check (kind <> 'sponsored' or brand is not null);

-- Werbung folgt der Videoart (Gesponsert = „Werbung“)
update public.videos set kind = 'sponsored', brand = coalesce(brand, 'Partner') where is_ad;

create or replace function app.video_kind_rules()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  -- Gesponsert ist immer Werbung; ältere Videos behalten ihr Werbe-Label
  new.is_ad := new.is_ad or new.kind = 'sponsored';
  if new.kind <> 'sponsored' then
    new.discount_code := null;
  end if;
  if tg_op = 'UPDATE' and app.is_client_call() then
    if new.kind is distinct from old.kind or new.product_id is distinct from old.product_id then
      raise exception 'kind and product are fixed after upload' using errcode = 'insufficient_privilege';
    end if;
    -- Geänderte Marke/Rabattcode bei Live-Videos: erneut prüfen
    if old.status = 'live' and (new.brand is distinct from old.brand
                                or new.discount_code is distinct from old.discount_code) then
      new.status := 'review';
      new.moderation_reason := 'edited';
    end if;
  end if;
  return new;
end;
$$;
create trigger videos_kind_rules before insert or update on public.videos
  for each row execute function app.video_kind_rules();

-- ---------------------------------------------------------------------------
-- Link-Prüfungen: Ergebnis des Auslesens (Edge Function shop-links, Service-Rolle).
-- Beim Speichern übernimmt begin_creator_upload nur Links, die dieselbe Person
-- in den letzten 24 Stunden geprüft hat – Preise kommen nie aus der App.
-- ---------------------------------------------------------------------------
create table public.link_checks (
  id             uuid primary key default gen_random_uuid(),
  profile_id     uuid not null references public.profiles (id) on delete cascade,
  input_url      text not null check (char_length(input_url) <= 2000),
  normalized_url text not null check (char_length(normalized_url) <= 2000),
  host           text not null,
  merchant       text,
  asin           text check (asin ~ '^[A-Z0-9]{10}$'),
  title          text check (char_length(title) <= 200),
  brand          text check (char_length(brand) <= 120),
  image_url      text,
  gtin           text check (gtin ~ '^[0-9]{8,14}$'),
  price_cents    integer check (price_cents >= 0),
  currency       char(3),
  availability   public.link_availability not null default 'unknown',
  status         public.link_fetch_status not null,
  error          text,
  checked_at     timestamptz not null default now()
);
create index link_checks_lookup_idx on public.link_checks (profile_id, input_url, checked_at desc);
alter table public.link_checks enable row level security;
create policy "own link checks" on public.link_checks
  for select to authenticated using (profile_id = app.my_main_profile_id());
revoke all on public.link_checks from anon, authenticated;
grant select on public.link_checks to authenticated;

-- Vor dem Auslesen (Edge Function, mit dem JWT der Person): nur Creator/Team,
-- Tageslimit; liefert das Profil, dem die Prüfung gehört.
create or replace function public.begin_link_check(p_url text)
returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me uuid := app.my_main_profile_id();
begin
  if v_me is null or not app.can_upload(v_me) then
    raise exception 'creators only' using errcode = 'insufficient_privilege', hint = 'creator_required';
  end if;
  if p_url is null or p_url !~* '^https?://' or char_length(p_url) > 2000 then
    raise exception 'invalid url' using errcode = '22023', hint = 'url';
  end if;
  if (select count(*) from public.link_checks
      where profile_id = v_me and checked_at > now() - interval '1 day')
     >= app.setting_int('link_checks_per_day', 60) then
    raise exception 'too many link checks' using errcode = 'WL429';
  end if;
  return v_me;
end;
$$;
revoke all on function public.begin_link_check(text) from public, anon;
grant execute on function public.begin_link_check(text) to authenticated;

-- ---------------------------------------------------------------------------
-- Shop-Links eines Videos (Position 1 = Link des Creators).
-- Preise schreibt nur das Backend (Prüfung beim Upload, täglicher Abruf ab Schritt 4).
-- ---------------------------------------------------------------------------
create table public.shop_links (
  id             uuid primary key default gen_random_uuid(),
  video_id       uuid not null references public.videos (id) on delete cascade,
  position       smallint not null check (position between 1 and 3),
  original_url   text not null check (char_length(original_url) <= 2000),
  normalized_url text not null check (char_length(normalized_url) <= 2000),
  host           text not null,
  merchant       text,
  asin           text check (asin ~ '^[A-Z0-9]{10}$'),
  title          text check (char_length(title) <= 200),
  image_url      text,
  gtin           text check (gtin ~ '^[0-9]{8,14}$'),
  price_cents    integer check (price_cents >= 0),
  currency       char(3),
  availability   public.link_availability not null default 'unknown',
  fetch_status   public.link_fetch_status not null,
  fetch_error    text,
  fetched_at     timestamptz,
  created_at     timestamptz not null default now(),
  unique (video_id, position)
);
create index shop_links_video_idx on public.shop_links (video_id, position);
alter table public.shop_links enable row level security;
-- Sichtbar, wenn das Video sichtbar ist (RLS der Videos gilt im Unterabfrage-Kontext)
create policy "shop links of visible videos" on public.shop_links
  for select to authenticated
  using (exists (select 1 from public.videos v where v.id = video_id));
revoke all on public.shop_links from anon, authenticated;
grant select on public.shop_links to authenticated;

-- ---------------------------------------------------------------------------
-- Hilfen
-- ---------------------------------------------------------------------------
create or replace function app.profile_is_admin(p_profile_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.profiles p join public.accounts a on a.id = p.account_id
    where p.id = p_profile_id and a.is_admin and a.banned_at is null
  );
$$;

-- Letzte Prüfung eines Links durch mich (24 h)
create or replace function app.my_link_check(p_profile_id uuid, p_url text)
returns public.link_checks
language sql
stable
security definer
set search_path = ''
as $$
  select c.* from public.link_checks c
  where c.profile_id = p_profile_id and c.input_url = p_url
    and c.checked_at > now() - interval '24 hours'
  order by c.checked_at desc
  limit 1;
$$;

-- ---------------------------------------------------------------------------
-- Upload beginnen (Creator und Wishlo-Team)
-- ---------------------------------------------------------------------------
create or replace function public.begin_creator_upload(
  p_kind          public.video_kind,
  p_links         text[],
  p_source_ms     integer,
  p_width         integer,
  p_height        integer,
  p_brand         text default null,
  p_discount_code text default null,
  p_trim_start_ms integer default 0,
  p_trim_end_ms   integer default null,
  p_cover_time_ms integer default null,
  p_caption       text default null,
  p_overlay_text  text default null,
  p_category_slug text default null,
  p_occasions     public.occasion[] default '{}',
  p_age_groups    public.age_group[] default '{}',
  p_tags          text[] default '{}'
)
returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me       uuid := app.my_main_profile_id();
  v_links    text[];
  v_brand    text := nullif(btrim(coalesce(p_brand, '')), '');
  v_code     text := nullif(btrim(coalesce(p_discount_code, '')), '');
  v_start    int := coalesce(p_trim_start_ms, 0);
  v_end      int := coalesce(p_trim_end_ms, p_source_ms);
  v_checks   public.link_checks[] := '{}';
  v_check    public.link_checks;
  v_first    public.link_checks;
  v_product  uuid;
  v_video    uuid;
  v_url      text;
  i          int;
begin
  if v_me is null or not app.can_upload(v_me) then
    raise exception 'creators only' using errcode = 'insufficient_privilege', hint = 'creator_required';
  end if;
  if p_kind is null then
    raise exception 'kind required' using errcode = '22023', hint = 'kind';
  end if;

  -- Technische Prüfung (die App prüft vorher dasselbe)
  if p_width is null or p_height is null or p_height <= p_width then
    raise exception 'portrait only' using errcode = '22023', hint = 'landscape';
  end if;
  if least(p_width, p_height) < app.setting_int('upload_min_short_side_px', 720) then
    raise exception 'resolution too low' using errcode = '22023', hint = 'resolution';
  end if;
  if v_end - v_start < app.setting_int('upload_min_clip_ms', 10000) or v_end - v_start > 60000 then
    raise exception 'clip must be 10–60 s' using errcode = '22023', hint = 'trim';
  end if;

  -- Links: getrimmt, ohne leere, ohne doppelte
  select coalesce(array_agg(u order by pos), '{}') into v_links
  from (
    select btrim(u) as u, min(pos) as pos
    from unnest(coalesce(p_links, '{}')) with ordinality as t(u, pos)
    where btrim(u) <> ''
    group by btrim(u)
  ) x;

  if p_kind = 'wishlo' then
    if cardinality(v_links) not between 1 and 3 then
      raise exception '1 to 3 links' using errcode = '22023', hint = 'links';
    end if;
    if v_brand is not null or v_code is not null then
      raise exception 'brand only for sponsored' using errcode = '22023', hint = 'brand';
    end if;
  else
    if cardinality(v_links) <> 1 then
      raise exception 'one link' using errcode = '22023', hint = 'links';
    end if;
    if v_brand is null or char_length(v_brand) > 80 then
      raise exception 'brand required' using errcode = '22023', hint = 'brand';
    end if;
    if char_length(coalesce(v_code, '')) > 40 then
      raise exception 'discount code too long' using errcode = '22023', hint = 'discount_code';
    end if;
  end if;

  -- Jeder Link muss vorher geprüft worden sein (Edge Function shop-links)
  for i in 1 .. cardinality(v_links) loop
    v_check := app.my_link_check(v_me, v_links[i]);
    if v_check.id is null then
      raise exception 'link not checked' using errcode = '22023', hint = 'link_unchecked';
    end if;
    v_checks := v_checks || v_check;
    if v_first.id is null and v_check.status = 'ok' and v_check.title is not null then
      v_first := v_check;
    end if;
  end loop;
  if p_kind = 'wishlo' and v_first.id is null then
    raise exception 'no readable link' using errcode = '22023', hint = 'links_unreadable';
  end if;

  -- Produkt aus dem ersten lesbaren Link (über EAN oder Link wiederfinden)
  if v_first.id is not null then
    if v_first.gtin is not null then
      select id into v_product from public.products where gtin = v_first.gtin;
    end if;
    if v_product is null then
      select id into v_product from public.products where source_url = v_first.normalized_url;
    end if;
    if v_product is null then
      insert into public.products (title, brand, gtin, image_url, source_url)
      values (v_first.title, coalesce(v_first.brand, v_brand), v_first.gtin, v_first.image_url, v_first.normalized_url)
      returning id into v_product;
    end if;
  else
    -- Gesponsert, Link nicht lesbar: Produkt nach der Marke benennen
    v_url := v_checks[1].normalized_url;
    select id into v_product from public.products where source_url = v_url;
    if v_product is null then
      insert into public.products (title, brand, source_url)
      values (v_brand, v_brand, v_url) returning id into v_product;
    end if;
  end if;

  -- Allgemeine Regeln (Texte, Tags, Kategorie, Tageslimit) wie bisher
  v_video := public.begin_video_upload(
    p_product_id    => v_product,
    p_source_ms     => p_source_ms,
    p_trim_start_ms => p_trim_start_ms,
    p_trim_end_ms   => p_trim_end_ms,
    p_cover_time_ms => p_cover_time_ms,
    p_caption       => p_caption,
    p_overlay_text  => p_overlay_text,
    p_category_slug => p_category_slug,
    p_occasions     => p_occasions,
    p_age_groups    => p_age_groups,
    p_price_range   => null,
    p_tags          => p_tags,
    p_is_ad         => p_kind = 'sponsored'
  );
  update public.videos set kind = p_kind, brand = v_brand, discount_code = v_code where id = v_video;

  for i in 1 .. cardinality(v_checks) loop
    v_check := v_checks[i];
    insert into public.shop_links (
      video_id, position, original_url, normalized_url, host, merchant, asin, title, image_url, gtin,
      price_cents, currency, availability, fetch_status, fetch_error, fetched_at
    ) values (
      v_video, i,
      v_check.input_url,
      -- Gesponsert: Link bleibt exakt wie eingegeben
      case when p_kind = 'sponsored' then v_check.input_url else v_check.normalized_url end,
      v_check.host, v_check.merchant, v_check.asin, v_check.title, v_check.image_url, v_check.gtin,
      -- Kein Preisvergleich bei gesponserten Videos
      case when p_kind = 'wishlo' then v_check.price_cents end,
      case when p_kind = 'wishlo' then v_check.currency end,
      v_check.availability, v_check.status, v_check.error, v_check.checked_at
    );
  end loop;
  return v_video;
end;
$$;

-- Der alte Weg (Katalog-Produkt) ist nur noch intern
revoke all on function public.begin_video_upload(uuid, integer, integer, integer, integer, text, text, text,
  public.occasion[], public.age_group[], public.price_range, text[], boolean) from public, anon, authenticated;
revoke all on function public.begin_creator_upload(public.video_kind, text[], integer, integer, integer, text, text,
  integer, integer, integer, text, text, text, public.occasion[], public.age_group[], text[]) from public, anon;
grant execute on function public.begin_creator_upload(public.video_kind, text[], integer, integer, integer, text, text,
  integer, integer, integer, text, text, text, public.occasion[], public.age_group[], text[]) to authenticated;

insert into public.app_settings (key, value) values
  ('upload_min_clip_ms', '10000'),
  ('upload_min_short_side_px', '720'),
  ('link_checks_per_day', '60')
on conflict (key) do nothing;

-- ---------------------------------------------------------------------------
-- Automatische Prüfung: „ok“ heißt jetzt „wartet auf Prüfung“ (Creator);
-- nur Videos des Wishlo-Teams gehen direkt live.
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
  v_status  public.video_status;
  v_creator uuid;
  v_live    boolean;
begin
  if p_verdict not in ('ok', 'review', 'reject') then
    raise exception 'unknown verdict' using errcode = '22023', hint = 'verdict';
  end if;
  select creator_profile_id into v_creator from public.videos where id = p_video_id;
  if not found then
    raise exception 'video not found' using errcode = 'WL404';
  end if;
  v_live := p_verdict = 'ok' and app.profile_is_admin(v_creator);

  insert into public.moderation_events (video_id, provider, verdict, reasons)
  values (p_video_id, p_provider, p_verdict, coalesce(p_reasons, '{}'));

  update public.videos v set
    status = case
               when v_live then 'live'
               when p_verdict = 'reject' then 'removed'
               else 'review'
             end::public.video_status,
    published_at = case when v_live then coalesce(v.published_at, now()) else v.published_at end,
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
-- Admin-Prüfung zeigt jetzt die Shop-Links des Videos (Fallback: alte Videos)
-- ---------------------------------------------------------------------------
create or replace function app.video_review_links(p_video_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select case
    when exists (select 1 from public.shop_links where video_id = p_video_id) then (
      select jsonb_agg(jsonb_build_object(
               'position', s.position, 'url', s.original_url, 'merchant', s.merchant,
               'title', s.title, 'image_url', s.image_url,
               'price_cents', s.price_cents, 'currency', s.currency,
               'availability', s.availability, 'fetched_at', s.fetched_at,
               'fetch_status', s.fetch_status, 'asin', s.asin) order by s.position)
      from public.shop_links s where s.video_id = p_video_id)
    else (
      select coalesce(jsonb_agg(jsonb_build_object(
               'position', x.pos, 'url', x.url, 'merchant', x.merchant, 'title', null, 'image_url', null,
               'price_cents', x.price, 'currency', x.currency,
               'availability', 'in_stock', 'fetched_at', x.fetched_at, 'fetch_status', 'ok') order by x.pos), '[]'::jsonb)
      from (
        select o.url, o.merchant, o.currency, o.fetched_at, o.price_cents + o.shipping_cents as price,
               row_number() over (order by o.price_cents + o.shipping_cents) as pos
        from public.videos v join public.offers o on o.product_id = v.product_id
        where v.id = p_video_id
      ) x)
  end;
$$;

-- Prüf-Warteschlange: Videoart, Marke und Rabattcode mitliefern
alter function public.admin_get_review_queue(integer) rename to admin_get_review_queue_v1;
alter function public.admin_get_review_queue_v1(integer) set schema app;
revoke all on function app.admin_get_review_queue_v1(integer) from public, anon, authenticated;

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
    select jsonb_agg(item || jsonb_build_object('kind', v.kind, 'brand', v.brand, 'discount_code', v.discount_code)
                     order by ord)
    from jsonb_array_elements(app.admin_get_review_queue_v1(p_limit)) with ordinality as q(item, ord)
    join public.videos v on v.id = (item ->> 'id')::uuid
  ), '[]'::jsonb);
end;
$$;
revoke all on function public.admin_get_review_queue(integer) from public, anon;
grant execute on function public.admin_get_review_queue(integer) to authenticated;
