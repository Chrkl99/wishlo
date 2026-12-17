-- =============================================================================
-- Listen mit Datum und Partner (gemeinsame Liste), eigene Wünsche ohne Link,
-- eigene Einträge bei "Hab ich schon", Folgen und vollständige Profilköpfe.
-- =============================================================================

-- ---------------------------------------------------------------------------
-- 1. Eigene Einträge: interne Produkte ohne Shop-Link, gehören einem Profil.
--    Der Betrag ist die Schätzung des Wünschenden (kein Shop-Preis) und wird
--    in der App als "ca." angezeigt; Preisvergleich gibt es dafür nicht.
-- ---------------------------------------------------------------------------
alter table public.products
  add column custom_profile_id uuid references public.profiles (id) on delete cascade,
  add column custom_price_cents integer check (custom_price_cents between 0 and 10000000),
  add constraint custom_price_only_custom check (custom_price_cents is null or custom_profile_id is not null);
create index products_custom_idx on public.products (custom_profile_id) where custom_profile_id is not null;

drop policy "read products" on public.products;
create policy "read products" on public.products for select to authenticated
  using (custom_profile_id is null or app.can_view_profile(custom_profile_id));

create or replace function public.add_custom_wish(p_wishlist_id uuid, p_title text, p_note text default null,
                                                  p_price_cents integer default null)
returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_list public.wishlists;
  v_product uuid;
  v_item uuid;
begin
  select * into v_list from public.wishlists where id = p_wishlist_id;
  if not found or app.my_main_profile_id() is null or not app.is_profile_manager(v_list.profile_id) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if char_length(btrim(coalesce(p_title, ''))) not between 1 and 200 then
    raise exception 'title required' using errcode = '22023', hint = 'title';
  end if;
  if p_price_cents is not null and p_price_cents < 0 then
    raise exception 'price must be positive' using errcode = '22023', hint = 'price';
  end if;
  insert into public.products (title, custom_profile_id, custom_price_cents)
  values (btrim(p_title), v_list.profile_id, p_price_cents)
  returning id into v_product;
  insert into public.wishlist_items (wishlist_id, product_id, note)
  values (p_wishlist_id, v_product, nullif(btrim(p_note), ''))
  returning id into v_item;
  return v_item;
end;
$$;

create or replace function public.add_custom_owned(p_profile_id uuid, p_title text)
returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_product uuid;
begin
  if app.my_main_profile_id() is null or not app.is_profile_manager(p_profile_id) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if char_length(btrim(coalesce(p_title, ''))) not between 1 and 200 then
    raise exception 'title required' using errcode = '22023', hint = 'title';
  end if;
  insert into public.products (title, custom_profile_id)
  values (btrim(p_title), p_profile_id)
  returning id into v_product;
  insert into public.reactions (profile_id, product_id, type) values (p_profile_id, v_product, 'owned');
  return v_product;
end;
$$;

-- Eigene Produkte verschwinden mit dem letzten Eintrag
create or replace function app.drop_orphan_custom_product()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.products p
  where p.id = old.product_id and p.custom_profile_id is not null
    and not exists (select 1 from public.wishlist_items wi where wi.product_id = p.id)
    and not exists (select 1 from public.reactions r where r.product_id = p.id);
  return null;
end;
$$;
create trigger wishlist_items_drop_custom after delete on public.wishlist_items
  for each row execute function app.drop_orphan_custom_product();
create trigger reactions_drop_custom after delete on public.reactions
  for each row execute function app.drop_orphan_custom_product();

-- Eigene Produkte gehören nur in Listen ihres Profils
create or replace function app.guard_custom_item()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if exists (select 1 from public.products p join public.wishlists w on w.id = new.wishlist_id
             where p.id = new.product_id and p.custom_profile_id is not null
               and p.custom_profile_id <> w.profile_id) then
    raise exception 'product not available' using errcode = 'WL404';
  end if;
  return new;
end;
$$;
create trigger wishlist_items_guard_custom before insert or update on public.wishlist_items
  for each row execute function app.guard_custom_item();

-- ---------------------------------------------------------------------------
-- 2. Listen: Datum und Partner (gemeinsame Liste, z. B. Hochzeit)
--    Partner gehören zur Empfängerseite: keine Reservierungen, keine Gruppen.
-- ---------------------------------------------------------------------------
alter table public.wishlists add column event_date date;

create table public.wishlist_partners (
  wishlist_id uuid not null references public.wishlists (id) on delete cascade,
  profile_id  uuid not null references public.profiles (id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (wishlist_id, profile_id)
);
create index wishlist_partners_profile_idx on public.wishlist_partners (profile_id);
alter table public.wishlist_partners enable row level security;
create policy "partners visible" on public.wishlist_partners for select to authenticated
  using (app.can_view_wishlist(wishlist_id) or app.is_my_main_profile(profile_id));
revoke all on public.wishlist_partners from anon;
revoke insert, update, delete on public.wishlist_partners from authenticated;

-- Bin ich (mit meinem Hauptprofil) Partner dieser Liste?
create or replace function app.is_list_partner(p_wishlist_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.wishlist_partners wp
    join public.profiles p on p.id = wp.profile_id
    where wp.wishlist_id = p_wishlist_id and p.type = 'main' and p.account_id = auth.uid()
  );
$$;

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
      and not app.is_list_partner(w.id)
      and (
        not app.is_profile_manager(w.profile_id)
        or w.surprise_mode = false
      )
  );
$$;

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
    join public.profiles p on p.id = g.recipient_profile_id
    where g.id = p_group_id
      and p.type = 'main'
      and p.account_id = auth.uid()
  ) or exists (
    select 1
    from public.gift_groups g
    join public.wishlist_items wi on wi.id = g.wishlist_item_id
    where g.id = p_group_id and app.is_list_partner(wi.wishlist_id)
  );
$$;

-- Partner setzen: nur befreundete Hauptprofile, nie man selbst
create or replace function app.set_list_partners(p_wishlist_id uuid, p_partner_ids uuid[])
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_owner uuid := (select profile_id from public.wishlists where id = p_wishlist_id);
  v_main  uuid := app.my_main_profile_id();
  v_id    uuid;
begin
  if cardinality(coalesce(p_partner_ids, '{}')) > 5 then
    raise exception 'too many partners' using errcode = '22023', hint = 'partners';
  end if;
  foreach v_id in array coalesce(p_partner_ids, '{}') loop
    if v_id = v_owner or not exists (select 1 from public.profiles where id = v_id and type = 'main')
       or not app.are_friends(v_main, v_id) then
      raise exception 'partner must be a friend' using errcode = 'WL404', hint = 'partners';
    end if;
  end loop;
  delete from public.wishlist_partners
  where wishlist_id = p_wishlist_id and not (profile_id = any (coalesce(p_partner_ids, '{}')));
  insert into public.wishlist_partners (wishlist_id, profile_id)
  select p_wishlist_id, x from unnest(coalesce(p_partner_ids, '{}')) x
  on conflict do nothing;
end;
$$;
revoke all on function app.set_list_partners(uuid, uuid[]) from public, anon, authenticated;

drop function public.create_wishlist(uuid, text, public.occasion, integer);
create or replace function public.create_wishlist(
  p_profile_id   uuid,
  p_title        text,
  p_occasion     public.occasion default null,
  p_budget_cents integer default null,
  p_event_date   date default null,
  p_partner_ids  uuid[] default null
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
  insert into public.wishlists (profile_id, kind, title, occasion, budget_cents, event_date)
  values (p_profile_id, 'custom', p_title, p_occasion, p_budget_cents, p_event_date)
  returning id into v_id;
  if p_partner_ids is not null then
    perform app.set_list_partners(v_id, p_partner_ids);
  end if;
  return v_id;
end;
$$;

create or replace function public.update_wishlist(
  p_wishlist_id  uuid,
  p_title        text,
  p_occasion     public.occasion default null,
  p_budget_cents integer default null,
  p_event_date   date default null,
  p_partner_ids  uuid[] default null
)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_list public.wishlists;
begin
  select * into v_list from public.wishlists where id = p_wishlist_id;
  if not found or not app.is_profile_manager(v_list.profile_id) then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if p_budget_cents is not null and p_budget_cents < 0 then
    raise exception 'budget must be positive' using errcode = '22023', hint = 'budget';
  end if;
  update public.wishlists
  set title = case when kind = 'default' then title else p_title end,
      occasion = p_occasion, budget_cents = p_budget_cents, event_date = p_event_date
  where id = p_wishlist_id;
  if v_list.kind = 'custom' then
    perform app.set_list_partners(p_wishlist_id, coalesce(p_partner_ids, '{}'));
  end if;
end;
$$;

drop function public.get_wishlists(uuid);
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
  created_at       timestamptz,
  event_date       date,
  partners         jsonb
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
         w.created_at, w.event_date,
         coalesce((select jsonb_agg(jsonb_build_object('profile_id', p.id, 'name', p.name,
                                                       'avatar_preset', p.avatar_preset) order by wp.created_at)
                   from public.wishlist_partners wp join public.profiles p on p.id = wp.profile_id
                   where wp.wishlist_id = w.id), '[]'::jsonb)
  from public.wishlists w
  where (w.profile_id = p_profile_id
         -- gemeinsame Listen erscheinen auch beim Partner
         or exists (select 1 from public.wishlist_partners wp where wp.wishlist_id = w.id and wp.profile_id = p_profile_id))
    and app.can_view_wishlist(w.id)
  order by (w.kind = 'default') desc, w.sort_order, w.created_at;
end;
$$;


drop function public.get_wishlist_items(uuid, public.price_range, text, public.occasion);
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
  reserved_by_name text,
  group_id         uuid,
  group_collected_cents integer,
  group_target_cents    integer,
  group_is_member  boolean,
  is_custom        boolean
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
         coalesce(bp.total_cents, pr.custom_price_cents), coalesce(bp.currency, 'EUR')::text,
         wi.priority, wi.note, wi.occasion, wi.hidden, wi.sort_order, wi.created_at,
         case
           when not app.can_read_reservation(wi.id) then null
           when r.id is null then 'free'
           when r.gift_group_id is not null then 'group'
           when r.reserved_by_profile_id = v_me then 'reserved_by_me'
           else 'reserved'
         end,
         case when app.can_read_reservation(wi.id) and r.id is not null then app.reserver_name(r) end,
         case when app.can_read_reservation(wi.id) then g.id end,
         case when app.can_read_reservation(wi.id) then g.collected_cents end,
         case when app.can_read_reservation(wi.id) then g.target_cents end,
         case when app.can_read_reservation(wi.id) and g.id is not null then exists (
           select 1 from public.group_members gm where gm.group_id = g.id and gm.profile_id = v_me) end,
         pr.custom_profile_id is not null
  from public.wishlist_items wi
  join public.products pr on pr.id = wi.product_id
  left join public.product_best_prices bp on bp.product_id = pr.id and bp.country = 'DE'
  left join public.reservations r on r.wishlist_item_id = wi.id
  left join public.gift_groups g on g.id = r.gift_group_id
  where wi.wishlist_id = p_wishlist_id
    and (v_manager or not wi.hidden)
    and (p_category is null or pr.category_slug = p_category)
    and (p_occasion is null or wi.occasion in (p_occasion, 'any'))
    and (p_price_range is null
         or app.price_range_for(coalesce(bp.total_cents, pr.custom_price_cents)) = p_price_range)
  order by wi.sort_order, wi.created_at desc
  limit 500;
end;
$$;

drop function public.get_owned_products(uuid);
create or replace function public.get_owned_products(p_profile_id uuid)
returns table (product_id uuid, title text, brand text, image_url text, category_slug text,
               created_at timestamptz, satisfaction text, comment text, is_custom boolean)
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
  select pr.id, pr.title, pr.brand, pr.image_url, pr.category_slug, r.created_at, r.satisfaction, r.comment,
         pr.custom_profile_id is not null
  from public.reactions r
  join public.products pr on pr.id = r.product_id
  where r.profile_id = p_profile_id and r.type = 'owned'
  order by r.created_at desc
  limit 500;
end;
$$;

-- ---------------------------------------------------------------------------
-- 3. Folgen und vollständiger Profilkopf
-- ---------------------------------------------------------------------------
create or replace function public.set_follow(p_profile_id uuid, p_on boolean)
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
  if p_on then
    if p_profile_id = v_me or not app.can_view_profile(p_profile_id)
       or not exists (select 1 from public.profiles where id = p_profile_id and type = 'main')
       or app.is_blocked_between(v_me, p_profile_id) then
      raise exception 'profile not found' using errcode = 'WL404';
    end if;
    insert into public.follows (follower_id, creator_id) values (v_me, p_profile_id) on conflict do nothing;
  else
    delete from public.follows where follower_id = v_me and creator_id = p_profile_id;
  end if;
end;
$$;

create or replace function public.get_profile_overview(p_profile_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  p public.profiles;
  v_me uuid := app.my_main_profile_id();
  v_manager boolean := app.is_profile_manager(p_profile_id);
begin
  if v_me is null or not app.can_view_profile(p_profile_id) then
    raise exception 'profile not found' using errcode = 'WL404';
  end if;
  select * into p from public.profiles where id = p_profile_id;
  return jsonb_build_object(
    'id', p.id,
    'type', p.type,
    'visibility', p.visibility,
    'name', p.name,
    'handle', p.handle::text,
    'bio', p.bio,
    'avatar_url', p.avatar_url,
    'avatar_preset', p.avatar_preset,
    'birth_day', p.birth_day,
    'birth_month', p.birth_month,
    'age_group', p.age_group,
    'is_manager', v_manager,
    'is_me', p.id = v_me,
    'is_friend', app.are_friends(p.id, v_me),
    'wish_count', (select count(*) from public.wishlist_items wi
                   join public.wishlists w on w.id = wi.wishlist_id
                   where w.profile_id = p.id and w.kind = 'default' and (v_manager or not wi.hidden))::int,
    -- Nur für Inhaber/Eltern: wie viele haben in 30 Tagen hineingeschaut
    'views_30d', case when v_manager then (
        select count(*) from public.wishlist_views v
        where v.profile_id = p.id and v.viewed_on > current_date - 30)::int end,
    'friend_count', case when p.type = 'main' then
        (select count(*) from (select app.friend_ids(p.id)) f)::int else 0 end,
    'follower_count', (select count(*) from public.follows f where f.creator_id = p.id)::int,
    'following_count', (select count(*) from public.follows f where f.follower_id = p.id)::int,
    'is_following', exists (select 1 from public.follows f where f.follower_id = v_me and f.creator_id = p.id),
    -- Wer ein Kinderprofil mitpflegt (nur für Berechtigte sichtbar)
    'manager_names', case when p.type <> 'main' and v_manager then coalesce((
        select jsonb_agg(mp.name order by pm.created_at)
        from public.profile_managers pm
        join public.profiles mp on mp.account_id = pm.account_id and mp.type = 'main'
        where pm.profile_id = p.id), '[]'::jsonb) end
  );
end;
$$;

revoke all on function public.add_custom_wish(uuid, text, text, integer) from public, anon;
revoke all on function public.add_custom_owned(uuid, text) from public, anon;
revoke all on function public.create_wishlist(uuid, text, public.occasion, integer, date, uuid[]) from public, anon;
revoke all on function public.update_wishlist(uuid, text, public.occasion, integer, date, uuid[]) from public, anon;
revoke all on function public.get_wishlists(uuid) from public, anon;
revoke all on function public.get_wishlist_items(uuid, public.price_range, text, public.occasion) from public, anon;
revoke all on function public.get_owned_products(uuid) from public, anon;
revoke all on function public.set_follow(uuid, boolean) from public, anon;
grant execute on function public.add_custom_wish(uuid, text, text, integer) to authenticated;
grant execute on function public.add_custom_owned(uuid, text) to authenticated;
grant execute on function public.create_wishlist(uuid, text, public.occasion, integer, date, uuid[]) to authenticated;
grant execute on function public.update_wishlist(uuid, text, public.occasion, integer, date, uuid[]) to authenticated;
grant execute on function public.get_wishlists(uuid) to authenticated;
grant execute on function public.get_wishlist_items(uuid, public.price_range, text, public.occasion) to authenticated, anon;
grant execute on function public.get_owned_products(uuid) to authenticated;
grant execute on function public.set_follow(uuid, boolean) to authenticated;
