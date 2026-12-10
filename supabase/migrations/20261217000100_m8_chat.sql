-- =============================================================================
-- Meilenstein 8: Chat und Push
--
-- Grundsätze
-- - Schreiben nur über Funktionen (Regeln für Anfragen, Blockieren, Limits,
--   Medien); lesen per RLS nur als Mitglied.
-- - Einzelchat nur zwischen Freunden oder nach angenommener Nachrichtenanfrage.
-- - Kinderprofile haben keinen Chat (Mitglied ist immer ein Hauptprofil).
-- - Der Geschenkgruppen-Chat folgt den Mitgliedern der Gruppe; der Beschenkte
--   kann kein Gruppenmitglied sein und sieht den Chat daher nie.
-- - Push läuft über eine Warteschlange (push_outbox), die eine Edge Function
--   an FCM ausliefert. Stummgeschaltete Chats und Blockierte bekommen nichts.
-- =============================================================================

insert into public.app_settings (key, value) values
  ('messages_per_minute', '30'::jsonb),
  ('chat_requests_per_day', '20'::jsonb),
  ('chat_request_messages', '3'::jsonb),
  ('chat_group_max_members', '50'::jsonb),
  ('chat_delete_window_minutes', '60'::jsonb),
  ('chat_image_max_bytes', '20971520'::jsonb),
  ('chat_video_max_bytes', '104857600'::jsonb),
  ('chat_video_max_seconds', '120'::jsonb),
  ('push_max_attempts', '5'::jsonb)
on conflict (key) do update set value = excluded.value;

-- ---------------------------------------------------------------------------
-- Schema
-- ---------------------------------------------------------------------------
alter table public.conversations
  -- Einzelchat: genau ein Chat je Paar (kleinere|größere Profil-ID)
  add column direct_key   text unique,
  -- Nachrichtenanfrage: wer angefragt hat; null = angenommen bzw. kein Einzelchat
  add column requested_by uuid references public.profiles (id) on delete cascade,
  add column last_message_at timestamptz;

alter table public.messages
  add column media_path        text,
  add column media_width       integer check (media_width between 1 and 20000),
  add column media_height      integer check (media_height between 1 and 20000),
  add column media_duration_ms integer check (media_duration_ms between 0 and 600000),
  -- vom Gerät vergeben: doppeltes Senden (Netz weg) legt keine zweite Nachricht an
  add column client_id         uuid,
  add constraint messages_client_unique unique (sender_profile_id, client_id);

-- Nur noch über send_message; media_url war ein Platzhalter aus M1
alter table public.messages drop column media_url;

create table public.message_reactions (
  message_id uuid not null references public.messages (id) on delete cascade,
  profile_id uuid not null references public.profiles (id) on delete cascade,
  emoji      text not null check (emoji in ('❤️', '😂', '😮', '😢', '👍', '🎁')),
  created_at timestamptz not null default now(),
  primary key (message_id, profile_id)
);
create trigger message_reactions_main before insert on public.message_reactions
  for each row execute function app.require_main_profile('profile_id');

-- Geräte für Push (je Konto, ein Token gehört genau einem Konto)
create table public.push_tokens (
  token        text primary key check (char_length(token) between 20 and 4096),
  account_id   uuid not null references public.accounts (id) on delete cascade,
  platform     text not null check (platform in ('android', 'ios', 'web')),
  created_at   timestamptz not null default now(),
  last_seen_at timestamptz not null default now()
);
create index push_tokens_account_idx on public.push_tokens (account_id);

-- Warteschlange für Push; ausgeliefert von der Edge Function push-dispatch
create table public.push_outbox (
  id          uuid primary key default gen_random_uuid(),
  account_id  uuid not null references public.accounts (id) on delete cascade,
  kind        text not null,
  data        jsonb not null default '{}'::jsonb,
  -- gleiche Nachricht nicht doppelt (z. B. Hinweis + Chat)
  dedupe_key  text unique,
  created_at  timestamptz not null default now(),
  locked_until timestamptz,
  attempts    integer not null default 0,
  sent_at     timestamptz,
  error       text
);
create index push_outbox_pending_idx on public.push_outbox (created_at) where sent_at is null;

alter table public.message_reactions enable row level security;
alter table public.push_tokens enable row level security;
alter table public.push_outbox enable row level security;

create policy "reactions in my conversations" on public.message_reactions
  for select to authenticated using (exists (
    select 1 from public.messages m where m.id = message_id and app.is_conversation_member(m.conversation_id)));
create policy "own push tokens" on public.push_tokens
  for select to authenticated using (account_id = auth.uid());
-- push_outbox: keine Policies, nur Backend

-- Schreiben nur noch über Funktionen
drop policy if exists "send message" on public.messages;
drop policy if exists "delete own message" on public.messages;
drop policy if exists "update own membership" on public.conversation_members;
drop policy if exists "leave conversation" on public.conversation_members;
revoke insert, update, delete on public.messages, public.conversation_members, public.conversations
  from authenticated, anon;
revoke insert, update, delete on public.message_reactions, public.push_tokens from authenticated, anon;
revoke all on public.push_outbox from authenticated, anon;

-- Realtime: neue Nachrichten, Reaktionen und Lesestand live (RLS gilt)
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    alter publication supabase_realtime
      add table public.messages, public.message_reactions, public.conversation_members;
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Medien: privater Bucket, Ordner = Chat
-- ---------------------------------------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('chat-media', 'chat-media', false, 104857600,
        array['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/gif',
              'video/mp4', 'video/quicktime'])
on conflict (id) do nothing;

create policy "chat media read" on storage.objects
  for select to authenticated
  using (bucket_id = 'chat-media'
         and app.is_conversation_member(app.try_uuid((storage.foldername(name))[1])));
create policy "chat media upload" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'chat-media'
              and app.is_conversation_member(app.try_uuid((storage.foldername(name))[1])));

-- Tipp-Anzeige: privater Broadcast-Kanal "chat:<id>" nur für Mitglieder
create policy "chat typing read" on realtime.messages
  for select to authenticated
  using (realtime.topic() like 'chat:%'
         and app.is_conversation_member(app.try_uuid(substr(realtime.topic(), 6))));
create policy "chat typing send" on realtime.messages
  for insert to authenticated
  with check (extension = 'broadcast'
              and realtime.topic() like 'chat:%'
              and app.is_conversation_member(app.try_uuid(substr(realtime.topic(), 6))));

-- ---------------------------------------------------------------------------
-- Hilfsfunktionen
-- ---------------------------------------------------------------------------
create or replace function app.direct_key(p_a uuid, p_b uuid)
returns text
language sql
immutable
set search_path = ''
as $$
  select least(p_a, p_b)::text || '|' || greatest(p_a, p_b)::text;
$$;

-- Mitgliedschaft prüfen und liefern; sonst dieselbe Antwort wie "gibt es nicht"
create or replace function app.require_conversation(p_conversation_id uuid)
returns public.conversations
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v public.conversations;
begin
  select * into v from public.conversations where id = p_conversation_id;
  if v.id is null or not app.is_conversation_member(v.id) then
    raise exception 'conversation not found' using errcode = 'WL404';
  end if;
  return v;
end;
$$;

-- Der andere im Einzelchat
create or replace function app.direct_partner(p_conversation_id uuid, p_me uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select cm.profile_id from public.conversation_members cm
  where cm.conversation_id = p_conversation_id and cm.profile_id <> p_me
  limit 1;
$$;

-- Push für ein Konto einreihen (nie an Kinder: Konto des Profils)
create or replace function app.queue_push(p_profile_id uuid, p_kind text, p_data jsonb, p_dedupe text default null)
returns void
language sql
volatile
security definer
set search_path = ''
as $$
  insert into public.push_outbox (account_id, kind, data, dedupe_key)
  select p.account_id, p_kind, p_data, p_dedupe
  from public.profiles p
  where p.id = p_profile_id and p.type = 'main'
    and exists (select 1 from public.push_tokens t where t.account_id = p.account_id)
  on conflict (dedupe_key) do nothing;
$$;

-- Vorschautext einer Nachricht (für Liste und Push)
create or replace function app.message_preview(p_message public.messages)
returns text
language sql
stable
set search_path = ''
as $$
  select case
    when p_message.deleted_at is not null then null
    when p_message.type = 'text' then left(p_message.body, 140)
    else coalesce(left(p_message.body, 140), '')
  end;
$$;

-- ---------------------------------------------------------------------------
-- Geschenkgruppen-Chat folgt der Gruppe
-- ---------------------------------------------------------------------------
create or replace function app.sync_gift_group_chat()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_conversation uuid;
begin
  if tg_table_name = 'gift_groups' then
    insert into public.conversations (type, gift_group_id, created_by)
    values ('gift_group', new.id, new.created_by)
    on conflict (gift_group_id) do nothing;
    return null;
  end if;

  -- group_members
  if tg_op in ('DELETE', 'UPDATE') and old.profile_id is not null then
    delete from public.conversation_members cm
    using public.conversations c
    where c.gift_group_id = old.group_id and cm.conversation_id = c.id and cm.profile_id = old.profile_id
      and (tg_op = 'DELETE' or new.profile_id is distinct from old.profile_id);
  end if;
  if tg_op in ('INSERT', 'UPDATE') and new.profile_id is not null then
    select id into v_conversation from public.conversations where gift_group_id = new.group_id;
    if v_conversation is null then
      insert into public.conversations (type, gift_group_id)
      values ('gift_group', new.group_id)
      on conflict (gift_group_id) do nothing
      returning id into v_conversation;
      if v_conversation is null then
        select id into v_conversation from public.conversations where gift_group_id = new.group_id;
      end if;
    end if;
    insert into public.conversation_members (conversation_id, profile_id)
    values (v_conversation, new.profile_id)
    on conflict do nothing;
  end if;
  return null;
end;
$$;

create trigger gift_groups_chat after insert on public.gift_groups
  for each row execute function app.sync_gift_group_chat();
create trigger group_members_chat after insert or update of profile_id or delete on public.group_members
  for each row execute function app.sync_gift_group_chat();

-- Bestehende Gruppen nachziehen
insert into public.conversations (type, gift_group_id, created_by)
select 'gift_group', g.id, g.created_by from public.gift_groups g
on conflict (gift_group_id) do nothing;
insert into public.conversation_members (conversation_id, profile_id)
select c.id, gm.profile_id
from public.group_members gm
join public.conversations c on c.gift_group_id = gm.group_id
where gm.profile_id is not null
on conflict do nothing;

-- ---------------------------------------------------------------------------
-- Push bei neuer Nachricht und bei Hinweisen
-- ---------------------------------------------------------------------------
create or replace function app.push_for_message()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_conv   public.conversations;
  v_sender public.profiles;
  v_title  text;
begin
  select * into v_conv from public.conversations where id = new.conversation_id;
  select * into v_sender from public.profiles where id = new.sender_profile_id;
  update public.conversations set last_message_at = new.created_at where id = new.conversation_id;

  v_title := case v_conv.type
    when 'direct' then v_sender.name
    when 'gift_group' then (select coalesce(g.title, pr.title)
                            from public.gift_groups g left join public.products pr on pr.id = g.product_id
                            where g.id = v_conv.gift_group_id)
    else v_conv.title end;

  perform app.queue_push(
    cm.profile_id,
    case when v_conv.requested_by is not null then 'chat_request' else 'chat_message' end,
    jsonb_build_object(
      'conversation_id', new.conversation_id,
      'conversation_type', v_conv.type,
      'title', v_title,
      'sender', v_sender.name,
      'message_type', new.type,
      'preview', app.message_preview(new)),
    'msg:' || new.id || ':' || cm.profile_id)
  from public.conversation_members cm
  where cm.conversation_id = new.conversation_id
    and cm.profile_id <> new.sender_profile_id
    and (cm.muted_until is null or cm.muted_until < now())
    and not app.is_blocked_between(cm.profile_id, new.sender_profile_id);
  return null;
end;
$$;
create trigger messages_push after insert on public.messages
  for each row execute function app.push_for_message();

create or replace function app.push_for_notification()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform app.queue_push(new.profile_id, new.kind,
    new.data || jsonb_build_object('group_id', new.group_id, 'notification_id', new.id),
    'note:' || new.id);
  return null;
end;
$$;
create trigger notifications_push after insert on public.notifications
  for each row execute function app.push_for_notification();

-- ---------------------------------------------------------------------------
-- Chats anlegen
-- ---------------------------------------------------------------------------

-- Einzelchat öffnen. Freunde: sofort. Sonst Nachrichtenanfrage, wenn ich das
-- Profil sehen darf. Kinder, ich selbst und Blockierte: nein.
create or replace function public.start_direct_chat(p_profile_id uuid)
returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me     uuid := app.my_main_profile_id();
  v_other  public.profiles;
  v_key    text;
  v_id     uuid;
  v_friend boolean;
begin
  if v_me is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  select * into v_other from public.profiles where id = p_profile_id;
  if v_other.id is null or v_other.type <> 'main' or v_other.id = v_me
     or not app.can_view_profile(v_other.id) or app.is_blocked_between(v_me, v_other.id) then
    raise exception 'profile not found' using errcode = 'WL404';
  end if;
  v_key := app.direct_key(v_me, v_other.id);
  v_friend := app.are_friends(v_me, v_other.id);

  select id into v_id from public.conversations where direct_key = v_key;
  if v_id is not null then
    -- Wer den Chat verlassen hatte, ist wieder dabei
    insert into public.conversation_members (conversation_id, profile_id)
    values (v_id, v_me) on conflict do nothing;
    if v_friend then
      update public.conversations set requested_by = null where id = v_id and requested_by is not null;
    end if;
    return v_id;
  end if;

  if not v_friend and (
       select count(*) from public.conversations c
       where c.requested_by = v_me and c.created_at > now() - interval '1 day')
     >= app.setting_int('chat_requests_per_day', 20) then
    raise exception 'too many requests' using errcode = 'WL429';
  end if;

  insert into public.conversations (type, direct_key, requested_by, created_by)
  values ('direct', v_key, case when v_friend then null else v_me end, v_me)
  returning id into v_id;
  insert into public.conversation_members (conversation_id, profile_id)
  values (v_id, v_me), (v_id, v_other.id);
  return v_id;
end;
$$;

-- Gruppenchat mit Freunden
create or replace function public.create_group_chat(p_title text, p_profile_ids uuid[])
returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me  uuid := app.my_main_profile_id();
  v_id  uuid;
  v_ids uuid[];
begin
  if v_me is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if p_title is null or char_length(btrim(p_title)) not between 1 and 80 then
    raise exception 'invalid title' using errcode = '22023', hint = 'title';
  end if;
  select coalesce(array_agg(distinct x), '{}') into v_ids
  from unnest(coalesce(p_profile_ids, '{}')) x
  where x <> v_me and app.are_friends(v_me, x) and not app.is_blocked_between(v_me, x);
  if cardinality(v_ids) < 1 then
    raise exception 'no members' using errcode = '22023', hint = 'members';
  end if;
  if cardinality(v_ids) + 1 > app.setting_int('chat_group_max_members', 50) then
    raise exception 'too many members' using errcode = '22023', hint = 'members';
  end if;
  insert into public.conversations (type, title, created_by)
  values ('group', btrim(p_title), v_me)
  returning id into v_id;
  insert into public.conversation_members (conversation_id, profile_id)
  select v_id, x from unnest(v_ids || v_me) x;
  return v_id;
end;
$$;

-- Freunde in einen Gruppenchat holen (jedes Mitglied)
create or replace function public.add_chat_members(p_conversation_id uuid, p_profile_ids uuid[])
returns integer
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me   uuid := app.my_main_profile_id();
  v_conv public.conversations := app.require_conversation(p_conversation_id);
  v_n    integer;
begin
  if v_conv.type <> 'group' then
    raise exception 'not a group chat' using errcode = '22023', hint = 'type';
  end if;
  if (select count(*) from public.conversation_members where conversation_id = v_conv.id)
     + coalesce(cardinality(p_profile_ids), 0) > app.setting_int('chat_group_max_members', 50) then
    raise exception 'too many members' using errcode = '22023', hint = 'members';
  end if;
  insert into public.conversation_members (conversation_id, profile_id)
  select distinct v_conv.id, x from unnest(coalesce(p_profile_ids, '{}')) x
  where x <> v_me and app.are_friends(v_me, x) and not app.is_blocked_between(v_me, x)
  on conflict do nothing;
  get diagnostics v_n = row_count;
  return v_n;
end;
$$;

create or replace function public.rename_group_chat(p_conversation_id uuid, p_title text)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_conv public.conversations := app.require_conversation(p_conversation_id);
begin
  if v_conv.type <> 'group' then
    raise exception 'not a group chat' using errcode = '22023', hint = 'type';
  end if;
  if p_title is null or char_length(btrim(p_title)) not between 1 and 80 then
    raise exception 'invalid title' using errcode = '22023', hint = 'title';
  end if;
  update public.conversations set title = btrim(p_title) where id = v_conv.id;
end;
$$;

-- Verlassen: Gruppenchat; Einzelchat wird nur für mich ausgeblendet.
-- Den Geschenkgruppen-Chat verlässt man mit der Gruppe.
create or replace function public.leave_conversation(p_conversation_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me   uuid := app.my_main_profile_id();
  v_conv public.conversations := app.require_conversation(p_conversation_id);
begin
  if v_conv.type = 'gift_group' then
    raise exception 'leave the gift group instead' using errcode = '22023', hint = 'gift_group';
  end if;
  delete from public.conversation_members where conversation_id = v_conv.id and profile_id = v_me;
  if not exists (select 1 from public.conversation_members where conversation_id = v_conv.id) then
    delete from public.conversations where id = v_conv.id;
  end if;
end;
$$;

-- Anfrage annehmen oder ablehnen (nur der Angefragte). Ablehnen löscht den Chat.
create or replace function public.respond_chat_request(p_conversation_id uuid, p_accept boolean)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me   uuid := app.my_main_profile_id();
  v_conv public.conversations := app.require_conversation(p_conversation_id);
begin
  if v_conv.requested_by is null or v_conv.requested_by = v_me then
    raise exception 'no request' using errcode = 'WL409', hint = 'request';
  end if;
  if p_accept then
    update public.conversations set requested_by = null where id = v_conv.id;
  else
    delete from public.conversations where id = v_conv.id;
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Nachrichten
-- ---------------------------------------------------------------------------
create or replace function app.message_json(p_message public.messages, p_me uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'id', p_message.id,
    'conversation_id', p_message.conversation_id,
    'client_id', p_message.client_id,
    'type', p_message.type,
    'body', case when p_message.deleted_at is null then p_message.body end,
    'media_path', case when p_message.deleted_at is null then p_message.media_path end,
    'media_width', p_message.media_width,
    'media_height', p_message.media_height,
    'media_duration_ms', p_message.media_duration_ms,
    'created_at', p_message.created_at,
    'deleted', p_message.deleted_at is not null,
    'is_mine', p_message.sender_profile_id = p_me,
    'sender', (select jsonb_build_object('id', p.id, 'name', p.name, 'avatar_url', p.avatar_url,
                                         'avatar_preset', p.avatar_preset)
               from public.profiles p where p.id = p_message.sender_profile_id),
    'shared_video', case when p_message.deleted_at is null and p_message.shared_video_id is not null then (
      select jsonb_build_object('id', v.id, 'playback_id', v.playback_id, 'thumbnail_url', v.thumbnail_url,
                                'caption', v.caption, 'duration_ms', v.duration_ms,
                                'available', v.status = 'live' and app.can_view_video(v.id),
                                'product_id', v.product_id, 'product_title', pr.title)
      from public.videos v left join public.products pr on pr.id = v.product_id
      where v.id = p_message.shared_video_id) end,
    'shared_product', case when p_message.deleted_at is null and p_message.shared_product_id is not null then (
      select jsonb_build_object('id', pr.id, 'title', pr.title, 'brand', pr.brand, 'image_url', pr.image_url,
                                'price_from_cents', bp.total_cents, 'currency', coalesce(bp.currency, 'EUR'))
      from public.products pr
      left join public.product_best_prices bp on bp.product_id = pr.id and bp.country = 'DE'
      where pr.id = p_message.shared_product_id) end,
    'reactions', (
      select coalesce(jsonb_agg(jsonb_build_object('emoji', r.emoji, 'count', r.n, 'mine', r.mine)
                                order by r.n desc, r.emoji), '[]'::jsonb)
      from (select mr.emoji, count(*) as n, bool_or(mr.profile_id = p_me) as mine
            from public.message_reactions mr
            where mr.message_id = p_message.id
              and not app.is_blocked_between(p_me, mr.profile_id)
            group by mr.emoji) r)
  );
$$;

create or replace function public.send_message(
  p_conversation_id   uuid,
  p_type              public.message_type default 'text',
  p_body              text default null,
  p_media_path        text default null,
  p_media_width       integer default null,
  p_media_height      integer default null,
  p_media_duration_ms integer default null,
  p_shared_video_id   uuid default null,
  p_shared_product_id uuid default null,
  p_client_id         uuid default null
)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me      uuid := app.my_main_profile_id();
  v_conv    public.conversations := app.require_conversation(p_conversation_id);
  v_partner uuid;
  v_body    text := nullif(btrim(p_body), '');
  v_size    bigint;
  v_mime    text;
  v_msg     public.messages;
begin
  -- doppelt gesendet (Netz weg): die erste Nachricht zurückgeben
  if p_client_id is not null then
    select * into v_msg from public.messages where sender_profile_id = v_me and client_id = p_client_id;
    if v_msg.id is not null then
      return app.message_json(v_msg, v_me);
    end if;
  end if;

  if v_conv.type = 'direct' then
    v_partner := case when split_part(v_conv.direct_key, '|', 1) = v_me::text
                      then split_part(v_conv.direct_key, '|', 2)
                      else split_part(v_conv.direct_key, '|', 1) end::uuid;
    if app.is_blocked_between(v_me, v_partner) then
      raise exception 'cannot message' using errcode = 'WL409', hint = 'blocked';
    end if;
    -- Hatte der andere den Chat ausgeblendet, taucht er bei ihm wieder auf
    insert into public.conversation_members (conversation_id, profile_id)
    values (v_conv.id, v_partner) on conflict do nothing;
    if v_conv.requested_by is not null then
      if v_conv.requested_by = v_me then
        if (select count(*) from public.messages where conversation_id = v_conv.id and sender_profile_id = v_me)
           >= app.setting_int('chat_request_messages', 3) then
          raise exception 'request pending' using errcode = 'WL409', hint = 'request';
        end if;
      else
        -- Antworten heißt annehmen
        update public.conversations set requested_by = null where id = v_conv.id;
      end if;
    end if;
  end if;

  if (select count(*) from public.messages
      where sender_profile_id = v_me and created_at > now() - interval '1 minute')
     >= app.setting_int('messages_per_minute', 30) then
    raise exception 'too many messages' using errcode = 'WL429';
  end if;

  if p_type = 'poll' then
    raise exception 'polls come later' using errcode = '22023', hint = 'type';
  elsif p_type = 'text' then
    if v_body is null then
      raise exception 'empty message' using errcode = '22023', hint = 'body';
    end if;
  elsif p_type in ('image', 'video') then
    if p_media_path is null or (storage.foldername(p_media_path))[1] <> v_conv.id::text then
      raise exception 'invalid media' using errcode = '22023', hint = 'media';
    end if;
    select (o.metadata ->> 'size')::bigint, o.metadata ->> 'mimetype' into v_size, v_mime
    from storage.objects o
    where o.bucket_id = 'chat-media' and o.name = p_media_path and o.owner_id = auth.uid()::text;
    if v_size is null
       or (p_type = 'image' and (v_mime not like 'image/%' or v_size > app.setting_int('chat_image_max_bytes', 20971520)))
       or (p_type = 'video' and (v_mime not like 'video/%' or v_size > app.setting_int('chat_video_max_bytes', 104857600)))
       or (p_type = 'video' and coalesce(p_media_duration_ms, 0) > app.setting_int('chat_video_max_seconds', 120) * 1000) then
      raise exception 'invalid media' using errcode = '22023', hint = 'media';
    end if;
  elsif p_type = 'shared_video' then
    if p_shared_video_id is null or not exists (
         select 1 from public.videos v where v.id = p_shared_video_id and v.status = 'live')
       or not app.can_view_video(p_shared_video_id) then
      raise exception 'video not found' using errcode = 'WL404';
    end if;
  elsif p_type = 'shared_product' then
    if p_shared_product_id is null
       or not exists (select 1 from public.products where id = p_shared_product_id) then
      raise exception 'product not found' using errcode = 'WL404';
    end if;
  end if;
  if v_body is not null and char_length(v_body) > 4000 then
    raise exception 'message too long' using errcode = '22023', hint = 'body';
  end if;

  insert into public.messages (conversation_id, sender_profile_id, type, body, media_path, media_width,
                               media_height, media_duration_ms, shared_video_id, shared_product_id, client_id)
  values (v_conv.id, v_me, p_type, v_body,
          case when p_type in ('image', 'video') then p_media_path end,
          case when p_type in ('image', 'video') then p_media_width end,
          case when p_type in ('image', 'video') then p_media_height end,
          case when p_type = 'video' then p_media_duration_ms end,
          case when p_type = 'shared_video' then p_shared_video_id end,
          case when p_type = 'shared_product' then p_shared_product_id end,
          p_client_id)
  returning * into v_msg;

  -- Eigene Nachricht gilt als gelesen
  update public.conversation_members set last_read_at = v_msg.created_at
  where conversation_id = v_conv.id and profile_id = v_me;
  return app.message_json(v_msg, v_me);
end;
$$;

-- Nachrichten seitenweise (neueste zuerst). Nachrichten von Profilen, die ich
-- blockiert habe, fallen weg.
create or replace function public.get_messages(
  p_conversation_id uuid,
  p_before          timestamptz default null,
  p_limit           integer default 50
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_me   uuid := app.my_main_profile_id();
  v_conv public.conversations := app.require_conversation(p_conversation_id);
begin
  return coalesce((
    select jsonb_agg(app.message_json(m, v_me) order by m.created_at desc, m.id desc)
    from (
      select * from public.messages m
      where m.conversation_id = v_conv.id
        and (p_before is null or m.created_at < p_before)
        and not exists (select 1 from public.blocks b
                        where b.blocker_id = v_me and b.blocked_id = m.sender_profile_id)
      order by m.created_at desc, m.id desc
      limit least(greatest(coalesce(p_limit, 50), 1), 100)
    ) m
  ), '[]'::jsonb);
end;
$$;

create or replace function public.get_message(p_message_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_me  uuid := app.my_main_profile_id();
  v_msg public.messages;
begin
  select * into v_msg from public.messages where id = p_message_id;
  if v_msg.id is null or not app.is_conversation_member(v_msg.conversation_id)
     or exists (select 1 from public.blocks b where b.blocker_id = v_me and b.blocked_id = v_msg.sender_profile_id) then
    return null;
  end if;
  return app.message_json(v_msg, v_me);
end;
$$;

-- Für alle löschen, nur eigene und nur im Zeitfenster
create or replace function public.delete_message(p_message_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me  uuid := app.my_main_profile_id();
  v_msg public.messages;
begin
  select * into v_msg from public.messages where id = p_message_id;
  if v_msg.id is null or v_msg.sender_profile_id is distinct from v_me
     or not app.is_conversation_member(v_msg.conversation_id) then
    raise exception 'message not found' using errcode = 'WL404';
  end if;
  if v_msg.deleted_at is not null then
    return;
  end if;
  if v_msg.created_at < now() - make_interval(mins => app.setting_int('chat_delete_window_minutes', 60)) then
    raise exception 'too late' using errcode = 'WL409', hint = 'too_late';
  end if;
  update public.messages
  set deleted_at = now(), body = null, media_path = null, shared_video_id = null, shared_product_id = null
  where id = v_msg.id;
  delete from public.message_reactions where message_id = v_msg.id;
end;
$$;

-- Reaktion setzen, ändern oder (null) entfernen
create or replace function public.react_to_message(p_message_id uuid, p_emoji text)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me  uuid := app.my_main_profile_id();
  v_msg public.messages;
begin
  select * into v_msg from public.messages where id = p_message_id;
  if v_msg.id is null or v_msg.deleted_at is not null or not app.is_conversation_member(v_msg.conversation_id) then
    raise exception 'message not found' using errcode = 'WL404';
  end if;
  if p_emoji is null then
    delete from public.message_reactions where message_id = v_msg.id and profile_id = v_me;
  else
    insert into public.message_reactions (message_id, profile_id, emoji)
    values (v_msg.id, v_me, p_emoji)
    on conflict (message_id, profile_id) do update set emoji = excluded.emoji, created_at = now();
  end if;
exception when check_violation then
  raise exception 'invalid emoji' using errcode = '22023', hint = 'emoji';
end;
$$;

create or replace function public.mark_conversation_read(p_conversation_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me   uuid := app.my_main_profile_id();
  v_conv public.conversations := app.require_conversation(p_conversation_id);
begin
  update public.conversation_members set last_read_at = now()
  where conversation_id = v_conv.id and profile_id = v_me
    and (last_read_at is null or last_read_at < now());
end;
$$;

-- Stummschalten bis Zeitpunkt; null = wieder an
create or replace function public.set_conversation_muted(p_conversation_id uuid, p_until timestamptz)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me   uuid := app.my_main_profile_id();
  v_conv public.conversations := app.require_conversation(p_conversation_id);
begin
  update public.conversation_members set muted_until = p_until
  where conversation_id = v_conv.id and profile_id = v_me;
end;
$$;

-- ---------------------------------------------------------------------------
-- Übersicht
-- ---------------------------------------------------------------------------
create or replace function app.conversation_json(p_conv public.conversations, p_me uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with me as (
    select * from public.conversation_members
    where conversation_id = p_conv.id and profile_id = p_me
  ), partner as (
    select p.* from public.conversation_members cm join public.profiles p on p.id = cm.profile_id
    where p_conv.type = 'direct' and cm.conversation_id = p_conv.id and cm.profile_id <> p_me
    limit 1
  ), last_msg as (
    select m.* from public.messages m
    where m.conversation_id = p_conv.id
      and not exists (select 1 from public.blocks b where b.blocker_id = p_me and b.blocked_id = m.sender_profile_id)
    order by m.created_at desc, m.id desc limit 1
  )
  select jsonb_build_object(
    'id', p_conv.id,
    'type', p_conv.type,
    'title', p_conv.title,
    'created_at', p_conv.created_at,
    'request', case when p_conv.requested_by is null then null
                    when p_conv.requested_by = p_me then 'outgoing' else 'incoming' end,
    'muted', exists (select 1 from me where muted_until > now()),
    'last_read_at', (select last_read_at from me),
    'members_count', (select count(*) from public.conversation_members where conversation_id = p_conv.id),
    'partner', (select jsonb_build_object('id', id, 'name', name, 'handle', handle, 'avatar_url', avatar_url,
                                          'avatar_preset', avatar_preset,
                                          'blocked', app.is_blocked_between(p_me, id),
                                          'blocked_by_me', exists (select 1 from public.blocks b
                                                                   where b.blocker_id = p_me and b.blocked_id = partner.id),
                                          'is_friend', app.are_friends(p_me, id),
                                          -- Lesestand erst nach angenommener Anfrage
                                          'last_read_at', case when p_conv.requested_by is null then
                                                            (select last_read_at from public.conversation_members
                                                             where conversation_id = p_conv.id and profile_id = partner.id) end)
                from partner),
    'gift_group', case when p_conv.gift_group_id is null then null else (
      select jsonb_build_object('id', g.id, 'title', coalesce(g.title, pr.title), 'status', g.status,
                                'recipient_name', rp.name, 'collected_cents', g.collected_cents,
                                'target_cents', g.target_cents, 'currency', g.currency,
                                'image_url', pr.image_url)
      from public.gift_groups g
      join public.profiles rp on rp.id = g.recipient_profile_id
      left join public.products pr on pr.id = g.product_id
      where g.id = p_conv.gift_group_id) end,
    'last_message', (select jsonb_build_object(
                        'id', l.id, 'type', l.type, 'preview', app.message_preview(l),
                        'deleted', l.deleted_at is not null, 'is_mine', l.sender_profile_id = p_me,
                        'sender_name', (select name from public.profiles where id = l.sender_profile_id),
                        'created_at', l.created_at)
                     from last_msg l),
    'unread', (select count(*) from public.messages m
               where m.conversation_id = p_conv.id
                 and m.sender_profile_id is distinct from p_me
                 and m.deleted_at is null
                 and m.created_at > coalesce((select last_read_at from me), '-infinity'::timestamptz)
                 and not exists (select 1 from public.blocks b where b.blocker_id = p_me and b.blocked_id = m.sender_profile_id))
  );
$$;

create or replace function public.get_conversations()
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
    select jsonb_agg(app.conversation_json(c, v_me)
                     order by coalesce(c.last_message_at, c.created_at) desc)
    from public.conversations c
    where app.is_conversation_member(c.id)
  ), '[]'::jsonb);
end;
$$;

-- Ein Chat mit allen Mitgliedern (für Kopf, Lesebestätigung, Mitgliederliste)
create or replace function public.get_conversation(p_conversation_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_me   uuid := app.my_main_profile_id();
  v_conv public.conversations := app.require_conversation(p_conversation_id);
begin
  return app.conversation_json(v_conv, v_me) || jsonb_build_object(
    'members', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', p.id, 'name', p.name, 'avatar_url', p.avatar_url, 'avatar_preset', p.avatar_preset,
               'is_me', p.id = v_me,
               'last_read_at', case when p.id = v_me or v_conv.requested_by is null then cm.last_read_at end,
               'blocked_by_me', exists (select 1 from public.blocks b where b.blocker_id = v_me and b.blocked_id = p.id))
             order by p.id = v_me desc, p.name), '[]'::jsonb)
      from public.conversation_members cm join public.profiles p on p.id = cm.profile_id
      where cm.conversation_id = v_conv.id)
  );
end;
$$;

-- Für das Badge am Tab
create or replace function public.get_unread_chats()
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select count(*)::integer
  from public.conversation_members cm
  join public.conversations c on c.id = cm.conversation_id
  where cm.profile_id = app.my_main_profile_id()
    and app.is_conversation_member(c.id)
    and exists (
      select 1 from public.messages m
      where m.conversation_id = c.id
        and m.sender_profile_id is distinct from cm.profile_id
        and m.deleted_at is null
        and m.created_at > coalesce(cm.last_read_at, '-infinity'::timestamptz)
        and not exists (select 1 from public.blocks b where b.blocker_id = cm.profile_id and b.blocked_id = m.sender_profile_id));
$$;

-- ---------------------------------------------------------------------------
-- Blockieren und Melden
-- ---------------------------------------------------------------------------
-- Blockieren beendet Freundschaft und offene Anfragen; Einzelchat bleibt
-- lesbar, aber niemand kann mehr schreiben.
create or replace function public.block_profile(p_profile_id uuid)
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
  if p_profile_id is null or p_profile_id = v_me
     or not exists (select 1 from public.profiles where id = p_profile_id and type = 'main') then
    raise exception 'profile not found' using errcode = 'WL404';
  end if;
  insert into public.blocks (blocker_id, blocked_id) values (v_me, p_profile_id) on conflict do nothing;
  delete from public.friendships
  where least(profile_a, profile_b) = least(v_me, p_profile_id)
    and greatest(profile_a, profile_b) = greatest(v_me, p_profile_id)
    and status in ('pending', 'accepted');
end;
$$;

create or replace function public.unblock_profile(p_profile_id uuid)
returns void
language sql
volatile
security definer
set search_path = ''
as $$
  delete from public.blocks where blocker_id = app.my_main_profile_id() and blocked_id = p_profile_id;
$$;

create or replace function public.get_blocked_profiles()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', p.id, 'name', p.name, 'handle', p.handle,
                                               'avatar_url', p.avatar_url, 'avatar_preset', p.avatar_preset)
                            order by b.created_at desc), '[]'::jsonb)
  from public.blocks b join public.profiles p on p.id = b.blocked_id
  where b.blocker_id = app.my_main_profile_id();
$$;

-- Nachricht oder Profil melden; nur was ich sehen darf. Doppelt = still ok.
create or replace function public.report_chat(p_target_type public.report_target, p_target_id uuid, p_reason text)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me     uuid := app.my_main_profile_id();
  v_reason text := btrim(coalesce(p_reason, ''));
begin
  if v_me is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if p_target_type = 'message' then
    if not exists (select 1 from public.messages m
                   where m.id = p_target_id and m.sender_profile_id <> v_me
                     and app.is_conversation_member(m.conversation_id)) then
      raise exception 'message not found' using errcode = 'WL404';
    end if;
  elsif p_target_type = 'profile' then
    if p_target_id = v_me or not exists (select 1 from public.profiles where id = p_target_id and type = 'main') then
      raise exception 'profile not found' using errcode = 'WL404';
    end if;
  else
    raise exception 'unsupported target' using errcode = '22023', hint = 'target';
  end if;
  if char_length(v_reason) not between 1 and 1000 then
    raise exception 'invalid reason' using errcode = '22023', hint = 'reason';
  end if;
  if (select count(*) from public.reports r
      where r.reporter_profile_id = v_me and r.created_at > now() - interval '1 day')
     >= app.setting_int('reports_per_day', 20) then
    raise exception 'too many reports' using errcode = 'WL429';
  end if;
  insert into public.reports (reporter_profile_id, target_type, target_id, reason)
  values (v_me, p_target_type, p_target_id, v_reason)
  on conflict do nothing;
end;
$$;

-- ---------------------------------------------------------------------------
-- Push-Geräte und Auslieferung
-- ---------------------------------------------------------------------------
create or replace function public.register_push_token(p_token text, p_platform text)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if p_token is null or char_length(p_token) not between 20 and 4096 then
    raise exception 'invalid token' using errcode = '22023', hint = 'token';
  end if;
  if p_platform not in ('android', 'ios', 'web') then
    raise exception 'invalid platform' using errcode = '22023', hint = 'platform';
  end if;
  -- Gerät wechselt das Konto: gehört danach dem neuen
  insert into public.push_tokens (token, account_id, platform)
  values (p_token, auth.uid(), p_platform)
  on conflict (token) do update
    set account_id = excluded.account_id, platform = excluded.platform, last_seen_at = now();
end;
$$;

create or replace function public.unregister_push_token(p_token text)
returns void
language sql
volatile
security definer
set search_path = ''
as $$
  delete from public.push_tokens where token = p_token and account_id = auth.uid();
$$;

-- Backend: bis zu p_limit Pushes holen und 2 Minuten sperren
create or replace function public.claim_push_jobs(p_limit integer default 100)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_out jsonb;
begin
  with picked as (
    select o.id from public.push_outbox o
    where o.sent_at is null
      and (o.locked_until is null or o.locked_until < now())
      and o.attempts < app.setting_int('push_max_attempts', 5)
      and o.created_at > now() - interval '1 day'
    order by o.created_at
    limit least(greatest(coalesce(p_limit, 100), 1), 500)
    for update skip locked
  ), locked as (
    update public.push_outbox o
    set locked_until = now() + interval '2 minutes', attempts = o.attempts + 1
    from picked where o.id = picked.id
    returning o.*
  )
  select coalesce(jsonb_agg(jsonb_build_object(
           'id', l.id, 'kind', l.kind, 'data', l.data,
           'locale', coalesce(a.locale, 'de'),
           'tokens', (select coalesce(jsonb_agg(t.token), '[]'::jsonb)
                      from public.push_tokens t where t.account_id = l.account_id))
         order by l.created_at), '[]'::jsonb)
  into v_out
  from locked l join public.accounts a on a.id = l.account_id;
  return v_out;
end;
$$;

-- Backend: Ergebnis melden; ungültige Tokens werden entfernt
create or replace function public.complete_push_job(p_id uuid, p_ok boolean, p_error text default null,
                                                    p_invalid_tokens text[] default '{}')
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  delete from public.push_tokens where token = any (coalesce(p_invalid_tokens, '{}'));
  update public.push_outbox
  set sent_at = case when p_ok then now() end,
      locked_until = case when p_ok then locked_until else now() + interval '1 minute' end,
      error = left(p_error, 500)
  where id = p_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Rechte
-- ---------------------------------------------------------------------------
do $$
declare
  f text;
begin
  foreach f in array array[
    'public.start_direct_chat(uuid)',
    'public.create_group_chat(text, uuid[])',
    'public.add_chat_members(uuid, uuid[])',
    'public.rename_group_chat(uuid, text)',
    'public.leave_conversation(uuid)',
    'public.respond_chat_request(uuid, boolean)',
    'public.send_message(uuid, public.message_type, text, text, integer, integer, integer, uuid, uuid, uuid)',
    'public.get_messages(uuid, timestamptz, integer)',
    'public.get_message(uuid)',
    'public.delete_message(uuid)',
    'public.react_to_message(uuid, text)',
    'public.mark_conversation_read(uuid)',
    'public.set_conversation_muted(uuid, timestamptz)',
    'public.get_conversations()',
    'public.get_conversation(uuid)',
    'public.get_unread_chats()',
    'public.block_profile(uuid)',
    'public.unblock_profile(uuid)',
    'public.get_blocked_profiles()',
    'public.report_chat(public.report_target, uuid, text)',
    'public.register_push_token(text, text)',
    'public.unregister_push_token(text)'
  ] loop
    execute format('revoke execute on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
  foreach f in array array[
    'public.claim_push_jobs(integer)',
    'public.complete_push_job(uuid, boolean, text, text[])'
  ] loop
    execute format('revoke execute on function %s from public, anon, authenticated', f);
    execute format('grant execute on function %s to service_role', f);
  end loop;
end;
$$;

-- Beitrittszeit eindeutig ordnen (Aufteilung der Restcents hängt daran),
-- auch wenn mehrere Beitritte in derselben Transaktion passieren.
alter table public.group_members alter column joined_at set default clock_timestamp();

-- Chat einer Geschenkgruppe (für den Chat-Knopf); null, wenn ich nicht dabei bin
create or replace function public.get_gift_group_chat(p_group_id uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select c.id from public.conversations c
  where c.gift_group_id = p_group_id and app.is_conversation_member(c.id);
$$;
revoke all on function public.get_gift_group_chat(uuid) from public, anon;
grant execute on function public.get_gift_group_chat(uuid) to authenticated;
