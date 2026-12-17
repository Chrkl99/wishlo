-- =============================================================================
-- Woher kommt ein Wunsch? (Profile ohne App)
--
-- Bei Wünschen, die Pfleger für jemanden ohne App eintragen, steht dabei,
-- woher man ihn kennt: "Mama hat es Anna gesagt", "Sybille hat es Anna
-- gesagt" oder "Anna hat es mitbekommen". Sichtbar nur für die Pfleger.
-- =============================================================================

alter table public.wishlist_items
  add column added_by_profile_id uuid references public.profiles (id) on delete set null,
  add column source      text check (source in ('said', 'noticed', 'other')),
  add column source_name text check (char_length(btrim(source_name)) between 1 and 60),
  add constraint source_other_has_name check (source is distinct from 'other' or source_name is not null);

-- Wer hat ihn eingetragen? (automatisch)
create or replace function app.wish_added_by()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.added_by_profile_id is null then
    new.added_by_profile_id := app.my_main_profile_id();
  end if;
  return new;
end;
$$;
create trigger wishlist_items_added_by before insert on public.wishlist_items
  for each row execute function app.wish_added_by();

-- Herkunft setzen oder ändern (nur Pfleger)
create or replace function public.set_wish_source(p_item_id uuid, p_source text, p_name text default null)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_profile uuid;
  v_name    text := nullif(btrim(p_name), '');
begin
  select wl.profile_id into v_profile
  from public.wishlist_items wi join public.wishlists wl on wl.id = wi.wishlist_id
  where wi.id = p_item_id;
  if v_profile is null or not app.is_profile_manager(v_profile) then
    raise exception 'wish not found' using errcode = 'WL404';
  end if;
  if p_source is null or p_source not in ('said', 'noticed', 'other') then
    raise exception 'unknown source' using errcode = '22023', hint = 'source';
  end if;
  if p_source = 'other' and v_name is null then
    raise exception 'name required' using errcode = '22023', hint = 'source_name';
  end if;
  if char_length(v_name) > 60 then
    raise exception 'name too long' using errcode = '22023', hint = 'source_name';
  end if;
  update public.wishlist_items
  set source = p_source, source_name = case when p_source = 'other' then v_name end
  where id = p_item_id;
end;
$$;

revoke all on function public.set_wish_source(uuid, text, text) from public, anon;
grant execute on function public.set_wish_source(uuid, text, text) to authenticated;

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
  is_custom        boolean,
  source           text,
  source_name      text,
  added_by_name    text,
  added_by_me      boolean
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
         pr.custom_profile_id is not null,
         -- Woher der Wunsch kommt: nur für die Pfleger (nie über Teilen-Links)
         case when v_manager then wi.source end,
         case when v_manager then wi.source_name end,
         case when v_manager then ab.name end,
         v_manager and wi.added_by_profile_id = v_me
  from public.wishlist_items wi
  join public.products pr on pr.id = wi.product_id
  left join public.product_best_prices bp on bp.product_id = pr.id and bp.country = 'DE'
  left join public.reservations r on r.wishlist_item_id = wi.id
  left join public.gift_groups g on g.id = r.gift_group_id
  left join public.profiles ab on ab.id = wi.added_by_profile_id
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

revoke all on function public.get_wishlist_items(uuid, public.price_range, text, public.occasion) from public, anon;
grant execute on function public.get_wishlist_items(uuid, public.price_range, text, public.occasion) to authenticated, anon;
