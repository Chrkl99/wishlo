-- =============================================================================
-- Creator-Programm, Schritt 2: Admin-Bereich
--   Prüf-Warteschlange für Videos (freigeben / ablehnen mit Grund),
--   Creator-Liste, Einnahmen-Übersicht (Grundgerüst, Zahlen ab Schritt 6)
-- =============================================================================

create type public.video_reject_reason as enum
  ('too_dark', 'product_unclear', 'link_mismatch', 'missing_label', 'other');

alter table public.videos
  add column review_reason public.video_reject_reason,
  add column reviewed_by   uuid references public.accounts (id) on delete set null;

-- Vom Backend verwaltete Felder: Client darf sie nicht setzen
create or replace function app.guard_video_review_fields()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if app.is_client_call() then
    if tg_op = 'INSERT' then
      new.review_reason := null;
      new.reviewed_by := null;
    elsif new.review_reason is distinct from old.review_reason
       or new.reviewed_by is distinct from old.reviewed_by then
      raise exception 'review fields are managed by the backend' using errcode = 'insufficient_privilege';
    end if;
  end if;
  return new;
end;
$$;
create trigger videos_guard_review_fields before insert or update on public.videos
  for each row execute function app.guard_video_review_fields();

-- ---------------------------------------------------------------------------
-- Shop-Links eines Videos für die Prüfung.
-- Bis Schritt 3 (Shop-Links am Video): Link des Produkts und gespeicherte Angebote.
-- Schritt 3 ersetzt diese Funktion; die Admin-Ansicht bleibt gleich.
-- ---------------------------------------------------------------------------
create or replace function app.video_review_links(p_video_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(l order by l ->> 'position'), '[]'::jsonb)
  from (
    select jsonb_build_object('position', 0, 'url', pr.source_url, 'merchant', null,
                              'title', pr.title, 'image_url', pr.image_url,
                              'price_cents', null, 'currency', null,
                              'availability', null, 'fetched_at', null, 'fetch_status', 'source') as l
    from public.videos v join public.products pr on pr.id = v.product_id
    where v.id = p_video_id and pr.source_url is not null
    union all
    select jsonb_build_object('position', row_number() over (order by o.price_cents + o.shipping_cents),
                              'url', o.url, 'merchant', o.merchant, 'title', null, 'image_url', null,
                              'price_cents', o.price_cents + o.shipping_cents, 'currency', o.currency,
                              'availability', 'in_stock', 'fetched_at', o.fetched_at, 'fetch_status', 'ok')
    from public.videos v join public.offers o on o.product_id = v.product_id
    where v.id = p_video_id
  ) s(l);
$$;

-- ---------------------------------------------------------------------------
-- Prüf-Warteschlange: alle Videos im Status „review“ (neu hochgeladen,
-- nachträglich geändert oder nach Meldungen offline genommen)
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
    select jsonb_agg(q.item order by q.reports desc, q.created_at asc)
    from (
      select v.created_at,
             (select count(*) from public.reports r
              where r.target_type = 'video' and r.target_id = v.id and r.status in ('open', 'in_review')) as reports,
             jsonb_build_object(
               'id', v.id,
               'created_at', v.created_at,
               'published_at', v.published_at,
               'creator', jsonb_build_object(
                 'profile_id', p.id, 'name', p.name, 'handle', p.handle,
                 'display_name', c.display_name, 'commission_bp', c.commission_bp,
                 'approved_videos', c.approved_videos,
                 'strikes', app.strike_count(p.account_id)),
               'caption', v.caption,
               'overlay_text', v.overlay_text,
               'duration_ms', v.duration_ms,
               'playback_id', v.playback_id,
               'thumbnail_url', v.thumbnail_url,
               'is_ad', v.is_ad,
               'moderation_reason', v.moderation_reason,
               'product', jsonb_build_object('id', pr.id, 'title', pr.title, 'brand', pr.brand,
                                             'image_url', pr.image_url, 'gtin', pr.gtin),
               'links', app.video_review_links(v.id),
               'reports', (select coalesce(jsonb_agg(jsonb_build_object('reason', r.reason, 'created_at', r.created_at)
                                                     order by r.created_at desc), '[]'::jsonb)
                           from public.reports r
                           where r.target_type = 'video' and r.target_id = v.id and r.status in ('open', 'in_review')),
               'auto_checks', (select coalesce(jsonb_agg(jsonb_build_object('provider', e.provider, 'verdict', e.verdict,
                                                                             'reasons', e.reasons, 'created_at', e.created_at)
                                                         order by e.created_at desc), '[]'::jsonb)
                               from public.moderation_events e where e.video_id = v.id)
             ) as item
      from public.videos v
      join public.profiles p on p.id = v.creator_profile_id
      left join public.creators c on c.profile_id = p.id
      left join public.products pr on pr.id = v.product_id
      where v.status = 'review'
      order by 2 desc, v.created_at asc
      limit least(greatest(coalesce(p_limit, 100), 1), 500)
    ) q
  ), '[]'::jsonb);
end;
$$;

-- Freigeben oder ablehnen. Ablehnen nur mit Grund; „Sonstiges“ braucht Freitext.
-- Der Creator sieht Status und Begründung unter „Meine Videos“.
create or replace function public.admin_review_video(
  p_video_id uuid,
  p_approve  boolean,
  p_reason   public.video_reject_reason default null,
  p_note     text default null
)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_video public.videos;
  v_note  text := nullif(btrim(coalesce(p_note, '')), '');
begin
  perform app.require_admin();
  select * into v_video from public.videos where id = p_video_id for update;
  if not found then
    raise exception 'video not found' using errcode = 'WL404';
  end if;
  if v_video.status <> 'review' then
    raise exception 'not in review' using errcode = 'WL409', hint = 'status';
  end if;
  if char_length(coalesce(v_note, '')) > 500 then
    raise exception 'note too long' using errcode = '22023', hint = 'note';
  end if;

  if p_approve then
    update public.videos
       set status = 'live',
           published_at = coalesce(published_at, now()),
           moderation_reason = null,
           review_reason = null,
           reviewed_by = auth.uid(),
           moderated_at = now()
     where id = p_video_id;
    -- Offene Meldungen sind damit abgewiesen
    update public.reports set status = 'rejected'
     where target_type = 'video' and target_id = p_video_id and status in ('open', 'in_review');
    -- Zähler für spätere Vertrauensstufen (nur bei erster Freigabe)
    if v_video.published_at is null then
      update public.creators set approved_videos = approved_videos + 1
       where profile_id = v_video.creator_profile_id;
    end if;
  else
    if p_reason is null then
      raise exception 'reason required' using errcode = '22023', hint = 'reason';
    end if;
    if p_reason = 'other' and char_length(coalesce(v_note, '')) < 3 then
      raise exception 'note required' using errcode = '22023', hint = 'note';
    end if;
    update public.videos
       set status = 'removed',
           review_reason = p_reason,
           moderation_reason = v_note,
           reviewed_by = auth.uid(),
           moderated_at = now()
     where id = p_video_id;
    update public.reports set status = 'resolved'
     where target_type = 'video' and target_id = p_video_id and status in ('open', 'in_review');
  end if;

  insert into public.moderation_events (video_id, provider, verdict, reasons)
  values (p_video_id, 'admin', case when p_approve then 'ok' else 'reject' end,
          case when p_approve then '{}'::text[]
               else array_remove(array[p_reason::text, v_note], null) end);
end;
$$;

-- ---------------------------------------------------------------------------
-- Creator-Liste (Anteil ändern)
-- ---------------------------------------------------------------------------
create or replace function public.admin_list_creators()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'profile_id', c.profile_id,
      'display_name', c.display_name,
      'name', p.name,
      'handle', p.handle,
      'commission_bp', c.commission_bp,
      'approved_at', c.approved_at,
      'approved_videos', c.approved_videos,
      'live_videos', (select count(*) from public.videos v where v.creator_profile_id = c.profile_id and v.status = 'live'),
      'in_review', (select count(*) from public.videos v where v.creator_profile_id = c.profile_id and v.status = 'review'),
      'social_url', (select a.social_url from public.creator_applications a where a.id = c.application_id)
    ) order by c.approved_at desc)
    from public.creators c join public.profiles p on p.id = c.profile_id
  ), '[]'::jsonb);
end;
$$;

-- ---------------------------------------------------------------------------
-- Einnahmen-Übersicht. Klicks, Käufe, Provisionen und Auszahlungen kommen mit
-- Schritt 6 (Affiliate & Provision); bis dahin nur die bisherigen Shop-Klicks.
-- ---------------------------------------------------------------------------
create or replace function public.admin_get_revenue(p_days integer default 30)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_days int := least(greatest(coalesce(p_days, 30), 1), 366);
begin
  perform app.require_admin();
  return jsonb_build_object(
    'days', v_days,
    'tracking_ready', false,
    'clicks', (select coalesce(sum(clicks), 0) from public.offer_clicks
               where day > current_date - v_days),
    'purchases', null,
    'commission_cents', null,
    'creator_share_cents', null,
    'open_payouts_cents', null,
    'amazon_cents', null
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Kennzahlen um offene Bewerbungen ergänzen
-- ---------------------------------------------------------------------------
alter function public.admin_get_kpis() rename to admin_get_kpis_v1;
alter function public.admin_get_kpis_v1() set schema app;
revoke all on function app.admin_get_kpis_v1() from public, anon, authenticated;

create or replace function public.admin_get_kpis()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  return app.admin_get_kpis_v1() || jsonb_build_object(
    'creator_applications_open', (select count(*) from public.creator_applications where status = 'pending'),
    'creators', (select count(*) from public.creators));
end;
$$;

revoke all on function public.admin_get_kpis() from public, anon;
revoke all on function public.admin_get_review_queue(integer) from public, anon;
revoke all on function public.admin_review_video(uuid, boolean, public.video_reject_reason, text) from public, anon;
revoke all on function public.admin_list_creators() from public, anon;
revoke all on function public.admin_get_revenue(integer) from public, anon;
grant execute on function public.admin_get_kpis() to authenticated;
grant execute on function public.admin_get_review_queue(integer) to authenticated;
grant execute on function public.admin_review_video(uuid, boolean, public.video_reject_reason, text) to authenticated;
grant execute on function public.admin_list_creators() to authenticated;
grant execute on function public.admin_get_revenue(integer) to authenticated;
