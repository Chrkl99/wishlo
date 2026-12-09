-- =============================================================================
-- 04 Katalog und Feed: Produkte, Angebote (Preis-Cache), Videos, Reaktionen,
-- Speichern mit Ordnern, Vormerkungen, Kommentare
-- =============================================================================

create table public.products (
  id            uuid primary key default gen_random_uuid(),
  title         text not null check (char_length(title) between 1 and 200),
  brand         text,
  gtin          text unique check (gtin ~ '^[0-9]{8,14}$'),
  category_slug text references public.categories (slug),
  image_url     text,
  age_group     public.age_group,
  source_url    text,
  created_at    timestamptz not null default now()
);
create index products_category_idx on public.products (category_slug);

-- Preisvergleich-Zwischenspeicher. Befüllt ausschließlich von der Edge Function
-- (idealo), 6 h gültig. Beträge in Cent.
create table public.offers (
  id             uuid primary key default gen_random_uuid(),
  product_id     uuid not null references public.products (id) on delete cascade,
  country        char(2) not null default 'DE',
  merchant       text not null,
  price_cents    integer not null check (price_cents >= 0),
  shipping_cents integer not null default 0 check (shipping_cents >= 0),
  currency       char(3) not null default 'EUR',
  delivery_time  text,
  url            text not null,
  affiliate_url  text,
  fetched_at     timestamptz not null default now()
);
create index offers_product_idx on public.offers (product_id, country, fetched_at desc);

-- Günstigster Preis inkl. Versand je Produkt und Land ("Preis ab"), nur frische Angebote.
create view public.product_best_prices
with (security_invoker = true) as
select distinct on (o.product_id, o.country)
  o.product_id,
  o.country,
  o.currency,
  (o.price_cents + o.shipping_cents) as total_cents,
  o.merchant,
  o.fetched_at
from public.offers o
where o.fetched_at > now() - interval '6 hours'
order by o.product_id, o.country, (o.price_cents + o.shipping_cents) asc;

create table public.videos (
  id                 uuid primary key default gen_random_uuid(),
  creator_profile_id uuid not null references public.profiles (id) on delete cascade,
  product_id         uuid not null references public.products (id),
  stream_id          text,            -- Mux Asset-ID
  playback_id        text,            -- Mux Playback-ID (HLS)
  thumbnail_url      text,
  duration_ms        integer check (duration_ms between 1 and 60000),
  caption            text check (char_length(caption) <= 300),
  category_slug      text references public.categories (slug),
  occasions          public.occasion[] not null default '{}',
  age_groups         public.age_group[] not null default '{}',
  price_range        public.price_range,
  tags               text[] not null default '{}',
  is_ad              boolean not null default false,  -- "Bezahlte Partnerschaft" -> Label "Werbung"
  status             public.video_status not null default 'processing',
  created_at         timestamptz not null default now(),
  published_at       timestamptz
);
create index videos_live_idx on public.videos (published_at desc) where status = 'live';
create index videos_creator_idx on public.videos (creator_profile_id);
create index videos_product_idx on public.videos (product_id);
create trigger videos_main_creator before insert or update on public.videos
  for each row execute function app.require_main_profile('creator_profile_id');

-- Status (processing -> review -> live) setzt nur das Backend (Moderation).
create or replace function app.guard_video_write()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if app.is_client_call() then
    if tg_op = 'INSERT' then
      new.status := 'processing';
      new.published_at := null;
    elsif new.status is distinct from old.status
       or new.published_at is distinct from old.published_at
       or new.stream_id is distinct from old.stream_id
       or new.playback_id is distinct from old.playback_id
       or new.creator_profile_id is distinct from old.creator_profile_id then
      raise exception 'video status and stream fields are managed by the backend'
        using errcode = 'insufficient_privilege';
    end if;
  end if;
  return new;
end;
$$;

create trigger videos_guard before insert or update on public.videos
  for each row execute function app.guard_video_write();

-- Reaktionen: like / owned ("hab ich schon") / not_interested
create table public.reactions (
  profile_id uuid not null references public.profiles (id) on delete cascade,
  product_id uuid not null references public.products (id) on delete cascade,
  type       public.reaction_type not null,
  video_id   uuid references public.videos (id) on delete set null,
  created_at timestamptz not null default now(),
  primary key (profile_id, product_id, type)
);
create index reactions_video_idx on public.reactions (video_id);

-- Speichern: privat, mit Ordnern
create table public.save_folders (
  id         uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles (id) on delete cascade,
  name       text not null check (char_length(name) between 1 and 60),
  created_at timestamptz not null default now(),
  unique (profile_id, name)
);

create table public.saves (
  profile_id uuid not null references public.profiles (id) on delete cascade,
  video_id   uuid not null references public.videos (id) on delete cascade,
  folder_id  uuid references public.save_folders (id) on delete set null,
  created_at timestamptz not null default now(),
  primary key (profile_id, video_id)
);

-- Ordner muss dem gleichen Profil gehören.
create or replace function app.check_save_folder()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.folder_id is not null and not exists (
    select 1 from public.save_folders f where f.id = new.folder_id and f.profile_id = new.profile_id
  ) then
    raise exception 'folder belongs to another profile' using errcode = 'check_violation';
  end if;
  return new;
end;
$$;
create trigger saves_folder_check before insert or update on public.saves
  for each row execute function app.check_save_folder();

-- "Für jemanden vormerken": nur für mich sichtbar
create table public.earmarks (
  id             uuid primary key default gen_random_uuid(),
  profile_id     uuid not null references public.profiles (id) on delete cascade,
  product_id     uuid not null references public.products (id) on delete cascade,
  video_id       uuid references public.videos (id) on delete set null,
  for_profile_id uuid references public.profiles (id) on delete set null,
  for_label      text check (char_length(for_label) <= 60),   -- z. B. "Mama", wenn nicht in der App
  created_at     timestamptz not null default now(),
  constraint earmark_target check (for_profile_id is not null or for_label is not null)
);
create index earmarks_profile_idx on public.earmarks (profile_id);
create trigger earmarks_main before insert or update on public.earmarks
  for each row execute function app.require_main_profile('profile_id');

-- Kommentare: eine Ebene Antworten über parent_id
create table public.comments (
  id         uuid primary key default gen_random_uuid(),
  video_id   uuid not null references public.videos (id) on delete cascade,
  profile_id uuid not null references public.profiles (id) on delete cascade,
  parent_id  uuid references public.comments (id) on delete cascade,
  body       text not null check (char_length(body) between 1 and 1000),
  status     public.comment_status not null default 'visible',
  created_at timestamptz not null default now()
);
create index comments_video_idx on public.comments (video_id, created_at);
create trigger comments_main before insert or update on public.comments
  for each row execute function app.require_main_profile('profile_id');

create or replace function app.check_comment_parent()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.parent_id is not null and not exists (
    select 1 from public.comments c
    where c.id = new.parent_id and c.parent_id is null and c.video_id = new.video_id
  ) then
    raise exception 'replies are only allowed one level deep on the same video'
      using errcode = 'check_violation';
  end if;
  if app.is_client_call() and tg_op = 'INSERT' then
    new.status := 'visible';
  end if;
  return new;
end;
$$;
create trigger comments_parent_check before insert or update on public.comments
  for each row execute function app.check_comment_parent();

create table public.comment_likes (
  comment_id uuid not null references public.comments (id) on delete cascade,
  profile_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (comment_id, profile_id)
);
create trigger comment_likes_main before insert on public.comment_likes
  for each row execute function app.require_main_profile('profile_id');
