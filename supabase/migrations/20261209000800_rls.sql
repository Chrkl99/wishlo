-- =============================================================================
-- 08 Row Level Security
-- Grundsatz: RLS auf jeder Tabelle, Policies nur für "authenticated".
-- "anon" bekommt keinen Tabellenzugriff; geteilte Listen nur über
-- public.get_shared_wishlist(token).
-- =============================================================================

-- ---------------------------------------------------------------------------
-- Bereichsübergreifende Hilfsfunktionen
-- ---------------------------------------------------------------------------

-- Gehört das aktuelle Konto zur Empfängerseite der Gruppe
-- (Empfänger selbst oder Manager des Empfängerprofils, z. B. Eltern)?
create or replace function app.is_recipient_side(p_group_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.gift_groups g
    join public.profile_managers pm on pm.profile_id = g.recipient_profile_id
    where g.id = p_group_id and pm.account_id = auth.uid()
  );
$$;

-- Ist das aktuelle Konto (über sein Hauptprofil) Mitglied der Gruppe?
create or replace function app.is_group_member(p_group_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.group_members gm
    where gm.group_id = p_group_id
      and gm.profile_id = app.my_main_profile_id()
  );
$$;

-- Lesen einer Geschenkgruppe: Mitglied UND nicht Empfängerseite.
create or replace function app.can_read_group(p_group_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select app.is_group_member(p_group_id) and not app.is_recipient_side(p_group_id);
$$;

create or replace function app.is_group_organizer(p_group_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.gift_groups g
    where g.id = p_group_id and g.organizer_profile_id = app.my_main_profile_id()
  ) and not app.is_recipient_side(p_group_id);
$$;

create or replace function app.are_friends(p_a uuid, p_b uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.friendships f
    where f.status = 'accepted'
      and least(f.profile_a, f.profile_b) = least(p_a, p_b)
      and greatest(f.profile_a, f.profile_b) = greatest(p_a, p_b)
  );
$$;

-- Darf das aktuelle Konto dieses Profil sehen?
--  * eigene/verwaltete Profile immer
--  * Kinderprofile sonst nie (nur per Share-Token über RPC)
--  * Hauptprofile: public; friends -> befreundet; zusätzlich sichtbar, wenn
--    eine Freundschaftsanfrage besteht oder ich in einer Gruppe für die Person bin
create or replace function app.can_view_profile(p_profile_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select
    app.is_profile_manager(p_profile_id)
    or exists (
      select 1 from public.profiles p
      where p.id = p_profile_id
        and p.type = 'main'
        and not exists (
          select 1 from public.blocks b
          where b.blocker_id = p.id and b.blocked_id = app.my_main_profile_id()
        )
        and (
          p.visibility = 'public'
          or (p.visibility = 'friends' and app.are_friends(p.id, app.my_main_profile_id()))
          or exists (
            select 1 from public.friendships f
            where f.status = 'pending'
              and ((f.profile_a = p.id and f.profile_b = app.my_main_profile_id())
                or (f.profile_b = p.id and f.profile_a = app.my_main_profile_id()))
          )
          or exists (
            select 1 from public.gift_groups g
            where g.recipient_profile_id = p.id and app.can_read_group(g.id)
          )
        )
    );
$$;

-- Darf das aktuelle Konto diese Wunschliste sehen (ohne Share-Token)?
create or replace function app.can_view_wishlist(p_wishlist_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.wishlists w
    join public.profiles p on p.id = w.profile_id
    where w.id = p_wishlist_id
      and (
        app.is_profile_manager(w.profile_id)
        or (p.type = 'main' and app.can_view_profile(p.id))
      )
  );
$$;

-- Reservierung lesen: wer die Liste sieht, außer der Empfängerseite.
-- Ausnahme: Kinderliste mit abgeschalteter Überraschung -> Eltern sehen sie.
create or replace function app.can_read_reservation(p_wishlist_item_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.wishlist_items wi
    join public.wishlists w on w.id = wi.wishlist_id
    where wi.id = p_wishlist_item_id
      and app.can_view_wishlist(w.id)
      and (
        not app.is_profile_manager(w.profile_id)
        or w.surprise_mode = false
      )
  );
$$;

create or replace function app.is_conversation_member(p_conversation_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.conversation_members cm
    join public.conversations c on c.id = cm.conversation_id
    where cm.conversation_id = p_conversation_id
      and cm.profile_id = app.my_main_profile_id()
      -- Geschenkgruppen-Chat zusätzlich an die Gruppen-Regel binden
      and (c.gift_group_id is null or app.can_read_group(c.gift_group_id))
  );
$$;

create or replace function app.can_view_video(p_video_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.videos v
    where v.id = p_video_id
      and (v.status = 'live' or app.is_profile_manager(v.creator_profile_id))
  );
$$;

grant execute on all functions in schema app to authenticated, anon, service_role;

-- ---------------------------------------------------------------------------
-- RLS aktivieren: auf jeder Tabelle in public
-- ---------------------------------------------------------------------------
do $$
declare
  t record;
begin
  for t in select tablename from pg_tables where schemaname = 'public' loop
    execute format('alter table public.%I enable row level security', t.tablename);
  end loop;
end;
$$;

-- anon hat keinerlei direkten Tabellenzugriff
revoke all on all tables in schema public from anon;
alter default privileges in schema public revoke all on tables from anon;

-- ---------------------------------------------------------------------------
-- Konfiguration: lesbar für angemeldete Nutzer, schreibbar nur service_role
-- ---------------------------------------------------------------------------
create policy "read config" on public.country_config for select to authenticated using (true);
create policy "read config" on public.payment_fee_config for select to authenticated using (true);
create policy "read config" on public.payout_fee_config for select to authenticated using (true);
create policy "read config" on public.app_settings for select to authenticated using (true);
create policy "read categories" on public.categories for select to authenticated using (true);

-- ---------------------------------------------------------------------------
-- Konten und Profile
-- ---------------------------------------------------------------------------
create policy "own account read" on public.accounts
  for select to authenticated using (id = auth.uid());
create policy "own account update" on public.accounts
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

create policy "profiles visible" on public.profiles
  for select to authenticated using (app.can_view_profile(id));
-- Hauptprofil entsteht beim Signup; aus der App nur Kinderprofile anlegen
create policy "create child profile" on public.profiles
  for insert to authenticated
  with check (account_id = auth.uid() and type = 'child');
create policy "manager updates profile" on public.profiles
  for update to authenticated
  using (app.is_profile_manager(id)) with check (app.is_profile_manager(id));
-- Kinderprofile löschen nur der Eigentümer (Eltern); Hauptprofil nur über Kontolöschung
create policy "owner deletes child profile" on public.profiles
  for delete to authenticated using (type = 'child' and account_id = auth.uid());

create policy "managers of my profiles" on public.profile_managers
  for select to authenticated using (app.is_profile_manager(profile_id));
-- Zweites Elternteil hinzufügen/entfernen: nur der Eigentümer des Kinderprofils
create policy "owner adds co-parent" on public.profile_managers
  for insert to authenticated
  with check (
    role = 'co_parent'
    and exists (select 1 from public.profiles p where p.id = profile_id and p.account_id = auth.uid())
  );
create policy "owner or self removes co-parent" on public.profile_managers
  for delete to authenticated
  using (
    role = 'co_parent'
    and (account_id = auth.uid()
      or exists (select 1 from public.profiles p where p.id = profile_id and p.account_id = auth.uid()))
  );

create policy "details visible with profile" on public.profile_details
  for select to authenticated using (app.can_view_profile(profile_id));
create policy "manager writes details" on public.profile_details
  for all to authenticated
  using (app.is_profile_manager(profile_id)) with check (app.is_profile_manager(profile_id));

-- Adresse: Manager oder Mitglieder einer lesbaren Gruppe für diese Person
create policy "address for manager and gift groups" on public.profile_addresses
  for select to authenticated using (
    app.is_profile_manager(profile_id)
    or exists (
      select 1 from public.gift_groups g
      where g.recipient_profile_id = profile_addresses.profile_id
        and g.status in ('open', 'funded', 'paid_out')
        and app.can_read_group(g.id)
    )
  );
create policy "manager writes address" on public.profile_addresses
  for all to authenticated
  using (app.is_profile_manager(profile_id)) with check (app.is_profile_manager(profile_id));

create policy "interests visible with profile" on public.profile_interests
  for select to authenticated using (app.can_view_profile(profile_id));
create policy "manager writes interests" on public.profile_interests
  for all to authenticated
  using (app.is_profile_manager(profile_id)) with check (app.is_profile_manager(profile_id));

-- ---------------------------------------------------------------------------
-- Soziales
-- ---------------------------------------------------------------------------
create policy "own friendships" on public.friendships
  for select to authenticated
  using (app.is_my_main_profile(profile_a) or app.is_my_main_profile(profile_b));
create policy "send friend request" on public.friendships
  for insert to authenticated
  with check (app.is_my_main_profile(profile_a) and status = 'pending');
create policy "update own friendship" on public.friendships
  for update to authenticated
  using (app.is_my_main_profile(profile_a) or app.is_my_main_profile(profile_b))
  with check (app.is_my_main_profile(profile_a) or app.is_my_main_profile(profile_b));
create policy "end friendship" on public.friendships
  for delete to authenticated
  using (app.is_my_main_profile(profile_a) or app.is_my_main_profile(profile_b));

create policy "follows visible" on public.follows
  for select to authenticated
  using (app.is_my_main_profile(follower_id) or app.can_view_profile(creator_id));
create policy "follow" on public.follows
  for insert to authenticated with check (app.is_my_main_profile(follower_id));
create policy "unfollow" on public.follows
  for delete to authenticated using (app.is_my_main_profile(follower_id));

create policy "own blocks" on public.blocks
  for all to authenticated
  using (app.is_my_main_profile(blocker_id)) with check (app.is_my_main_profile(blocker_id));

-- ---------------------------------------------------------------------------
-- Katalog: lesen ja, schreiben nur Backend (Edge Functions)
-- ---------------------------------------------------------------------------
create policy "read products" on public.products for select to authenticated using (true);
create policy "read offers" on public.offers for select to authenticated using (true);

-- ---------------------------------------------------------------------------
-- Feed
-- ---------------------------------------------------------------------------
create policy "videos visible" on public.videos
  for select to authenticated using (app.can_view_video(id));
create policy "upload video" on public.videos
  for insert to authenticated with check (app.is_my_main_profile(creator_profile_id));
create policy "edit own video" on public.videos
  for update to authenticated
  using (app.is_my_main_profile(creator_profile_id))
  with check (app.is_my_main_profile(creator_profile_id));
create policy "delete own video" on public.videos
  for delete to authenticated using (app.is_my_main_profile(creator_profile_id));

-- Likes/"hab ich" sind Teil des sichtbaren Profils; "nicht mein Ding" bleibt privat
create policy "reactions visible" on public.reactions
  for select to authenticated using (
    app.is_profile_manager(profile_id)
    or (type in ('like', 'owned') and app.can_view_profile(profile_id))
  );
create policy "react as managed profile" on public.reactions
  for insert to authenticated with check (app.is_profile_manager(profile_id));
create policy "remove own reaction" on public.reactions
  for delete to authenticated using (app.is_profile_manager(profile_id));

create policy "own save folders" on public.save_folders
  for all to authenticated
  using (app.is_profile_manager(profile_id)) with check (app.is_profile_manager(profile_id));
create policy "own saves" on public.saves
  for all to authenticated
  using (app.is_profile_manager(profile_id)) with check (app.is_profile_manager(profile_id));
create policy "own earmarks" on public.earmarks
  for all to authenticated
  using (app.is_my_main_profile(profile_id)) with check (app.is_my_main_profile(profile_id));

create policy "comments visible" on public.comments
  for select to authenticated using (
    app.can_view_video(video_id)
    and (status = 'visible' or app.is_my_main_profile(profile_id))
  );
create policy "write comment" on public.comments
  for insert to authenticated
  with check (app.is_my_main_profile(profile_id) and app.can_view_video(video_id));
create policy "edit own comment" on public.comments
  for update to authenticated
  using (app.is_my_main_profile(profile_id)) with check (app.is_my_main_profile(profile_id));
-- Ersteller kann Kommentare unter eigenen Videos löschen
create policy "delete own or on own video" on public.comments
  for delete to authenticated using (
    app.is_my_main_profile(profile_id)
    or exists (
      select 1 from public.videos v
      where v.id = comments.video_id and app.is_my_main_profile(v.creator_profile_id)
    )
  );

create policy "comment likes visible" on public.comment_likes
  for select to authenticated using (
    exists (select 1 from public.comments c where c.id = comment_id and app.can_view_video(c.video_id))
  );
create policy "like comment" on public.comment_likes
  for insert to authenticated with check (app.is_my_main_profile(profile_id));
create policy "unlike comment" on public.comment_likes
  for delete to authenticated using (app.is_my_main_profile(profile_id));

-- ---------------------------------------------------------------------------
-- Wunschlisten und Reservierungen
-- ---------------------------------------------------------------------------
create policy "wishlists visible" on public.wishlists
  for select to authenticated using (app.can_view_wishlist(id));
create policy "manager creates wishlist" on public.wishlists
  for insert to authenticated
  with check (app.is_profile_manager(profile_id) and kind = 'custom');
create policy "manager updates wishlist" on public.wishlists
  for update to authenticated
  using (app.is_profile_manager(profile_id)) with check (app.is_profile_manager(profile_id));
create policy "manager deletes custom wishlist" on public.wishlists
  for delete to authenticated using (app.is_profile_manager(profile_id) and kind = 'custom');

create policy "wishlist items visible" on public.wishlist_items
  for select to authenticated using (
    app.can_view_wishlist(wishlist_id)
    and (
      hidden = false
      or exists (select 1 from public.wishlists w where w.id = wishlist_id and app.is_profile_manager(w.profile_id))
    )
  );
create policy "manager writes wishlist items" on public.wishlist_items
  for all to authenticated
  using (exists (select 1 from public.wishlists w where w.id = wishlist_id and app.is_profile_manager(w.profile_id)))
  with check (exists (select 1 from public.wishlists w where w.id = wishlist_id and app.is_profile_manager(w.profile_id)));

create policy "reservations visible except recipient side" on public.reservations
  for select to authenticated using (app.can_read_reservation(wishlist_item_id));
create policy "reserve visible item" on public.reservations
  for insert to authenticated with check (
    app.is_my_main_profile(reserved_by_profile_id)
    and app.can_read_reservation(wishlist_item_id)
    and not exists (
      select 1 from public.wishlist_items wi
      join public.wishlists w on w.id = wi.wishlist_id
      where wi.id = wishlist_item_id and app.is_profile_manager(w.profile_id)
    )
  );
create policy "cancel own reservation" on public.reservations
  for delete to authenticated using (app.is_my_main_profile(reserved_by_profile_id));

-- ---------------------------------------------------------------------------
-- Geschenkgruppen und Zahlungen
-- ---------------------------------------------------------------------------
create policy "gift groups for members, never recipient side" on public.gift_groups
  for select to authenticated using (app.can_read_group(id));
create policy "start gift group" on public.gift_groups
  for insert to authenticated with check (
    app.is_my_main_profile(organizer_profile_id)
    and not app.is_profile_manager(recipient_profile_id)
    and app.can_view_profile(recipient_profile_id)
  );
create policy "organizer edits gift group" on public.gift_groups
  for update to authenticated
  using (app.is_group_organizer(id)) with check (app.is_group_organizer(id));

create policy "members visible to group" on public.group_members
  for select to authenticated using (app.can_read_group(group_id));
create policy "organizer adds members" on public.group_members
  for insert to authenticated with check (app.is_group_organizer(group_id) and role = 'member');
create policy "organizer edits members" on public.group_members
  for update to authenticated
  using (app.is_group_organizer(group_id)) with check (app.is_group_organizer(group_id) and role = 'member');
create policy "organizer removes or member leaves" on public.group_members
  for delete to authenticated using (
    role = 'member' and (app.is_group_organizer(group_id) or app.is_my_main_profile(profile_id))
  );

-- Zahlungen: lesen für Gruppe, schreiben nur Backend (Stripe-Webhook)
create policy "payments visible to group" on public.payments
  for select to authenticated using (app.can_read_group(group_id));

-- ---------------------------------------------------------------------------
-- Chat
-- ---------------------------------------------------------------------------
create policy "my conversations" on public.conversations
  for select to authenticated using (app.is_conversation_member(id));
-- Anlegen läuft später über eine RPC (Freundschafts-/Anfrage-Prüfung)

create policy "members of my conversations" on public.conversation_members
  for select to authenticated using (app.is_conversation_member(conversation_id));
create policy "update own membership" on public.conversation_members
  for update to authenticated
  using (app.is_my_main_profile(profile_id)) with check (app.is_my_main_profile(profile_id));
create policy "leave conversation" on public.conversation_members
  for delete to authenticated using (app.is_my_main_profile(profile_id));

create policy "messages in my conversations" on public.messages
  for select to authenticated using (app.is_conversation_member(conversation_id));
create policy "send message" on public.messages
  for insert to authenticated with check (
    app.is_my_main_profile(sender_profile_id) and app.is_conversation_member(conversation_id)
  );
create policy "delete own message" on public.messages
  for update to authenticated
  using (app.is_my_main_profile(sender_profile_id))
  with check (app.is_my_main_profile(sender_profile_id));

-- ---------------------------------------------------------------------------
-- Moderation
-- ---------------------------------------------------------------------------
create policy "own reports" on public.reports
  for select to authenticated using (app.is_my_main_profile(reporter_profile_id));
create policy "report content" on public.reports
  for insert to authenticated with check (
    app.is_my_main_profile(reporter_profile_id) and status = 'open'
  );

-- ---------------------------------------------------------------------------
-- RPCs für geteilte Listen
-- ---------------------------------------------------------------------------

-- Teilen-Link erzeugen (oder erneuern). Nur Manager. Liefert das Token.
create or replace function public.create_wishlist_share(p_wishlist_id uuid, p_expires_at timestamptz default null)
returns text
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_token text;
begin
  if not exists (
    select 1 from public.wishlists w
    where w.id = p_wishlist_id and app.is_profile_manager(w.profile_id)
  ) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if p_expires_at is not null and p_expires_at <= now() then
    raise exception 'expiry must be in the future' using errcode = 'check_violation';
  end if;
  v_token := translate(encode(extensions.gen_random_bytes(32), 'base64'), '+/=', '-_');
  update public.wishlists
     set share_token = v_token, share_expires_at = p_expires_at
   where id = p_wishlist_id;
  return v_token;
end;
$$;

-- Teilen-Link widerrufen.
create or replace function public.revoke_wishlist_share(p_wishlist_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  if not exists (
    select 1 from public.wishlists w
    where w.id = p_wishlist_id and app.is_profile_manager(w.profile_id)
  ) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  update public.wishlists set share_token = null, share_expires_at = null where id = p_wishlist_id;
end;
$$;

-- Geteilte Liste per Token lesen (auch ohne Login, z. B. Web-Ansicht).
-- Liefert null bei ungültigem, widerrufenem oder abgelaufenem Token.
-- Reservierungsstatus ja, Name des Reservierenden nein (Datenschutz für Gäste).
create or replace function public.get_shared_wishlist(p_token text)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_list public.wishlists;
  v_profile public.profiles;
begin
  if p_token is null or char_length(p_token) < 32 then
    return null;
  end if;

  select * into v_list from public.wishlists w
  where w.share_token = p_token
    and (w.share_expires_at is null or w.share_expires_at > now());
  if not found then
    return null;
  end if;

  select * into v_profile from public.profiles where id = v_list.profile_id;

  return jsonb_build_object(
    'wishlist', jsonb_build_object(
      'id', v_list.id,
      'title', v_list.title,
      'kind', v_list.kind,
      'occasion', v_list.occasion,
      'budget_cents', v_list.budget_cents
    ),
    'profile', jsonb_build_object(
      'name', v_profile.name,
      'avatar_url', v_profile.avatar_url,
      'type', v_profile.type,
      'age_group', v_profile.age_group
    ),
    'items', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', wi.id,
        'priority', wi.priority,
        'note', wi.note,
        'occasion', wi.occasion,
        'product', jsonb_build_object(
          'id', pr.id, 'title', pr.title, 'brand', pr.brand, 'image_url', pr.image_url
        ),
        'reserved', exists (select 1 from public.reservations r where r.wishlist_item_id = wi.id)
      ) order by wi.priority desc, wi.sort_order, wi.created_at desc)
      from public.wishlist_items wi
      join public.products pr on pr.id = wi.product_id
      where wi.wishlist_id = v_list.id and wi.hidden = false
    ), '[]'::jsonb)
  );
end;
$$;

revoke execute on function public.create_wishlist_share(uuid, timestamptz) from public, anon;
revoke execute on function public.revoke_wishlist_share(uuid) from public, anon;
grant execute on function public.create_wishlist_share(uuid, timestamptz) to authenticated;
grant execute on function public.revoke_wishlist_share(uuid) to authenticated;
grant execute on function public.get_shared_wishlist(text) to anon, authenticated;
