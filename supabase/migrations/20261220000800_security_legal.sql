-- =============================================================================
-- Creator-Programm, Schritt 8: Sicherheit & Recht
--
-- * Rechte härten: keine TRUNCATE/TRIGGER/REFERENCES-Rechte für App-Rollen
--   (TRUNCATE umgeht RLS), Schreibrechte nur dort, wo eine Policy das Schreiben
--   regelt; interne Hilfsfunktionen mit Seiteneffekt nicht direkt aufrufbar.
-- * Einwilligung zur Analyse serverseitig: Stand am Konto + Protokoll (Nachweis
--   nach DSGVO Art. 7 Abs. 1). Persönliche Sehhistorie und Klicks mit Profil nur,
--   wenn die Einwilligung auch serverseitig vorliegt.
-- * DSA Notice-and-Action (Art. 16, 17, 20, 24): Meldungen mit Zeitstempeln,
--   Bearbeitungsstatus und Verlauf; die meldende Person sieht den Stand und wird
--   über die Entscheidung informiert; Kennzahlen für den Transparenzbericht.
-- =============================================================================

-- ---------------------------------------------------------------------------
-- 1. Rechte
-- ---------------------------------------------------------------------------
do $$
declare
  t record;
begin
  for t in select c.relname from pg_class c join pg_namespace n on n.oid = c.relnamespace
           where n.nspname = 'public' and c.relkind in ('r', 'p', 'v', 'm', 'f') loop
    execute format('revoke truncate, trigger, references on public.%I from anon, authenticated', t.relname);
  end loop;
end $$;
alter default privileges in schema public revoke truncate, trigger, references on tables from anon, authenticated;

-- Schreibrecht ohne passende Policy ist wirkungslos (RLS) – trotzdem entziehen,
-- damit eine versehentlich zu weite Policy später nicht sofort greift.
do $$
declare
  g record;
begin
  for g in
    select table_name, privilege_type
    from information_schema.role_table_grants
    where table_schema = 'public' and grantee = 'authenticated'
      and privilege_type in ('INSERT', 'UPDATE', 'DELETE')
      and not exists (
        select 1 from pg_policies p
        where p.schemaname = 'public' and p.tablename = table_name
          and (p.cmd = 'ALL' or p.cmd = privilege_type)
          and ('authenticated' = any (p.roles) or 'public' = any (p.roles)))
  loop
    execute format('revoke %s on public.%I from authenticated', g.privilege_type, g.table_name);
  end loop;
end $$;

-- Teilen-Links: ausdrücklich nur anon/authenticated statt PUBLIC
do $$
declare
  f record;
begin
  for f in
    select p.oid::regprocedure as sig from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.proname in ('get_shared_wishlist', 'get_wishlist_items')
  loop
    execute format('revoke all on function %s from public', f.sig);
    execute format('grant execute on function %s to anon, authenticated', f.sig);
  end loop;
end $$;

-- Interne Funktionen mit Seiteneffekt: nur aus Backend-Funktionen heraus
revoke all on function app.set_account_ban(uuid, boolean, text) from public, anon, authenticated;
revoke all on function app.notify(uuid, text, uuid, jsonb, text) from public, anon, authenticated;
do $$
declare
  f record;
begin
  for f in
    select p.oid::regprocedure as sig from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'app' and p.proname in (
      'payment_succeeded', 'refund_settled', 'tombstone_profile', 'close_group', 'rebalance_shares',
      'queue_push', 'push_for_message', 'push_for_notification', 'prepare_member_payment',
      'fill_reservation_list', 'sync_gift_group_chat', 'refresh_video_stats', 'creator_trust')
  loop
    execute format('revoke all on function %s from public, anon, authenticated', f.sig);
  end loop;
end $$;

-- ---------------------------------------------------------------------------
-- 2. Einwilligung (Analyse / Verhaltensdaten)
-- ---------------------------------------------------------------------------
alter table public.accounts
  add column analytics_consent    boolean not null default false,
  add column analytics_consent_at timestamptz;

create table public.consent_events (
  id         uuid primary key default gen_random_uuid(),
  account_id uuid not null references public.accounts (id) on delete cascade,
  kind       text not null check (kind in ('analytics')),
  granted    boolean not null,
  source     text not null default 'app' check (source in ('app', 'web', 'system')),
  created_at timestamptz not null default now()
);
create index consent_events_account_idx on public.consent_events (account_id, created_at desc);
alter table public.consent_events enable row level security;
revoke all on public.consent_events from anon, authenticated;
create policy "own consent events" on public.consent_events
  for select to authenticated using (account_id = auth.uid());
grant select on public.consent_events to authenticated;

-- Einwilligung nur über die Funktion (mit Protokoll), nicht per Kontoupdate
create or replace function app.guard_account_consent()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if app.is_client_call()
     and (new.analytics_consent is distinct from old.analytics_consent
          or new.analytics_consent_at is distinct from old.analytics_consent_at) then
    raise exception 'consent is set via set_analytics_consent' using errcode = 'insufficient_privilege';
  end if;
  return new;
end;
$$;
create trigger accounts_guard_consent before update on public.accounts
  for each row execute function app.guard_account_consent();

create or replace function public.set_analytics_consent(p_granted boolean, p_source text default 'app')
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_uid uuid := auth.uid();
  v_old boolean;
begin
  if v_uid is null or p_granted is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if coalesce(p_source, 'app') not in ('app', 'web') then
    raise exception 'invalid source' using errcode = '22023', hint = 'source';
  end if;
  select analytics_consent into v_old from public.accounts where id = v_uid for update;
  if not found then
    raise exception 'account not found' using errcode = 'WL404';
  end if;
  if v_old is distinct from p_granted then
    update public.accounts set analytics_consent = p_granted, analytics_consent_at = now() where id = v_uid;
    insert into public.consent_events (account_id, kind, granted, source)
    values (v_uid, 'analytics', p_granted, coalesce(p_source, 'app'));
    -- Widerruf: persönliche Verhaltensdaten löschen (Zähler je Video bleiben anonym)
    if not p_granted then
      delete from public.video_views vv
      where vv.profile_id in (select p.id from public.profiles p where p.account_id = v_uid);
    end if;
  end if;
  return jsonb_build_object('granted', p_granted,
                            'at', (select analytics_consent_at from public.accounts where id = v_uid));
end;
$$;
revoke all on function public.set_analytics_consent(boolean, text) from public, anon;
grant execute on function public.set_analytics_consent(boolean, text) to authenticated;

-- Liegt für das angemeldete Konto eine Einwilligung vor? Für Kinderprofile gilt
-- die Einwilligung des verwaltenden Elternkontos (das die App bedient).
create or replace function app.has_analytics_consent()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((select a.analytics_consent from public.accounts a where a.id = auth.uid()), false)
$$;

-- record_view: persönliche Historie nur mit Einwilligung (App-Flag UND Server)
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

  if coalesce(p_personal, false) and app.has_analytics_consent() then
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

-- ---------------------------------------------------------------------------
-- 3. DSA: Meldungen mit Zeitstempeln, Status, Verlauf, Rückmeldung
-- ---------------------------------------------------------------------------
alter table public.reports
  add column updated_at  timestamptz not null default now(),
  add column handled_at  timestamptz,
  add column handled_by  uuid references public.accounts (id) on delete set null,
  add column automated   boolean not null default false;

create table public.report_events (
  id               uuid primary key default gen_random_uuid(),
  report_id        uuid not null references public.reports (id) on delete cascade,
  status           public.report_status not null,
  actor_account_id uuid references public.accounts (id) on delete set null,
  automated        boolean not null default false,
  created_at       timestamptz not null default now()
);
create index report_events_report_idx on public.report_events (report_id, created_at);
alter table public.report_events enable row level security;
revoke all on public.report_events from anon, authenticated;

-- Zeitstempel und Bearbeiter setzen; automatisch = ohne angemeldete Person
-- (z. B. Schwellwert-Trigger, Cron)
create or replace function app.stamp_report()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.status is distinct from old.status then
    new.updated_at := now();
    new.automated := auth.uid() is null or (new.status = 'in_review' and old.status = 'open');
    if new.status in ('resolved', 'rejected') then
      new.handled_at := now();
      new.handled_by := auth.uid();
    else
      new.handled_at := null;
      new.handled_by := null;
    end if;
  end if;
  return new;
end;
$$;
create trigger reports_stamp before update on public.reports
  for each row execute function app.stamp_report();

create or replace function app.log_report_event()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' or new.status is distinct from old.status then
    insert into public.report_events (report_id, status, actor_account_id, automated)
    values (new.id, new.status,
            case when tg_op = 'INSERT' then null else auth.uid() end,
            tg_op <> 'INSERT' and new.automated);
  end if;
  -- Entscheidung: meldende Person informieren (DSA Art. 16 Abs. 5)
  if tg_op = 'UPDATE' and new.status in ('resolved', 'rejected')
     and old.status not in ('resolved', 'rejected') then
    perform app.notify(new.reporter_profile_id, 'report_decided', null,
                       jsonb_build_object('report_id', new.id, 'target_type', new.target_type,
                                          'status', new.status),
                       'report:' || new.id);
  end if;
  return null;
end;
$$;
create trigger reports_log after insert or update on public.reports
  for each row execute function app.log_report_event();

-- Eingangsbestätigung und Stand meiner Meldungen (letzte 12 Monate)
create or replace function public.get_my_reports()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_me uuid := app.my_main_profile_id();
begin
  if v_me is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object(
             'id', r.id,
             'target_type', r.target_type,
             'target_id', r.target_id,
             'target_text', left(app.moderation_target(r.target_type, r.target_id) ->> 'text', 120),
             'reason', r.reason,
             'details', r.details,
             'status', r.status,
             'created_at', r.created_at,
             'updated_at', r.updated_at,
             'handled_at', r.handled_at)
           order by r.created_at desc)
    from public.reports r
    where r.reporter_profile_id = v_me and r.created_at > now() - interval '12 months'
  ), '[]'::jsonb);
end;
$$;
revoke all on function public.get_my_reports() from public, anon;
grant execute on function public.get_my_reports() to authenticated;

-- Kennzahlen für den DSA-Transparenzbericht (Art. 15, 24)
create or replace function public.admin_get_dsa_stats(p_from date default null, p_to date default null)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_from timestamptz := coalesce(p_from, (now() - interval '6 months')::date);
  v_to   timestamptz := coalesce(p_to, now()::date) + interval '1 day';
begin
  perform app.require_admin();
  return (
    with r as (
      select * from public.reports where created_at >= v_from and created_at < v_to
    )
    select jsonb_build_object(
      'from', v_from::date,
      'to', (v_to - interval '1 day')::date,
      'reports', (select count(*) from r),
      'open', (select count(*) from r where status in ('open', 'in_review')),
      'resolved', (select count(*) from r where status = 'resolved'),
      'rejected', (select count(*) from r where status = 'rejected'),
      'by_target', (select coalesce(jsonb_object_agg(target_type, n), '{}'::jsonb)
                    from (select target_type, count(*) n from r group by 1) x),
      'by_reason', (select coalesce(jsonb_object_agg(reason, n), '{}'::jsonb)
                    from (select reason, count(*) n from r group by 1) x),
      'median_hours', (select round((percentile_cont(0.5) within group (
                                       order by extract(epoch from handled_at - created_at)) / 3600)::numeric, 1)
                       from r where handled_at is not null),
      'auto_offline', (select count(distinct e.video_id) from public.moderation_events e
                       where e.provider = 'reports' and e.created_at >= v_from and e.created_at < v_to),
      'actions', (select coalesce(jsonb_object_agg(action, n), '{}'::jsonb)
                  from (select action, count(*) n from public.moderation_actions
                        where created_at >= v_from and created_at < v_to group by 1) x),
      'appeals', (select count(*) from public.moderation_actions
                  where appeal_status is not null and created_at >= v_from and created_at < v_to),
      'appeals_reverted', (select count(*) from public.moderation_actions
                           where appeal_status = 'reverted' and created_at >= v_from and created_at < v_to),
      'video_rejections', (select count(*) from public.moderation_events
                           where provider = 'admin' and verdict = 'reject'
                             and created_at >= v_from and created_at < v_to)
    )
  );
end;
$$;
revoke all on function public.admin_get_dsa_stats(date, date) from public, anon;
grant execute on function public.admin_get_dsa_stats(date, date) to authenticated;

-- Datenexport ergänzt: Einwilligungen und eigene Meldungen
alter function public.export_my_data() rename to export_my_data_v2;
alter function public.export_my_data_v2() set schema app;
revoke all on function app.export_my_data_v2() from public, anon, authenticated;

create or replace function public.export_my_data()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_main uuid := app.my_main_profile_id();
begin
  return app.export_my_data_v2() || jsonb_build_object(
    'consents', (select coalesce(jsonb_agg(jsonb_build_object('kind', c.kind, 'granted', c.granted,
                                                              'source', c.source, 'created_at', c.created_at)
                                           order by c.created_at), '[]'::jsonb)
                 from public.consent_events c where c.account_id = auth.uid()),
    'reports', (select coalesce(jsonb_agg(jsonb_build_object('target_type', r.target_type, 'target_id', r.target_id,
                                                             'reason', r.reason, 'details', r.details,
                                                             'status', r.status, 'created_at', r.created_at,
                                                             'handled_at', r.handled_at)
                                          order by r.created_at), '[]'::jsonb)
                from public.reports r where r.reporter_profile_id = v_main)
  );
end;
$$;
revoke all on function public.export_my_data() from public, anon;
grant execute on function public.export_my_data() to authenticated;

-- Klick-Tracking: Profilbezug nur mit serverseitiger Einwilligung
-- (zusätzlich zum consent-Flag der App in der Edge Function shop-click)
alter function public.click_resolve(uuid, uuid, uuid) rename to click_resolve_v1;
alter function public.click_resolve_v1(uuid, uuid, uuid) set schema app;
revoke all on function app.click_resolve_v1(uuid, uuid, uuid) from public, anon, authenticated;

create or replace function public.click_resolve(
  p_video_id   uuid default null,
  p_link_id    uuid default null,
  p_profile_id uuid default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v jsonb := app.click_resolve_v1(p_video_id, p_link_id, p_profile_id);
begin
  if not app.has_analytics_consent() then
    v := v || jsonb_build_object('profile_id', null);
  end if;
  return v;
end;
$$;
revoke all on function public.click_resolve(uuid, uuid, uuid) from public, anon;
grant execute on function public.click_resolve(uuid, uuid, uuid) to authenticated;
