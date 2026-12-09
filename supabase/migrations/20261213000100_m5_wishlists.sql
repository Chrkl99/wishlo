-- =============================================================================
-- Meilenstein 5: Wunschprofil und Kinderliste
--   * Überraschung ist keine Einstellung mehr: Hauptprofile sehen Reservierungen
--     nie, Eltern sehen sie auf Kinderlisten immer (mit Namen)
--   * Wunsch löschen = Like zurücknehmen (Standardliste), Reihenfolge per RPC
--   * Profilansicht, Listen und Einträge mit Filtern und Status per RPC
--   * Reservieren mit eigenem Fehlercode; Gäste reservieren per Teilen-Link
--   * "Angesehen"-Zähler für den Inhaber (ohne zu verraten, was reserviert ist)
-- =============================================================================

insert into public.app_settings (key, value) values
  ('reservations_per_day', '30'::jsonb),
  ('guest_reservations_per_hour', '20'::jsonb),
  ('wishlists_per_profile', '20'::jsonb)
on conflict (key) do nothing;

-- ---------------------------------------------------------------------------
-- Überraschung folgt dem Profiltyp (keine Wahl)
-- ---------------------------------------------------------------------------
create or replace function app.check_wishlist()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  -- Hauptprofil: Inhaber sieht Reservierungen nie. Kinderliste: Eltern sehen sie.
  new.surprise_mode := exists (
    select 1 from public.profiles p where p.id = new.profile_id and p.type = 'main');
  if new.kind = 'custom' and (new.title is null or char_length(trim(new.title)) = 0) then
    raise exception 'custom lists need a title' using errcode = '22023', hint = 'title';
  end if;
  new.title := nullif(trim(new.title), '');
  if tg_op = 'INSERT' and new.kind = 'custom' and (
    select count(*) from public.wishlists w where w.profile_id = new.profile_id
  ) >= app.setting_int('wishlists_per_profile', 20) then
    raise exception 'too many lists' using errcode = 'WL429';
  end if;
  -- Token setzt nur create_wishlist_share() (lange Zufallstoken)
  if app.is_client_call() and tg_op = 'UPDATE'
     and new.share_token is distinct from old.share_token
     and new.share_token is not null then
    raise exception 'use create_wishlist_share() to create share links' using errcode = 'insufficient_privilege';
  end if;
  if app.is_client_call() and tg_op = 'INSERT' and new.share_token is not null then
    raise exception 'use create_wishlist_share() to create share links' using errcode = 'insufficient_privilege';
  end if;
  if app.is_client_call() and tg_op = 'UPDATE' and new.kind is distinct from old.kind then
    raise exception 'list kind is fixed' using errcode = 'insufficient_privilege';
  end if;
  return new;
end;
$$;

update public.wishlists w set surprise_mode = (p.type = 'main')
from public.profiles p where p.id = w.profile_id;

-- ---------------------------------------------------------------------------
-- Einträge: nur Einstellungen änderbar; Standardliste-Eintrag löschen = Unlike
-- ---------------------------------------------------------------------------
create or replace function app.guard_wishlist_item()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if app.is_client_call() and tg_op = 'UPDATE'
     and (new.wishlist_id is distinct from old.wishlist_id or new.product_id is distinct from old.product_id) then
    raise exception 'move items by adding them to another list' using errcode = 'insufficient_privilege';
  end if;
  new.note := nullif(trim(new.note), '');
  return new;
end;
$$;
create trigger wishlist_items_guard before insert or update on public.wishlist_items
  for each row execute function app.guard_wishlist_item();

create or replace function app.unlike_on_wish_removed()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.reactions r
  using public.wishlists w
  where w.id = old.wishlist_id and w.kind = 'default'
    and r.profile_id = w.profile_id and r.product_id = old.product_id and r.type = 'like';
  return null;
end;
$$;
create trigger wishlist_items_unlike after delete on public.wishlist_items
  for each row execute function app.unlike_on_wish_removed();

-- Gäste können ihre Reservierung mit einem Code zurücknehmen (gespeichert als Hash)
alter table public.reservations
  add column guest_cancel_hash text unique,
  add column wishlist_id uuid references public.wishlists (id) on delete cascade;
update public.reservations r set wishlist_id = wi.wishlist_id
from public.wishlist_items wi where wi.id = r.wishlist_item_id;
create index reservations_list_idx on public.reservations (wishlist_id, created_at);

create or replace function app.fill_reservation_list()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  select wi.wishlist_id into new.wishlist_id from public.wishlist_items wi where wi.id = new.wishlist_item_id;
  return new;
end;
$$;
create trigger reservations_fill_list before insert on public.reservations
  for each row execute function app.fill_reservation_list();

-- ---------------------------------------------------------------------------
-- Aufrufe ("deine Wünsche wurden angesehen"): je Konto und Tag einmal
-- ---------------------------------------------------------------------------
create table public.wishlist_views (
  id                bigint generated always as identity primary key,
  profile_id        uuid not null references public.profiles (id) on delete cascade,
  viewer_account_id uuid references public.accounts (id) on delete cascade,
  viewed_on         date not null default current_date
);
create unique index wishlist_views_once_per_day
  on public.wishlist_views (profile_id, viewer_account_id, viewed_on) where viewer_account_id is not null;
create index wishlist_views_profile_idx on public.wishlist_views (profile_id, viewed_on);
alter table public.wishlist_views enable row level security;

create or replace function app.record_wishlist_view(p_profile_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  if auth.uid() is not null then
    if app.is_profile_manager(p_profile_id) then
      return;
    end if;
    insert into public.wishlist_views (profile_id, viewer_account_id)
    values (p_profile_id, auth.uid())
    on conflict (profile_id, viewer_account_id, viewed_on) where viewer_account_id is not null do nothing;
  elsif (select count(*) from public.wishlist_views v
         where v.profile_id = p_profile_id and v.viewed_on = current_date
           and v.viewer_account_id is null) < 200 then
    insert into public.wishlist_views (profile_id) values (p_profile_id);
  end if;
end;
$$;

-- Preisspanne aus einem Preis (gleiche Grenzen wie public.price_range)
create or replace function app.price_range_for(p_cents integer)
returns public.price_range
language sql
immutable
set search_path = ''
as $$
  select case
    when p_cents is null then null
    when p_cents < 2500 then 'lt_25'
    when p_cents < 5000 then 'r25_50'
    when p_cents < 10000 then 'r50_100'
    when p_cents < 25000 then 'r100_250'
    else 'gte_250'
  end::public.price_range;
$$;

-- Wer hat reserviert (Anzeige): Profilname oder Gastname
create or replace function app.reserver_name(r public.reservations)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce((select p.name from public.profiles p where p.id = r.reserved_by_profile_id), r.guest_name);
$$;

-- ---------------------------------------------------------------------------
-- Profilansicht (eigenes oder fremdes Profil)
-- ---------------------------------------------------------------------------
create or replace function public.get_profile_overview(p_profile_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  p public.profiles;
  v_manager boolean := app.is_profile_manager(p_profile_id);
begin
  if app.my_main_profile_id() is null or not app.can_view_profile(p_profile_id) then
    raise exception 'profile not found' using errcode = 'WL404';
  end if;
  select * into p from public.profiles where id = p_profile_id;
  return jsonb_build_object(
    'id', p.id,
    'type', p.type,
    'name', p.name,
    'handle', p.handle::text,
    'bio', p.bio,
    'avatar_url', p.avatar_url,
    'avatar_preset', p.avatar_preset,
    'birth_day', p.birth_day,
    'birth_month', p.birth_month,
    'age_group', p.age_group,
    'is_manager', v_manager,
    'is_me', p.id = app.my_main_profile_id(),
    'is_friend', app.are_friends(p.id, app.my_main_profile_id()),
    'wish_count', (select count(*) from public.wishlist_items wi
                   join public.wishlists w on w.id = wi.wishlist_id
                   where w.profile_id = p.id and w.kind = 'default' and (v_manager or not wi.hidden))::int,
    -- Nur für Inhaber/Eltern: wie viele haben in 30 Tagen hineingeschaut
    'views_30d', case when v_manager then (
        select count(*) from public.wishlist_views v
        where v.profile_id = p.id and v.viewed_on > current_date - 30)::int end
  );
end;
$$;

-- Listen eines Profils (Standardliste zuerst)
create or replace function public.get_wishlists(p_profile_id uuid)
returns table (
  id               uuid,
  kind             public.wishlist_kind,
  title            text,
  occasion         public.occasion,
  budget_cents     integer,
  item_count       integer,
  share_token      text,
  share_expires_at timestamptz,
  created_at       timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  v_manager boolean := app.is_profile_manager(p_profile_id);
begin
  if app.my_main_profile_id() is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  return query
  select w.id, w.kind, w.title, w.occasion, w.budget_cents,
         (select count(*) from public.wishlist_items wi
          where wi.wishlist_id = w.id and (v_manager or not wi.hidden))::int,
         case when v_manager then w.share_token end,
         case when v_manager then w.share_expires_at end,
         w.created_at
  from public.wishlists w
  where w.profile_id = p_profile_id and app.can_view_wishlist(w.id)
  order by (w.kind = 'default') desc, w.sort_order, w.created_at;
end;
$$;

-- Einträge einer Liste mit Filtern. Status nur für Berechtigte:
--   Inhaber eines Hauptprofils: immer null (Überraschung)
--   Eltern auf Kinderlisten, Schenkende: free / reserved / reserved_by_me + Name
create or replace function public.get_wishlist_items(
  p_wishlist_id  uuid,
  p_price_range  public.price_range default null,
  p_category     text default null,
  p_occasion     public.occasion default null
)
returns table (
  item_id          uuid,
  product_id       uuid,
  title            text,
  brand            text,
  image_url        text,
  category_slug    text,
  price_from_cents integer,
  currency         text,
  priority         smallint,
  note             text,
  occasion         public.occasion,
  hidden           boolean,
  sort_order       integer,
  created_at       timestamptz,
  status           text,
  reserved_by_name text
)
language plpgsql
volatile
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  v_list    public.wishlists;
  v_me      uuid := app.my_main_profile_id();
  v_manager boolean;
begin
  if v_me is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  select * into v_list from public.wishlists w where w.id = p_wishlist_id;
  if not found or not app.can_view_wishlist(p_wishlist_id) then
    raise exception 'list not found' using errcode = 'WL404';
  end if;
  v_manager := app.is_profile_manager(v_list.profile_id);
  perform app.record_wishlist_view(v_list.profile_id);

  return query
  select wi.id, pr.id, pr.title, pr.brand, pr.image_url, pr.category_slug,
         bp.total_cents, coalesce(bp.currency, 'EUR')::text,
         wi.priority, wi.note, wi.occasion, wi.hidden, wi.sort_order, wi.created_at,
         case
           when not app.can_read_reservation(wi.id) then null
           when r.id is null then 'free'
           when r.reserved_by_profile_id = v_me then 'reserved_by_me'
           else 'reserved'
         end,
         case when app.can_read_reservation(wi.id) and r.id is not null then app.reserver_name(r) end
  from public.wishlist_items wi
  join public.products pr on pr.id = wi.product_id
  left join public.product_best_prices bp on bp.product_id = pr.id and bp.country = 'DE'
  left join public.reservations r on r.wishlist_item_id = wi.id
  where wi.wishlist_id = p_wishlist_id
    and (v_manager or not wi.hidden)
    and (p_category is null or pr.category_slug = p_category)
    and (p_occasion is null or wi.occasion in (p_occasion, 'any'))
    and (p_price_range is null or app.price_range_for(bp.total_cents) = p_price_range)
  order by wi.sort_order, wi.created_at desc
  limit 500;
end;
$$;

-- "Hab ich schon": damit Schenkende Doppelte vermeiden
create or replace function public.get_owned_products(p_profile_id uuid)
returns table (product_id uuid, title text, brand text, image_url text, category_slug text, created_at timestamptz)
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
  select pr.id, pr.title, pr.brand, pr.image_url, pr.category_slug, r.created_at
  from public.reactions r
  join public.products pr on pr.id = r.product_id
  where r.profile_id = p_profile_id and r.type = 'owned'
  order by r.created_at desc
  limit 500;
end;
$$;

-- Eigene Reihenfolge (Ziehen in der App)
create or replace function public.reorder_wishlist(p_wishlist_id uuid, p_item_ids uuid[])
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  if not exists (select 1 from public.wishlists w
                 where w.id = p_wishlist_id and app.is_profile_manager(w.profile_id)) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  update public.wishlist_items wi set sort_order = o.pos::int
  from unnest(p_item_ids) with ordinality as o(item_id, pos)
  where wi.id = o.item_id and wi.wishlist_id = p_wishlist_id;
end;
$$;

-- Neue eigene Liste (z. B. "Weihnachten" für ein Kind)
create or replace function public.create_wishlist(
  p_profile_id   uuid,
  p_title        text,
  p_occasion     public.occasion default null,
  p_budget_cents integer default null
)
returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_id uuid;
begin
  if not app.is_profile_manager(p_profile_id) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if p_budget_cents is not null and p_budget_cents < 0 then
    raise exception 'budget must be positive' using errcode = '22023', hint = 'budget';
  end if;
  insert into public.wishlists (profile_id, kind, title, occasion, budget_cents)
  values (p_profile_id, 'custom', p_title, p_occasion, p_budget_cents)
  returning id into v_id;
  return v_id;
end;
$$;

-- Produkte in eine eigene Liste übernehmen (z. B. aus den Likes des Kindes)
create or replace function public.add_to_wishlist(p_wishlist_id uuid, p_product_ids uuid[])
returns integer
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_count integer;
begin
  if not exists (select 1 from public.wishlists w
                 where w.id = p_wishlist_id and app.is_profile_manager(w.profile_id)) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if coalesce(array_length(p_product_ids, 1), 0) > 100 then
    raise exception 'too many products' using errcode = '22023', hint = 'products';
  end if;
  insert into public.wishlist_items (wishlist_id, product_id)
  select p_wishlist_id, pr.id from public.products pr where pr.id = any (p_product_ids)
  on conflict (wishlist_id, product_id) do nothing;
  get diagnostics v_count = row_count;
  return v_count;
end;
$$;

-- ---------------------------------------------------------------------------
-- Reservieren (angemeldet)
-- ---------------------------------------------------------------------------
create or replace function public.reserve_wishlist_item(p_item_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me   uuid := app.my_main_profile_id();
  v_list public.wishlists;
begin
  if v_me is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  select w.* into v_list from public.wishlist_items wi
  join public.wishlists w on w.id = wi.wishlist_id
  where wi.id = p_item_id and not wi.hidden;
  if not found or not app.can_read_reservation(p_item_id) then
    raise exception 'item not found' using errcode = 'WL404';
  end if;
  if v_list.profile_id = v_me then
    raise exception 'own wishes cannot be reserved' using errcode = 'insufficient_privilege';
  end if;
  if (select count(*) from public.reservations r
      where r.reserved_by_profile_id = v_me and r.created_at > now() - interval '1 day')
     >= app.setting_int('reservations_per_day', 30) then
    raise exception 'too many reservations' using errcode = 'WL429';
  end if;
  insert into public.reservations (wishlist_item_id, reserved_by_profile_id)
  values (p_item_id, v_me)
  on conflict (wishlist_item_id) do nothing;
  if not found then
    raise exception 'already reserved' using errcode = 'WL409';
  end if;
end;
$$;

create or replace function public.cancel_reservation(p_item_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  delete from public.reservations r
  where r.wishlist_item_id = p_item_id and r.reserved_by_profile_id = app.my_main_profile_id();
  if not found then
    raise exception 'reservation not found' using errcode = 'WL404';
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Geteilte Liste (Web-Ansicht, ohne Login)
-- ---------------------------------------------------------------------------
create or replace function app.shared_list(p_token text)
returns public.wishlists
language sql
stable
security definer
set search_path = ''
as $$
  select w.* from public.wishlists w
  where p_token is not null and char_length(p_token) >= 32
    and w.share_token = p_token
    and (w.share_expires_at is null or w.share_expires_at > now());
$$;

-- Liefert null bei ungültigem, widerrufenem oder abgelaufenem Token.
-- Schenkende sehen, was reserviert ist und von wem (Vorname/Gastname), damit
-- nichts doppelt gekauft wird. E-Mail-Adressen nie.
create or replace function public.get_shared_wishlist(p_token text)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_list    public.wishlists := app.shared_list(p_token);
  v_profile public.profiles;
  -- Angemeldeter Inhaber eines Hauptprofils öffnet den eigenen Link: kein Status
  v_hide    boolean;
begin
  if v_list.id is null then
    return null;
  end if;
  select * into v_profile from public.profiles where id = v_list.profile_id;
  v_hide := v_list.surprise_mode and auth.uid() is not null and app.is_profile_manager(v_profile.id);
  perform app.record_wishlist_view(v_profile.id);

  return jsonb_build_object(
    'wishlist', jsonb_build_object(
      'id', v_list.id,
      'title', v_list.title,
      'kind', v_list.kind,
      'occasion', v_list.occasion,
      'budget_cents', v_list.budget_cents,
      'expires_at', v_list.share_expires_at
    ),
    'profile', jsonb_build_object(
      'name', v_profile.name,
      'avatar_url', v_profile.avatar_url,
      'avatar_preset', v_profile.avatar_preset,
      'type', v_profile.type,
      'age_group', v_profile.age_group,
      'birth_day', v_profile.birth_day,
      'birth_month', v_profile.birth_month
    ),
    'items', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', wi.id,
        'priority', wi.priority,
        'note', wi.note,
        'occasion', wi.occasion,
        'price_from_cents', bp.total_cents,
        'currency', coalesce(bp.currency, 'EUR'),
        'product', jsonb_build_object(
          'id', pr.id, 'title', pr.title, 'brand', pr.brand, 'image_url', pr.image_url,
          'category_slug', pr.category_slug
        ),
        'status', case when v_hide then null when r.id is null then 'free' else 'reserved' end,
        'reserved_by_name', case when v_hide or r.id is null then null else app.reserver_name(r) end
      ) order by wi.sort_order, wi.created_at desc)
      from public.wishlist_items wi
      join public.products pr on pr.id = wi.product_id
      left join public.product_best_prices bp on bp.product_id = pr.id and bp.country = 'DE'
      left join public.reservations r on r.wishlist_item_id = wi.id
      where wi.wishlist_id = v_list.id and wi.hidden = false
    ), '[]'::jsonb)
  );
end;
$$;

-- Gast reserviert per Link. Liefert einen Code zum Zurücknehmen (nur einmal sichtbar).
create or replace function public.reserve_shared_item(
  p_token   text,
  p_item_id uuid,
  p_name    text,
  p_email   text
)
returns text
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_list public.wishlists := app.shared_list(p_token);
  v_code text;
begin
  if v_list.id is null or not exists (
    select 1 from public.wishlist_items wi
    where wi.id = p_item_id and wi.wishlist_id = v_list.id and not wi.hidden
  ) then
    raise exception 'item not found' using errcode = 'WL404';
  end if;
  if p_name is null or char_length(trim(p_name)) not between 1 and 80 then
    raise exception 'name required' using errcode = '22023', hint = 'name';
  end if;
  if p_email is null or char_length(p_email) > 254
     or trim(p_email) !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    raise exception 'email invalid' using errcode = '22023', hint = 'email';
  end if;
  if (select count(*) from public.reservations r
      where r.wishlist_id = v_list.id and r.reserved_by_profile_id is null
        and r.created_at > now() - interval '1 hour')
     >= app.setting_int('guest_reservations_per_hour', 20) then
    raise exception 'too many reservations' using errcode = 'WL429';
  end if;
  v_code := translate(encode(extensions.gen_random_bytes(18), 'base64'), '+/=', '-_');
  insert into public.reservations (wishlist_item_id, guest_name, guest_email, guest_cancel_hash)
  values (p_item_id, trim(p_name), lower(trim(p_email)),
          encode(extensions.digest(v_code, 'sha256'), 'hex'))
  on conflict (wishlist_item_id) do nothing;
  if not found then
    raise exception 'already reserved' using errcode = 'WL409';
  end if;
  return v_code;
end;
$$;

create or replace function public.cancel_shared_reservation(p_token text, p_item_id uuid, p_code text)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_list public.wishlists := app.shared_list(p_token);
begin
  delete from public.reservations r
  where v_list.id is not null
    and r.wishlist_id = v_list.id
    and r.wishlist_item_id = p_item_id
    and p_code is not null
    and r.guest_cancel_hash = encode(extensions.digest(p_code, 'sha256'), 'hex');
  if not found then
    raise exception 'reservation not found' using errcode = 'WL404';
  end if;
end;
$$;

-- ---------------------------------------------------------------------------
-- Rechte
-- ---------------------------------------------------------------------------
revoke all on function public.get_profile_overview(uuid) from public, anon;
revoke all on function public.get_wishlists(uuid) from public, anon;
revoke all on function public.get_wishlist_items(uuid, public.price_range, text, public.occasion) from public, anon;
revoke all on function public.get_owned_products(uuid) from public, anon;
revoke all on function public.reorder_wishlist(uuid, uuid[]) from public, anon;
revoke all on function public.add_to_wishlist(uuid, uuid[]) from public, anon;
revoke all on function public.create_wishlist(uuid, text, public.occasion, integer) from public, anon;
revoke all on function public.reserve_wishlist_item(uuid) from public, anon;
revoke all on function public.cancel_reservation(uuid) from public, anon;
revoke all on function public.reserve_shared_item(text, uuid, text, text) from public;
revoke all on function public.cancel_shared_reservation(text, uuid, text) from public;

grant execute on function public.get_profile_overview(uuid) to authenticated;
grant execute on function public.get_wishlists(uuid) to authenticated;
grant execute on function public.get_wishlist_items(uuid, public.price_range, text, public.occasion) to authenticated;
grant execute on function public.get_owned_products(uuid) to authenticated;
grant execute on function public.reorder_wishlist(uuid, uuid[]) to authenticated;
grant execute on function public.add_to_wishlist(uuid, uuid[]) to authenticated;
grant execute on function public.create_wishlist(uuid, text, public.occasion, integer) to authenticated;
grant execute on function public.reserve_wishlist_item(uuid) to authenticated;
grant execute on function public.cancel_reservation(uuid) to authenticated;
grant execute on function public.get_shared_wishlist(text) to anon, authenticated;
grant execute on function public.reserve_shared_item(text, uuid, text, text) to anon, authenticated;
grant execute on function public.cancel_shared_reservation(text, uuid, text) to anon, authenticated;
