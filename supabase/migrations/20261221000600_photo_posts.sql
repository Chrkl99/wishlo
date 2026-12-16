-- =============================================================================
-- Foto-Beiträge (1–10 Bilder statt Video).
-- Ablauf: create-upload legt den Beitrag an (begin_photo_upload, gleiche Regeln
-- wie beim Video: Creator, Links, Texte, Tageslimit), die App lädt die Bilder
-- nach post-images/<video_id>/ hoch, create-upload (action "finish") prüft die
-- Dateien, setzt die Bild-URLs (complete_photo_upload) und schickt den Beitrag
-- durch die Moderation.
-- =============================================================================

alter table public.videos
  add column image_count smallint check (image_count between 1 and 10),
  add constraint photos_have_count check (media_type = 'video' or image_count is not null);

create or replace function public.begin_photo_upload(
  p_kind          public.video_kind,
  p_links         text[],
  p_image_count   integer,
  p_brand         text default null,
  p_discount_code text default null,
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
  v_video uuid;
begin
  if p_image_count is null or p_image_count not between 1 and 10 then
    raise exception '1 to 10 images' using errcode = '22023', hint = 'images';
  end if;
  -- Alle übrigen Regeln wie beim Video; Länge und Auflösung gelten für Fotos
  -- nicht und werden mit zulässigen Platzhaltern übergangen.
  v_video := public.begin_creator_upload(
    p_kind          => p_kind,
    p_links         => p_links,
    p_source_ms     => 10000,
    p_width         => 1080,
    p_height        => 1920,
    p_brand         => p_brand,
    p_discount_code => p_discount_code,
    p_caption       => p_caption,
    p_overlay_text  => p_overlay_text,
    p_category_slug => p_category_slug,
    p_occasions     => p_occasions,
    p_age_groups    => p_age_groups,
    p_tags          => p_tags
  );
  update public.videos
  set media_type = 'photos', image_count = p_image_count,
      trim_start_ms = null, trim_end_ms = null, cover_time_ms = null, duration_ms = null
  where id = v_video;
  return v_video;
end;
$$;

-- Bilder: öffentlicher Bucket (wie Videos über Mux öffentlich abspielbar)
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('post-images', 'post-images', true, 10485760, array['image/jpeg', 'image/png', 'image/webp', 'image/heic'])
on conflict (id) do nothing;

-- Hochladen nur in den Ordner des eigenen, noch nicht abgeschlossenen Beitrags
create or replace function app.can_upload_post_image(p_folder text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.videos v
    where v.id::text = p_folder
      and v.media_type = 'photos' and v.status = 'processing' and cardinality(v.image_urls) = 0
      and app.is_my_main_profile(v.creator_profile_id)
      and (select count(*) from storage.objects o
           where o.bucket_id = 'post-images' and (storage.foldername(o.name))[1] = p_folder) < v.image_count
  );
$$;

create policy "upload post images" on storage.objects for insert to authenticated
  with check (bucket_id = 'post-images' and app.can_upload_post_image((storage.foldername(name))[1]));

-- Vor dem Abschluss: gehört der Beitrag mir und wartet er auf Bilder?
create or replace function public.photo_upload_pending(p_video_id uuid)
returns integer
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v public.videos;
begin
  select * into v from public.videos where id = p_video_id;
  if not found or not app.is_my_main_profile(v.creator_profile_id) or v.media_type <> 'photos' then
    raise exception 'upload not found' using errcode = 'WL404';
  end if;
  if v.status <> 'processing' or cardinality(v.image_urls) > 0 then
    raise exception 'already finished' using errcode = 'WL409';
  end if;
  return v.image_count;
end;
$$;

-- Abschluss (nur Service-Rolle, aus create-upload): Bild-URLs übernehmen
create or replace function public.complete_photo_upload(p_video_id uuid, p_urls text[])
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v public.videos;
begin
  select * into v from public.videos where id = p_video_id for update;
  if not found or v.media_type <> 'photos' or v.status <> 'processing' then
    raise exception 'upload not found' using errcode = 'WL404';
  end if;
  if cardinality(coalesce(p_urls, '{}')) <> v.image_count then
    raise exception 'images missing' using errcode = '22023', hint = 'images';
  end if;
  update public.videos set image_urls = p_urls, thumbnail_url = p_urls[1] where id = p_video_id;
end;
$$;

-- Bilder gelöschter Beiträge aufräumen (wie Mux-Assets)
create or replace function app.cleanup_post_images()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if old.media_type = 'photos' then
    insert into public.media_cleanup (bucket, path)
    select o.bucket_id, o.name from storage.objects o
    where o.bucket_id = 'post-images' and (storage.foldername(o.name))[1] = old.id::text;
  end if;
  return null;
end;
$$;
create trigger videos_cleanup_images after delete on public.videos
  for each row execute function app.cleanup_post_images();

revoke all on function public.begin_photo_upload(public.video_kind, text[], integer, text, text, text, text, text,
  public.occasion[], public.age_group[], text[]) from public, anon;
grant execute on function public.begin_photo_upload(public.video_kind, text[], integer, text, text, text, text, text,
  public.occasion[], public.age_group[], text[]) to authenticated;
revoke all on function public.photo_upload_pending(uuid) from public, anon;
grant execute on function public.photo_upload_pending(uuid) to authenticated;
revoke all on function public.complete_photo_upload(uuid, text[]) from public, anon, authenticated;
grant execute on function public.complete_photo_upload(uuid, text[]) to service_role;
