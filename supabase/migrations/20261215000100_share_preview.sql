-- =============================================================================
-- Geteilte Listen: Vorschau im Web, Details nur mit Konto (Entscheidung nach M6)
-- - Ohne Anmeldung (Web-Ansicht): Name, Anlass und Wünsche mit Bild und Titel.
--   Keine Preise, Notizen, Budgets, Reservierungen oder Shop-Links.
-- - Mit Konto (App, über den Link): alles, inkl. Reservieren mit dem eigenen Profil.
-- - Reservieren ohne Konto entfällt für alle Listen. Bestehende Gast-Reservierungen
--   bleiben gültig und werden weiter mit Namen angezeigt.
-- =============================================================================

drop function if exists public.reserve_shared_item(text, uuid, text, text);
drop function if exists public.cancel_shared_reservation(text, uuid, text);
delete from public.app_settings where key = 'guest_reservations_per_hour';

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
  v_me      uuid := app.my_main_profile_id();
  v_full    boolean := auth.uid() is not null and v_me is not null;
  v_manager boolean;
  -- Inhaber eines Hauptprofils sieht auch über den eigenen Link keinen Status
  v_hide    boolean;
begin
  if v_list.id is null then
    return null;
  end if;
  select * into v_profile from public.profiles where id = v_list.profile_id;
  v_manager := v_full and app.is_profile_manager(v_profile.id);
  v_hide := not v_full or (v_list.surprise_mode and v_manager);
  perform app.record_wishlist_view(v_profile.id);

  return jsonb_build_object(
    'preview', not v_full,
    'can_reserve', v_full and not v_manager,
    'wishlist', jsonb_build_object(
      'id', v_list.id,
      'title', v_list.title,
      'kind', v_list.kind,
      'occasion', v_list.occasion,
      'budget_cents', case when v_full then v_list.budget_cents end,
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
      select jsonb_agg(
        jsonb_build_object(
          'id', wi.id,
          'product', jsonb_build_object(
            'id', pr.id, 'title', pr.title, 'brand', pr.brand, 'image_url', pr.image_url,
            'category_slug', pr.category_slug
          )
        )
        || case when not v_full then '{}'::jsonb else jsonb_build_object(
          'created_at', wi.created_at,
          'priority', wi.priority,
          'note', wi.note,
          'occasion', wi.occasion,
          'price_from_cents', best.total_cents,
          'currency', coalesce(best.currency, 'EUR'),
          'best_offer', case when best.id is null then null else jsonb_build_object(
            'id', best.id, 'merchant', best.merchant, 'total_cents', best.total_cents) end,
          'status', case
            when v_hide then null
            when r.id is null then 'free'
            when r.reserved_by_profile_id = v_me then 'reserved_by_me'
            else 'reserved' end,
          'reserved_by_name', case when v_hide or r.id is null then null else app.reserver_name(r) end
        ) end
        order by wi.sort_order, wi.created_at desc)
      from public.wishlist_items wi
      join public.products pr on pr.id = wi.product_id
      left join lateral (
        select o.id, o.merchant, o.currency::text as currency, o.price_cents + o.shipping_cents as total_cents
        from public.offers o
        where o.product_id = pr.id and o.country = 'DE'
        order by o.price_cents + o.shipping_cents, o.merchant
        limit 1
      ) best on true
      left join public.reservations r on r.wishlist_item_id = wi.id
      where wi.wishlist_id = v_list.id and wi.hidden = false
    ), '[]'::jsonb)
  );
end;
$$;

-- Reservieren über den Link, mit eigenem Konto (Hauptprofil). Wer den Link hat,
-- muss nicht befreundet sein.
create or replace function public.reserve_shared_list_item(p_token text, p_item_id uuid)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_me   uuid := app.my_main_profile_id();
  v_list public.wishlists := app.shared_list(p_token);
begin
  if v_me is null then
    raise exception 'not allowed' using errcode = 'insufficient_privilege';
  end if;
  if v_list.id is null or not exists (
    select 1 from public.wishlist_items wi
    where wi.id = p_item_id and wi.wishlist_id = v_list.id and not wi.hidden
  ) then
    raise exception 'item not found' using errcode = 'WL404';
  end if;
  if app.is_profile_manager(v_list.profile_id) then
    -- eigene Liste oder die des eigenen Kindes: Eltern reservieren nicht per Link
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

revoke execute on function public.reserve_shared_list_item(text, uuid) from public, anon;
grant execute on function public.reserve_shared_list_item(text, uuid) to authenticated;
grant execute on function public.get_shared_wishlist(text) to anon, authenticated;
