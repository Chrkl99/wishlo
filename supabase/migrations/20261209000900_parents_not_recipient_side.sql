-- =============================================================================
-- 09 Eltern gehören nicht zur Empfängerseite
-- Empfängerseite ist nur noch der Inhaber eines HAUPTprofils (das Kind selbst hat
-- kein Login). Eltern/Manager eines Kinderprofils
--   * sehen Geschenkgruppen, Mitglieder und Zahlungen für ihr Kind (koordinieren),
--   * können selbst Gruppen für ihr Kind starten oder Mitglied werden,
--   * sehen Reservierungen auf Kinderlisten (Überraschungsmodus optional, Standard aus),
--   * können Einträge auf Kinderlisten selbst reservieren.
-- =============================================================================

-- Empfängerseite: nur der Inhaber des Hauptprofils, das beschenkt wird.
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
  );
$$;

-- Manager des beschenkten Kinderprofils (z. B. Eltern, zweites Elternteil)?
create or replace function app.is_child_recipient_manager(p_group_id uuid)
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
      and p.type = 'child'
      and app.is_profile_manager(p.id)
  );
$$;

create or replace function app.can_read_group(p_group_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select (app.is_group_member(p_group_id) or app.is_child_recipient_manager(p_group_id))
     and not app.is_recipient_side(p_group_id);
$$;

grant execute on function app.is_child_recipient_manager(uuid) to authenticated, anon, service_role;

-- Mitglied darf nur nicht der beschenkte Erwachsene selbst sein.
create or replace function app.check_group_member()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.profile_id is not null and exists (
    select 1
    from public.gift_groups g
    join public.profiles rp on rp.id = g.recipient_profile_id
    join public.profiles mp on mp.id = new.profile_id
    where g.id = new.group_id
      and rp.type = 'main'
      and rp.account_id = mp.account_id
  ) then
    raise exception 'the recipient cannot be a member of their own gift group'
      using errcode = 'check_violation';
  end if;
  return new;
end;
$$;

-- Eltern dürfen Gruppen für ihr Kind starten; niemand für sich selbst.
drop policy "start gift group" on public.gift_groups;
create policy "start gift group" on public.gift_groups
  for insert to authenticated with check (
    app.is_my_main_profile(organizer_profile_id)
    and recipient_profile_id is distinct from app.my_main_profile_id()
    and app.can_view_profile(recipient_profile_id)
  );

-- Reservieren: nur nicht auf der eigenen (Hauptprofil-)Liste; Eltern dürfen auf
-- der Kinderliste reservieren.
drop policy "reserve visible item" on public.reservations;
create policy "reserve visible item" on public.reservations
  for insert to authenticated with check (
    app.is_my_main_profile(reserved_by_profile_id)
    and app.can_read_reservation(wishlist_item_id)
    and not exists (
      select 1 from public.wishlist_items wi
      join public.wishlists w on w.id = wi.wishlist_id
      where wi.id = wishlist_item_id and app.is_my_main_profile(w.profile_id)
    )
  );

-- Kinderlisten: Eltern sehen Reservierungen standardmäßig (Überraschung optional an).
-- Hauptprofile bleiben per Trigger immer im Überraschungsmodus.
alter table public.wishlists alter column surprise_mode set default false;
update public.wishlists w set surprise_mode = false
from public.profiles p where p.id = w.profile_id and p.type = 'child';
