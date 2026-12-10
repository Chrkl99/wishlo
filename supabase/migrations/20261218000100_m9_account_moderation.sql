-- =============================================================================
-- Meilenstein 9: Konto löschen, Datenexport, Melde-Warteschlange (Admin),
-- Begründung + Widerspruch (Digital Services Act), Kennzahlen.
-- =============================================================================

-- ---------------------------------------------------------------------------
-- Schema
-- ---------------------------------------------------------------------------

-- Konto: Admin-Recht und Sperre. Nie vom Client schreibbar.
alter table public.accounts
  add column is_admin   boolean not null default false,
  add column banned_at  timestamptz,
  add column ban_reason text check (char_length(ban_reason) <= 1000),
  add column pre_ban_visibility public.profile_visibility;

revoke update on public.accounts from authenticated, anon;
grant update (locale, country) on public.accounts to authenticated;

-- Profile, die an Geld hängen (Gruppen, Zahlungen, Auszahlungen), bleiben nach
-- dem Löschen des Kontos als anonymer Platzhalter stehen: ohne Konto, ohne
-- persönliche Daten außer dem Vornamen, den die Gruppe ohnehin kennt.
alter table public.profiles
  add column deleted_at timestamptz;
alter table public.profiles alter column account_id drop not null;
alter table public.profiles
  add constraint profile_has_account check (account_id is not null or deleted_at is not null);
alter table public.profiles drop constraint child_full_birthday;
alter table public.profiles
  add constraint child_full_birthday check (
    type = 'main' or deleted_at is not null
    or (birth_day is not null and birth_month is not null and birth_year is not null));

-- Typ und Konto bleiben für Clients unveränderlich; Backend-Funktionen
-- (Löschen, Übergabe eines Kinderprofils) dürfen sie setzen.
create or replace function app.protect_profile_identity()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if app.is_client_call()
     and (new.type is distinct from old.type or new.account_id is distinct from old.account_id
          or new.deleted_at is distinct from old.deleted_at) then
    raise exception 'profile type and account cannot be changed' using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

-- Vormerkungen anderer „für" ein gelöschtes Profil behalten den Namen als Text
-- (sonst verletzt ON DELETE SET NULL die Regel „für wen" ist gesetzt).
create or replace function app.keep_earmark_label()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.earmarks set for_label = coalesce(for_label, left(old.name, 60))
  where for_profile_id = old.id;
  return old;
end;
$$;
create trigger profiles_keep_earmark_label before delete on public.profiles
  for each row execute function app.keep_earmark_label();

-- Aufräum-Warteschlange für Dateien in Storage und Mux (Edge Function
-- delete-account arbeitet sie ab, Wiederholung per Cron).
create table public.media_cleanup (
  id           bigint generated always as identity primary key,
  bucket       text,
  path         text,
  mux_asset_id text,
  attempts     integer not null default 0,
  locked_until timestamptz,
  last_error   text,
  created_at   timestamptz not null default now(),
  constraint media_cleanup_target check ((bucket is not null and path is not null) or mux_asset_id is not null)
);
alter table public.media_cleanup enable row level security;

-- Moderations-Entscheidungen mit Begründung und Widerspruch
create table public.moderation_actions (
  id                uuid primary key default gen_random_uuid(),
  target_type       public.report_target not null,
  target_id         uuid not null,
  action            text not null check (action in ('hide', 'delete', 'ban')),
  reason            text not null check (char_length(reason) between 3 and 1000),
  target_account_id uuid references public.accounts (id) on delete set null,
  target_preview    text check (char_length(target_preview) <= 300),
  admin_account_id  uuid references public.accounts (id) on delete set null,
  created_at        timestamptz not null default now(),
  appeal_text       text check (char_length(appeal_text) between 3 and 2000),
  appealed_at       timestamptz,
  appeal_status     text check (appeal_status in ('open', 'upheld', 'reverted')),
  appeal_note       text check (char_length(appeal_note) <= 1000),
  appeal_decided_at timestamptz,
  constraint appeal_complete check ((appeal_status is null) = (appealed_at is null))
);
create index moderation_actions_account_idx on public.moderation_actions (target_account_id, created_at desc);
create index moderation_actions_appeal_idx on public.moderation_actions (appealed_at) where appeal_status = 'open';
alter table public.moderation_actions enable row level security;
create policy "own moderation actions" on public.moderation_actions
  for select to authenticated
  using (target_account_id = auth.uid());

insert into public.app_settings (key, value) values
  ('strikes_until_ban', '3'::jsonb),
  ('strike_window_days', '365'::jsonb),
  ('appeal_window_days', '14'::jsonb)
on conflict (key) do nothing;

-- ---------------------------------------------------------------------------
-- Helfer
-- ---------------------------------------------------------------------------
create or replace function app.is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((select a.is_admin and a.banned_at is null from public.accounts a where a.id = auth.uid()), false);
$$;
grant execute on function app.is_admin() to authenticated, anon, service_role;

create or replace function app.require_admin()
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not app.is_admin() then
    raise exception 'admins only' using errcode = 'insufficient_privilege';
  end if;
end;
$$;

-- Keine Benachrichtigungen an gelöschte Profile
create or replace function app.notify(p_profile_id uuid, p_kind text, p_group_id uuid,
                                      p_data jsonb default '{}'::jsonb, p_dedupe text default null)
returns void
language sql
volatile
security definer
set search_path = ''
as $$
  -- Sicherheitsnetz: nie an die Empfängerseite (Inhaber des beschenkten Hauptprofils)
  insert into public.notifications (profile_id, kind, group_id, data, dedupe_key)
  select p_profile_id, p_kind, p_group_id, p_data, p_dedupe
  where not exists (
    select 1 from public.gift_groups g
    join public.profiles rp on rp.id = g.recipient_profile_id
    join public.profiles np on np.id = p_profile_id
    where g.id = p_group_id and rp.type = 'main' and rp.account_id = np.account_id
  )
  and exists (select 1 from public.profiles p where p.id = p_profile_id and p.deleted_at is null)
  on conflict (dedupe_key) do nothing;
$$;

-- ---------------------------------------------------------------------------
-- Konto löschen
-- ---------------------------------------------------------------------------

-- Was das Löschen verhindert: nur Gruppen, die ich organisiere und in denen
-- Geld liegt oder eine Auszahlung läuft. (Gruppen, in denen ich Empfänger
-- bin, tauchen hier nie auf – der Beschenkte erfährt nichts.)
create or replace function app.deletion_blockers(p_account_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
           'group_id', g.id,
           'title', coalesce(g.title, pr.title),
           'status', g.status,
           'collected_cents', g.collected_cents,
           'currency', g.currency,
           'reason', case when exists (select 1 from public.payouts po
                                       where po.group_id = g.id and po.status = 'pending')
                          then 'payout_pending' else 'money' end)
           order by g.created_at), '[]'::jsonb)
  from public.gift_groups g
  join public.profiles op on op.id = g.organizer_profile_id
  left join public.products pr on pr.id = g.product_id
  where op.account_id = p_account_id
    and (
      (g.status in ('open', 'funded')
       and (g.collected_cents > 0
            or exists (select 1 from public.payments p
                       where p.group_id = g.id and p.status = 'pending' and p.processing)))
      or exists (select 1 from public.payouts po where po.group_id = g.id and po.status = 'pending')
    );
$$;

create or replace function public.get_account_deletion_blockers()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  return app.deletion_blockers(auth.uid());
end;
$$;

-- Ein Profil zum Platzhalter machen: alle persönlichen Daten weg, Geldspuren bleiben.
create or replace function app.tombstone_profile(p_profile_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  r record;
begin
  update public.earmarks e set for_label = coalesce(e.for_label, left(p.name, 60))
  from public.profiles p
  where p.id = p_profile_id and e.for_profile_id = p.id;

  -- Alles, was am Profil hängt, wie beim Löschen behandeln – außer den
  -- Tabellen, die Geld dokumentieren, und Nachrichten (schon geleert).
  for r in
    select c.conrelid::regclass as tbl, a.attname as col, c.confdeltype as rule
    from pg_constraint c
    join pg_attribute a on a.attrelid = c.conrelid and a.attnum = c.conkey[1]
    where c.contype = 'f' and c.confrelid = 'public.profiles'::regclass
      and c.conrelid not in ('public.gift_groups'::regclass, 'public.group_members'::regclass,
                             'public.payouts'::regclass, 'public.messages'::regclass,
                             'public.profiles'::regclass)
  loop
    if r.rule = 'c' then
      execute format('delete from %s where %I = $1', r.tbl, r.col) using p_profile_id;
    elsif r.rule = 'n' then
      execute format('update %s set %I = null where %I = $1', r.tbl, r.col, r.col) using p_profile_id;
    end if;
  end loop;

  update public.profiles
  set account_id = null, deleted_at = now(), handle = null, avatar_url = null, avatar_preset = null,
      bio = null, birth_day = null, birth_month = null, birth_year = null,
      visibility = case when type = 'main' then 'link'::public.profile_visibility else visibility end
  where id = p_profile_id;
end;
$$;

-- Löscht ein Konto vollständig (nur Service-Rolle, Aufruf über Edge Function
-- delete-account nach frischer Anmeldung). Liefert die Dateien, die in Storage
-- und Mux noch entfernt werden müssen (stehen auch in media_cleanup).
create or replace function public.delete_account(p_account_id uuid)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_blockers jsonb;
  v_child    record;
  v_co       uuid;
  v_group    record;
  v_profile  record;
  v_first    bigint;
begin
  if not exists (select 1 from public.accounts where id = p_account_id) then
    raise exception 'account not found' using errcode = 'WL404';
  end if;
  v_blockers := app.deletion_blockers(p_account_id);
  if jsonb_array_length(v_blockers) > 0 then
    raise exception 'account has active gift groups' using errcode = 'WL409', hint = 'blocked';
  end if;

  -- 1. Dateien vormerken (Avatare, eigene Chat-Medien, Videos bei Mux)
  select coalesce(max(id), 0) into v_first from public.media_cleanup;
  insert into public.media_cleanup (bucket, path)
  select o.bucket_id, o.name
  from storage.objects o
  where (o.bucket_id = 'avatars' and (storage.foldername(o.name))[1] = p_account_id::text)
     or (o.bucket_id = 'chat-media' and o.owner_id = p_account_id::text);
  insert into public.media_cleanup (mux_asset_id)
  select v.stream_id
  from public.videos v
  join public.profiles p on p.id = v.creator_profile_id
  where p.account_id = p_account_id and v.stream_id is not null;

  -- 2. Kinderprofile mit zweitem Elternteil an dieses übergeben
  for v_child in
    select p.id from public.profiles p where p.account_id = p_account_id and p.type = 'child'
  loop
    select pm.account_id into v_co
    from public.profile_managers pm
    where pm.profile_id = v_child.id and pm.account_id <> p_account_id
    order by pm.created_at
    limit 1;
    if v_co is not null then
      update public.profiles set account_id = v_co where id = v_child.id;
      delete from public.profile_managers where profile_id = v_child.id and account_id = p_account_id;
      update public.profile_managers set role = 'owner' where profile_id = v_child.id and account_id = v_co;
    end if;
  end loop;

  -- 3. Eigene Nachrichten für alle leeren
  update public.messages m
  set deleted_at = coalesce(m.deleted_at, now()), body = null, media_path = null,
      shared_video_id = null, shared_product_id = null
  from public.profiles p
  where p.account_id = p_account_id and m.sender_profile_id = p.id
    and (m.deleted_at is null or m.body is not null or m.media_path is not null);

  -- 4. Organisierte Gruppen ohne Geld abbrechen (Mitglieder werden benachrichtigt)
  for v_group in
    select g.id from public.gift_groups g
    join public.profiles op on op.id = g.organizer_profile_id
    where op.account_id = p_account_id and g.status in ('open', 'funded')
  loop
    perform app.close_group(v_group.id, 'cancelled');
  end loop;

  -- 5. Mitgliedschaften ohne Zahlung verlassen
  delete from public.group_members gm
  using public.profiles p
  where p.account_id = p_account_id and gm.profile_id = p.id and gm.role = 'member'
    and not exists (select 1 from public.payments pa where pa.member_id = gm.id);

  -- 6. Profile mit Geldspuren als Platzhalter behalten, den Rest löschen
  for v_profile in
    select p.id from public.profiles p
    where p.account_id = p_account_id
      and (exists (select 1 from public.gift_groups g
                   where g.recipient_profile_id = p.id or g.organizer_profile_id = p.id)
           or exists (select 1 from public.group_members gm where gm.profile_id = p.id)
           or exists (select 1 from public.payouts po where po.organizer_profile_id = p.id))
  loop
    perform app.tombstone_profile(v_profile.id);
  end loop;
  delete from public.profiles where account_id = p_account_id;

  -- 7. Login entfernen (löscht accounts und alles Übrige per Kaskade)
  delete from auth.users where id = p_account_id;

  return jsonb_build_object(
    'cleanup', (select coalesce(jsonb_agg(jsonb_build_object('id', c.id, 'bucket', c.bucket, 'path', c.path,
                                                           'mux_asset_id', c.mux_asset_id) order by c.id), '[]'::jsonb)
                from public.media_cleanup c where c.id > v_first));
end;
$$;

-- Warteschlange abarbeiten (Edge Function)
create or replace function public.claim_media_cleanup(p_limit integer default 50)
returns setof jsonb
language sql
volatile
security definer
set search_path = ''
as $$
  with picked as (
    select id from public.media_cleanup
    where (locked_until is null or locked_until < now()) and attempts < 10
    order by id
    limit least(greatest(p_limit, 1), 200)
    for update skip locked
  )
  update public.media_cleanup c
  set locked_until = now() + interval '5 minutes', attempts = c.attempts + 1
  from picked
  where c.id = picked.id
  returning jsonb_build_object('id', c.id, 'bucket', c.bucket, 'path', c.path, 'mux_asset_id', c.mux_asset_id);
$$;

create or replace function public.complete_media_cleanup(p_done bigint[], p_failed jsonb default '{}'::jsonb)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  delete from public.media_cleanup where id = any(coalesce(p_done, '{}'));
  update public.media_cleanup c
  set last_error = left(p_failed ->> c.id::text, 500), locked_until = null
  where p_failed ? c.id::text;
end;
$$;

-- ---------------------------------------------------------------------------
-- Datenexport (DSGVO Art. 15/20): alles, was ich selbst angelegt habe.
-- Gruppen, Reservierungen und Vormerkungen, die andere für mich planen,
-- sind bewusst nicht enthalten.
-- ---------------------------------------------------------------------------
create or replace function public.export_my_data()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_uid      uuid := auth.uid();
  v_main     uuid;
  v_profiles uuid[];
begin
  if v_uid is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  select id into v_main from public.profiles where account_id = v_uid and type = 'main';
  select coalesce(array_agg(p.id), '{}') into v_profiles
  from public.profiles p
  where p.account_id = v_uid
     or exists (select 1 from public.profile_managers pm where pm.profile_id = p.id and pm.account_id = v_uid);

  return jsonb_build_object(
    'format', 'wishlo-export-1',
    'exported_at', now(),
    'account', (select jsonb_build_object('id', a.id, 'email', a.email, 'phone', a.phone, 'country', a.country,
                                          'locale', a.locale, 'created_at', a.created_at)
                from public.accounts a where a.id = v_uid),
    'profiles', (select coalesce(jsonb_agg(jsonb_build_object(
                   'id', p.id, 'type', p.type, 'name', p.name, 'handle', p.handle, 'bio', p.bio,
                   'avatar_url', p.avatar_url, 'avatar_preset', p.avatar_preset,
                   'birth_day', p.birth_day, 'birth_month', p.birth_month, 'birth_year', p.birth_year,
                   'visibility', p.visibility, 'created_at', p.created_at,
                   'interests', (select coalesce(jsonb_agg(i.category_slug order by i.category_slug), '[]'::jsonb)
                                 from public.profile_interests i where i.profile_id = p.id),
                   'details', (select to_jsonb(d) - 'profile_id' from public.profile_details d where d.profile_id = p.id),
                   'address', (select to_jsonb(ad) - 'profile_id' from public.profile_addresses ad where ad.profile_id = p.id),
                   'wishlists', (select coalesce(jsonb_agg(jsonb_build_object(
                                   'id', w.id, 'kind', w.kind, 'title', w.title, 'occasion', w.occasion,
                                   'budget_cents', w.budget_cents, 'surprise_mode', w.surprise_mode,
                                   'shared_until', w.share_expires_at, 'created_at', w.created_at,
                                   'items', (select coalesce(jsonb_agg(jsonb_build_object(
                                               'product', pr.title, 'brand', pr.brand, 'priority', wi.priority,
                                               'note', wi.note, 'occasion', wi.occasion, 'hidden', wi.hidden,
                                               'created_at', wi.created_at) order by wi.sort_order, wi.created_at), '[]'::jsonb)
                                             from public.wishlist_items wi
                                             join public.products pr on pr.id = wi.product_id
                                             where wi.wishlist_id = w.id))
                                   order by w.sort_order, w.created_at), '[]'::jsonb)
                                 from public.wishlists w where w.profile_id = p.id))
                   order by p.type desc, p.created_at), '[]'::jsonb)
                 from public.profiles p where p.id = any(v_profiles)),
    'reactions', (select coalesce(jsonb_agg(jsonb_build_object(
                    'profile_id', r.profile_id, 'type', r.type, 'product', pr.title, 'video_id', r.video_id,
                    'created_at', r.created_at) order by r.created_at), '[]'::jsonb)
                  from public.reactions r join public.products pr on pr.id = r.product_id
                  where r.profile_id = any(v_profiles)),
    'saves', (select coalesce(jsonb_agg(jsonb_build_object(
                'video_id', s.video_id, 'folder', f.name, 'created_at', s.created_at) order by s.created_at), '[]'::jsonb)
              from public.saves s left join public.save_folders f on f.id = s.folder_id
              where s.profile_id = v_main),
    'earmarks', (select coalesce(jsonb_agg(jsonb_build_object(
                   'product', pr.title, 'for', e.for_label, 'created_at', e.created_at) order by e.created_at), '[]'::jsonb)
                 from public.earmarks e join public.products pr on pr.id = e.product_id
                 where e.profile_id = v_main),
    'videos', (select coalesce(jsonb_agg(jsonb_build_object(
                 'id', v.id, 'caption', v.caption, 'product', pr.title, 'status', v.status, 'tags', v.tags,
                 'is_ad', v.is_ad, 'playback_id', v.playback_id, 'created_at', v.created_at,
                 'published_at', v.published_at) order by v.created_at), '[]'::jsonb)
               from public.videos v join public.products pr on pr.id = v.product_id
               where v.creator_profile_id = v_main),
    'comments', (select coalesce(jsonb_agg(jsonb_build_object(
                   'video_id', c.video_id, 'body', c.body, 'status', c.status, 'created_at', c.created_at)
                   order by c.created_at), '[]'::jsonb)
                 from public.comments c where c.profile_id = v_main),
    'friends', (select coalesce(jsonb_agg(jsonb_build_object(
                  'name', o.name, 'handle', o.handle, 'status', f.status, 'since', f.created_at)
                  order by f.created_at), '[]'::jsonb)
                from public.friendships f
                join public.profiles o on o.id = case when f.profile_a = v_main then f.profile_b else f.profile_a end
                where v_main in (f.profile_a, f.profile_b)),
    'follows', (select coalesce(jsonb_agg(jsonb_build_object('handle', o.handle, 'since', fo.created_at)), '[]'::jsonb)
                from public.follows fo join public.profiles o on o.id = fo.creator_id
                where fo.follower_id = v_main),
    'blocked', (select coalesce(jsonb_agg(jsonb_build_object('name', o.name, 'since', b.created_at)), '[]'::jsonb)
                from public.blocks b join public.profiles o on o.id = b.blocked_id
                where b.blocker_id = v_main),
    'reservations', (select coalesce(jsonb_agg(jsonb_build_object(
                       'product', pr.title, 'created_at', r.created_at) order by r.created_at), '[]'::jsonb)
                     from public.reservations r
                     join public.wishlist_items wi on wi.id = r.wishlist_item_id
                     join public.products pr on pr.id = wi.product_id
                     where r.reserved_by_profile_id = v_main),
    'gift_groups', (select coalesce(jsonb_agg(jsonb_build_object(
                      'group_id', g.id, 'title', coalesce(g.title, pr.title), 'role', gm.role,
                      'status', g.status, 'share_cents', gm.share_cents, 'joined_at', gm.joined_at,
                      'payments', (select coalesce(jsonb_agg(jsonb_build_object(
                                     'amount_cents', pa.amount_cents, 'fee_cents', pa.fee_cents,
                                     'currency', pa.currency, 'method', pa.method, 'status', pa.status,
                                     'refunded_cents', pa.refunded_cents, 'created_at', pa.created_at)
                                     order by pa.created_at), '[]'::jsonb)
                                   from public.payments pa where pa.member_id = gm.id))
                      order by gm.joined_at), '[]'::jsonb)
                    from public.group_members gm
                    join public.gift_groups g on g.id = gm.group_id
                    left join public.products pr on pr.id = g.product_id
                    where gm.profile_id = v_main and not app.is_recipient_side(g.id)),
    'messages', (select coalesce(jsonb_agg(jsonb_build_object(
                   'conversation_id', m.conversation_id, 'type', m.type, 'body', m.body,
                   'media_path', m.media_path, 'deleted_at', m.deleted_at, 'created_at', m.created_at)
                   order by m.created_at), '[]'::jsonb)
                 from public.messages m where m.sender_profile_id = v_main),
    'reports', (select coalesce(jsonb_agg(jsonb_build_object(
                  'target_type', r.target_type, 'target_id', r.target_id, 'reason', r.reason,
                  'status', r.status, 'created_at', r.created_at) order by r.created_at), '[]'::jsonb)
                from public.reports r where r.reporter_profile_id = v_main),
    'moderation', (select coalesce(jsonb_agg(jsonb_build_object(
                     'target_type', ma.target_type, 'action', ma.action, 'reason', ma.reason,
                     'created_at', ma.created_at, 'appeal_text', ma.appeal_text, 'appeal_status', ma.appeal_status)
                     order by ma.created_at), '[]'::jsonb)
                   from public.moderation_actions ma where ma.target_account_id = v_uid),
    'notifications', (select coalesce(jsonb_agg(jsonb_build_object(
                        'kind', n.kind, 'data', n.data, 'created_at', n.created_at, 'read_at', n.read_at)
                        order by n.created_at), '[]'::jsonb)
                      from public.notifications n where n.profile_id = v_main)
  );
end;
$$;

-- ---------------------------------------------------------------------------
-- Moderation: Warteschlange, Entscheidungen, Widerspruch
-- ---------------------------------------------------------------------------

-- Wem gehört der Inhalt? (Konto + Kurzvorschau)
create or replace function app.moderation_target(p_type public.report_target, p_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select case p_type
    when 'video' then (
      select jsonb_build_object('exists', true, 'account_id', p.account_id, 'profile_id', p.id,
                                'author_name', p.name, 'author_handle', p.handle,
                                'text', v.caption, 'status', v.status, 'thumbnail_url', v.thumbnail_url,
                                'playback_id', v.playback_id, 'product', pr.title,
                                'moderation_reason', v.moderation_reason)
      from public.videos v
      join public.profiles p on p.id = v.creator_profile_id
      left join public.products pr on pr.id = v.product_id
      where v.id = p_id)
    when 'comment' then (
      select jsonb_build_object('exists', true, 'account_id', p.account_id, 'profile_id', p.id,
                                'author_name', p.name, 'author_handle', p.handle,
                                'text', c.body, 'status', c.status, 'video_id', c.video_id)
      from public.comments c join public.profiles p on p.id = c.profile_id
      where c.id = p_id)
    when 'message' then (
      select jsonb_build_object('exists', true, 'account_id', p.account_id, 'profile_id', p.id,
                                'author_name', p.name, 'author_handle', p.handle,
                                'text', m.body, 'type', m.type,
                                'status', case when m.deleted_at is null then 'visible' else 'removed' end)
      from public.messages m left join public.profiles p on p.id = m.sender_profile_id
      where m.id = p_id)
    when 'profile' then (
      select jsonb_build_object('exists', true, 'account_id', p.account_id, 'profile_id', p.id,
                                'author_name', p.name, 'author_handle', p.handle,
                                'text', p.bio, 'avatar_url', p.avatar_url,
                                'status', case when a.banned_at is null then 'visible' else 'banned' end)
      from public.profiles p left join public.accounts a on a.id = p.account_id
      where p.id = p_id)
  end;
$$;

create or replace function app.strike_count(p_account_id uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select count(*)::int from public.moderation_actions ma
  where ma.target_account_id = p_account_id and ma.action in ('hide', 'delete')
    and ma.appeal_status is distinct from 'reverted'
    and ma.created_at > now() - make_interval(days => app.setting_int('strike_window_days', 365));
$$;

-- Warteschlange: gemeldete Inhalte (gruppiert) und Videos aus der
-- automatischen Prüfung. p_state: 'open' oder 'closed' (Verlauf).
create or replace function public.admin_get_queue(p_state text default 'open', p_limit integer default 100)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_result jsonb;
begin
  perform app.require_admin();
  if p_state not in ('open', 'closed') then
    raise exception 'invalid state' using errcode = '22023', hint = 'state';
  end if;

  with reported as (
    select r.target_type, r.target_id,
           count(*)::int as report_count,
           count(distinct r.reporter_profile_id)::int as reporter_count,
           jsonb_agg(jsonb_build_object('reason', r.reason, 'created_at', r.created_at, 'status', r.status)
                     order by r.created_at desc) as reports,
           min(r.created_at) as first_at,
           max(r.created_at) as last_at
    from public.reports r
    where (p_state = 'open' and r.status in ('open', 'in_review'))
       or (p_state = 'closed' and r.status in ('resolved', 'rejected'))
    group by r.target_type, r.target_id
  ),
  auto as (
    select 'video'::public.report_target as target_type, v.id as target_id, 0 as report_count,
           0 as reporter_count, '[]'::jsonb as reports, v.created_at as first_at, v.created_at as last_at
    from public.videos v
    where p_state = 'open' and v.status = 'review'
      and not exists (select 1 from reported x where x.target_type = 'video' and x.target_id = v.id)
  ),
  items as (
    select * from reported
    union all
    select * from auto
  )
  select coalesce(jsonb_agg(jsonb_build_object(
           'target_type', i.target_type,
           'target_id', i.target_id,
           'source', case when i.report_count = 0 then 'auto' else 'reports' end,
           'report_count', i.report_count,
           'reporter_count', i.reporter_count,
           'reports', i.reports,
           'first_at', i.first_at,
           'last_at', i.last_at,
           'target', app.moderation_target(i.target_type, i.target_id) - 'account_id',
           'strikes', app.strike_count((app.moderation_target(i.target_type, i.target_id) ->> 'account_id')::uuid),
           'actions', (select coalesce(jsonb_agg(jsonb_build_object('action', ma.action, 'reason', ma.reason,
                                                                    'created_at', ma.created_at,
                                                                    'appeal_status', ma.appeal_status)
                                                 order by ma.created_at desc), '[]'::jsonb)
                       from public.moderation_actions ma
                       where ma.target_type = i.target_type and ma.target_id = i.target_id))
           order by case when p_state = 'open' then i.reporter_count end desc nulls last,
                    case when p_state = 'open' then i.first_at end asc,
                    i.last_at desc), '[]'::jsonb)
  into v_result
  from (select * from items
        order by case when p_state = 'open' then reporter_count end desc nulls last,
                 case when p_state = 'open' then first_at end asc,
                 last_at desc
        limit least(greatest(p_limit, 1), 500)) i;
  return v_result;
end;
$$;

-- Konto sperren / entsperren (Login gesperrt, Sitzungen beendet)
create or replace function app.set_account_ban(p_account_id uuid, p_ban boolean, p_reason text)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  if p_ban then
    update public.accounts a
    set banned_at = coalesce(a.banned_at, now()), ban_reason = p_reason,
        pre_ban_visibility = case when a.banned_at is null
                                  then (select p.visibility from public.profiles p
                                        where p.account_id = a.id and p.type = 'main')
                                  else a.pre_ban_visibility end
    where a.id = p_account_id;
    update auth.users set banned_until = now() + interval '100 years' where id = p_account_id;
    delete from auth.sessions where user_id = p_account_id;
    -- Profil aus Suche und Besucheransicht nehmen
    update public.profiles set visibility = 'link'
    where account_id = p_account_id and type = 'main';
  else
    update public.profiles p set visibility = a.pre_ban_visibility
    from public.accounts a
    where a.id = p_account_id and p.account_id = a.id and p.type = 'main' and a.pre_ban_visibility is not null;
    update public.accounts
    set banned_at = null, ban_reason = null, pre_ban_visibility = null
    where id = p_account_id;
    update auth.users set banned_until = null where id = p_account_id;
  end if;
end;
$$;

-- Entscheidung zu einem gemeldeten oder automatisch markierten Inhalt.
--   dismiss: Meldungen abweisen, Inhalt wieder sichtbar
--   hide:    ausblenden (Video entfernt, Kommentar verborgen, Nachricht geleert)
--   delete:  endgültig löschen (Video, Kommentar)
--   ban:     Konto sperren (Inhalt wird zusätzlich ausgeblendet)
-- Bei hide/delete/ban: Begründung Pflicht, Betroffener wird benachrichtigt
-- und kann Widerspruch einlegen.
create or replace function public.admin_resolve(
  p_target_type public.report_target,
  p_target_id   uuid,
  p_action      text,
  p_reason      text default null
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_target  jsonb;
  v_account uuid;
  v_profile uuid;
  v_action  uuid;
  v_reason  text := nullif(btrim(coalesce(p_reason, '')), '');
  v_strikes integer;
begin
  perform app.require_admin();
  if p_action not in ('dismiss', 'hide', 'delete', 'ban')
     or (p_target_type = 'profile' and p_action in ('hide', 'delete'))
     or (p_target_type = 'message' and p_action = 'delete') then
    raise exception 'invalid action' using errcode = '22023', hint = 'action';
  end if;
  if p_action <> 'dismiss' and (v_reason is null or char_length(v_reason) < 3) then
    raise exception 'reason required' using errcode = '22023', hint = 'reason';
  end if;

  v_target := app.moderation_target(p_target_type, p_target_id);
  if v_target is null and p_action <> 'dismiss' then
    raise exception 'target not found' using errcode = 'WL404';
  end if;
  v_account := (v_target ->> 'account_id')::uuid;
  v_profile := (v_target ->> 'profile_id')::uuid;
  if p_action = 'ban' and v_account is null then
    raise exception 'no account' using errcode = 'WL409', hint = 'no_account';
  end if;
  if p_action = 'ban' and v_account = auth.uid() then
    raise exception 'cannot ban yourself' using errcode = 'WL409', hint = 'self';
  end if;

  if p_action = 'dismiss' then
    update public.reports set status = 'rejected'
    where target_type = p_target_type and target_id = p_target_id and status in ('open', 'in_review');
    if p_target_type = 'video' then
      update public.videos set status = 'live', published_at = coalesce(published_at, now()),
                               moderated_at = now()
      where id = p_target_id and status = 'review';
    elsif p_target_type = 'comment' then
      update public.comments set status = 'visible' where id = p_target_id and status = 'hidden';
    end if;
    return jsonb_build_object('action', 'dismiss');
  end if;

  -- Inhalt behandeln
  if p_target_type = 'video' then
    if p_action = 'delete' then
      insert into public.media_cleanup (mux_asset_id)
      select stream_id from public.videos where id = p_target_id and stream_id is not null;
      delete from public.videos where id = p_target_id;
    else
      update public.videos set status = 'removed', moderation_reason = v_reason, moderated_at = now()
      where id = p_target_id;
    end if;
  elsif p_target_type = 'comment' then
    if p_action = 'delete' then
      delete from public.comments where id = p_target_id;
    else
      update public.comments set status = 'removed' where id = p_target_id;
    end if;
  elsif p_target_type = 'message' then
    update public.messages
    set deleted_at = coalesce(deleted_at, now()), body = null, media_path = null,
        shared_video_id = null, shared_product_id = null
    where id = p_target_id;
  end if;

  if p_action = 'ban' then
    perform app.set_account_ban(v_account, true, v_reason);
  end if;

  update public.reports set status = 'resolved'
  where target_type = p_target_type and target_id = p_target_id and status in ('open', 'in_review');

  insert into public.moderation_actions (target_type, target_id, action, reason, target_account_id,
                                         target_preview, admin_account_id)
  values (p_target_type, p_target_id, p_action, v_reason, v_account,
          left(v_target ->> 'text', 300), auth.uid())
  returning id into v_action;

  if v_profile is not null and p_action <> 'ban' then
    perform app.notify(v_profile, 'moderation', null,
                       jsonb_build_object('action_id', v_action, 'target_type', p_target_type,
                                          'action', p_action, 'reason', v_reason),
                       'moderation:' || v_action);
  end if;

  v_strikes := case when v_account is null then 0 else app.strike_count(v_account) end;
  return jsonb_build_object(
    'action', p_action,
    'action_id', v_action,
    'strikes', v_strikes,
    'ban_suggested', p_action <> 'ban' and v_account is not null
                     and v_strikes >= app.setting_int('strikes_until_ban', 3)
                     and not exists (select 1 from public.accounts where id = v_account and banned_at is not null));
end;
$$;

-- Mein Moderationsverlauf (App: Hinweis + Widerspruch)
create or replace function public.get_my_moderation_actions()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
           'id', ma.id, 'target_type', ma.target_type, 'target_id', ma.target_id, 'action', ma.action,
           'reason', ma.reason, 'preview', ma.target_preview, 'created_at', ma.created_at,
           'appeal_text', ma.appeal_text, 'appealed_at', ma.appealed_at, 'appeal_status', ma.appeal_status,
           'appeal_note', ma.appeal_note, 'appeal_decided_at', ma.appeal_decided_at,
           'can_appeal', ma.appeal_status is null
                         and ma.created_at > now() - make_interval(days => app.setting_int('appeal_window_days', 14)))
           order by ma.created_at desc), '[]'::jsonb)
  from public.moderation_actions ma
  where ma.target_account_id = auth.uid();
$$;

create or replace function public.appeal_moderation_action(p_action_id uuid, p_text text)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_action public.moderation_actions;
  v_text   text := btrim(coalesce(p_text, ''));
begin
  select * into v_action from public.moderation_actions where id = p_action_id for update;
  if v_action.id is null or v_action.target_account_id is distinct from auth.uid() then
    raise exception 'action not found' using errcode = 'WL404';
  end if;
  if char_length(v_text) not between 3 and 2000 then
    raise exception 'invalid text' using errcode = '22023', hint = 'text';
  end if;
  if v_action.appeal_status is not null then
    raise exception 'already appealed' using errcode = 'WL409', hint = 'already_appealed';
  end if;
  if v_action.created_at < now() - make_interval(days => app.setting_int('appeal_window_days', 14)) then
    raise exception 'too late' using errcode = 'WL409', hint = 'too_late';
  end if;
  update public.moderation_actions
  set appeal_text = v_text, appealed_at = now(), appeal_status = 'open'
  where id = p_action_id;
end;
$$;

-- Offene Widersprüche (Admin)
create or replace function public.admin_get_appeals()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  return (
    select coalesce(jsonb_agg(jsonb_build_object(
             'id', ma.id, 'target_type', ma.target_type, 'target_id', ma.target_id, 'action', ma.action,
             'reason', ma.reason, 'preview', ma.target_preview, 'created_at', ma.created_at,
             'appeal_text', ma.appeal_text, 'appealed_at', ma.appealed_at,
             'target', app.moderation_target(ma.target_type, ma.target_id) - 'account_id')
             order by ma.appealed_at), '[]'::jsonb)
    from public.moderation_actions ma
    where ma.appeal_status = 'open');
end;
$$;

-- Widerspruch entscheiden: bestätigen oder rückgängig machen
create or replace function public.admin_decide_appeal(p_action_id uuid, p_revert boolean, p_note text default null)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_action  public.moderation_actions;
  v_profile uuid;
begin
  perform app.require_admin();
  select * into v_action from public.moderation_actions where id = p_action_id for update;
  if v_action.id is null or v_action.appeal_status is distinct from 'open' then
    raise exception 'no open appeal' using errcode = 'WL404';
  end if;

  if p_revert then
    if v_action.action = 'ban' then
      perform app.set_account_ban(v_action.target_account_id, false, null);
    end if;
    if v_action.target_type = 'video' then
      update public.videos set status = 'live', moderation_reason = null, moderated_at = now()
      where id = v_action.target_id and status = 'removed';
    elsif v_action.target_type = 'comment' then
      update public.comments set status = 'visible' where id = v_action.target_id and status = 'removed';
    end if;
  end if;

  update public.moderation_actions
  set appeal_status = case when p_revert then 'reverted' else 'upheld' end,
      appeal_note = nullif(btrim(coalesce(p_note, '')), ''),
      appeal_decided_at = now()
  where id = p_action_id;

  select id into v_profile from public.profiles
  where account_id = v_action.target_account_id and type = 'main';
  if v_profile is not null then
    perform app.notify(v_profile, 'appeal_decided', null,
                       jsonb_build_object('action_id', v_action.id, 'target_type', v_action.target_type,
                                          'reverted', p_revert),
                       'appeal:' || v_action.id);
  end if;
end;
$$;

-- Kennzahlen aus der Datenbank (Ergänzung zu PostHog)
create or replace function public.admin_get_kpis()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  return jsonb_build_object(
    'accounts_total', (select count(*) from public.accounts),
    'accounts_7d', (select count(*) from public.accounts where created_at > now() - interval '7 days'),
    'main_profiles_sharing', (select count(distinct w.profile_id) from public.wishlists w
                              join public.profiles p on p.id = w.profile_id
                              where w.share_token is not null and p.type = 'main'),
    'child_lists_shared', (select count(*) from public.wishlists w
                           join public.profiles p on p.id = w.profile_id
                           where w.share_token is not null and p.type = 'child'),
    'groups_total', (select count(*) from public.gift_groups),
    'groups_funded', (select count(*) from public.gift_groups where funded_at is not null),
    'open_reports', (select count(distinct (target_type, target_id)) from public.reports
                     where status in ('open', 'in_review')),
    'videos_in_review', (select count(*) from public.videos where status = 'review'),
    'open_appeals', (select count(*) from public.moderation_actions where appeal_status = 'open'));
end;
$$;

create or replace function public.am_i_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select app.is_admin();
$$;

-- ---------------------------------------------------------------------------
-- Rechte
-- ---------------------------------------------------------------------------
revoke execute on function public.delete_account(uuid) from public, anon, authenticated;
revoke execute on function public.claim_media_cleanup(integer) from public, anon, authenticated;
revoke execute on function public.complete_media_cleanup(bigint[], jsonb) from public, anon, authenticated;
grant execute on function public.delete_account(uuid) to service_role;
grant execute on function public.claim_media_cleanup(integer) to service_role;
grant execute on function public.complete_media_cleanup(bigint[], jsonb) to service_role;

revoke execute on function public.get_account_deletion_blockers() from public, anon;
revoke execute on function public.export_my_data() from public, anon;
revoke execute on function public.get_my_moderation_actions() from public, anon;
revoke execute on function public.appeal_moderation_action(uuid, text) from public, anon;
revoke execute on function public.admin_get_queue(text, integer) from public, anon;
revoke execute on function public.admin_resolve(public.report_target, uuid, text, text) from public, anon;
revoke execute on function public.admin_get_appeals() from public, anon;
revoke execute on function public.admin_decide_appeal(uuid, boolean, text) from public, anon;
revoke execute on function public.admin_get_kpis() from public, anon;
revoke execute on function public.am_i_admin() from public, anon;
grant execute on function public.get_account_deletion_blockers() to authenticated;
grant execute on function public.export_my_data() to authenticated;
grant execute on function public.get_my_moderation_actions() to authenticated;
grant execute on function public.appeal_moderation_action(uuid, text) to authenticated;
grant execute on function public.admin_get_queue(text, integer) to authenticated;
grant execute on function public.admin_resolve(public.report_target, uuid, text, text) to authenticated;
grant execute on function public.admin_get_appeals() to authenticated;
grant execute on function public.admin_decide_appeal(uuid, boolean, text) to authenticated;
grant execute on function public.admin_get_kpis() to authenticated;
grant execute on function public.am_i_admin() to authenticated;
