-- =============================================================================
-- Verschenkt -> Rückmeldung "Hat es gefallen?" -> fließt in Empfehlungen ein
--
-- Wer eine Idee verschenkt hat, markiert sie als verschenkt. Dann fragt Wishlo
-- nach, ob es gefallen hat:
--   * Beschenkter mit App: er selbst (Karte in seinem Profil).
--   * Profil ohne App: seine Pfleger (z. B. Anna für Mama).
-- Die Antwort landet als "Hab ich schon" mit Sternen beim Beschenkten und
-- zählt anonym für andere: in "Besitzer sind zufrieden" und beim Steckbrief
-- ("Leuten wie Mama hat es gefallen / nicht gefallen").
-- =============================================================================

create table public.gift_feedback (
  id                   uuid primary key default gen_random_uuid(),
  giver_profile_id     uuid references public.profiles (id) on delete set null,
  recipient_profile_id uuid not null references public.profiles (id) on delete cascade,
  product_id           uuid not null references public.products (id) on delete cascade,
  created_at           timestamptz not null default now(),
  rating               text check (rating in ('1', '2', '3', '4', '5')),
  answered_at          timestamptz
);
create index gift_feedback_recipient_idx on public.gift_feedback (recipient_profile_id) where answered_at is null;

alter table public.gift_feedback enable row level security;
create policy gift_feedback_select on public.gift_feedback
  for select to authenticated
  using (giver_profile_id = app.my_main_profile_id() or app.is_profile_manager(recipient_profile_id));
revoke insert, update, delete on public.gift_feedback from authenticated;

-- Idee als verschenkt markieren: Idee verschwindet, Rückmeldung wird angefragt
create or replace function public.mark_gift_given(p_earmark_id uuid)
returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  e    public.earmarks;
  v_id uuid;
begin
  select * into e from public.earmarks
  where id = p_earmark_id and profile_id = app.my_main_profile_id();
  if not found or e.for_profile_id is null or not app.can_view_profile(e.for_profile_id) then
    raise exception 'earmark not found' using errcode = 'WL404';
  end if;

  insert into public.gift_feedback (giver_profile_id, recipient_profile_id, product_id)
  values (e.profile_id, e.for_profile_id, e.product_id)
  returning id into v_id;

  -- Profil ohne App: steht ab jetzt unter "Hat Mama schon"
  if exists (select 1 from public.profiles where id = e.for_profile_id and type = 'contact') then
    insert into public.reactions (profile_id, product_id, type)
    values (e.for_profile_id, e.product_id, 'owned')
    on conflict do nothing;
  end if;

  delete from public.earmarks where id = e.id;
  return v_id;
end;
$$;

-- Offene Rückfragen für mich: eigene Geschenke und die meiner Profile ohne App
create or replace function public.get_gift_feedback_requests()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', f.id,
    'product_id', pr.id,
    'product_title', pr.title,
    'product_image_url', pr.image_url,
    'recipient_profile_id', r.id,
    'recipient_name', r.name,
    'is_me', r.id = app.my_main_profile_id(),
    'giver_name', g.name,
    'created_at', f.created_at
  ) order by f.created_at desc), '[]'::jsonb)
  from public.gift_feedback f
  join public.products pr on pr.id = f.product_id
  join public.profiles r on r.id = f.recipient_profile_id
  left join public.profiles g on g.id = f.giver_profile_id and app.can_view_profile(g.id)
  where f.answered_at is null
    and r.type in ('main', 'contact')
    and app.is_profile_manager(r.id);
$$;

-- Antworten: Sterne (1–5) und optional ein Satz. p_rating null = "nicht bekommen / weg damit"
create or replace function public.answer_gift_feedback(p_id uuid, p_rating text, p_comment text default null)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  f public.gift_feedback;
begin
  select * into f from public.gift_feedback where id = p_id and answered_at is null;
  if not found or not app.is_profile_manager(f.recipient_profile_id) then
    raise exception 'feedback not found' using errcode = 'WL404';
  end if;
  if p_rating is not null then
    insert into public.reactions (profile_id, product_id, type)
    values (f.recipient_profile_id, f.product_id, 'owned')
    on conflict do nothing;
    perform public.rate_owned(f.recipient_profile_id, f.product_id, p_rating, nullif(btrim(p_comment), ''));
  end if;
  update public.gift_feedback
  set rating = app.normalize_satisfaction(p_rating), answered_at = now()
  where id = p_id;
end;
$$;

-- ---------------------------------------------------------------------------
-- Steckbrief-Abgleich mit Erfahrungen: auch Profile ohne App zählen als
-- "Leute wie Mama"; was ihnen gefallen hat, zählt wie ein Wunsch, was nicht
-- gefallen hat, spricht dagegen.
-- ---------------------------------------------------------------------------
create or replace function app.trait_peers(p_target uuid)
returns table (profile_id uuid, shared int)
language sql
stable
security definer
set search_path = ''
as $$
  select pt.profile_id, count(*)::int
  from public.profile_traits pt
  join public.profile_traits mine on mine.trait = pt.trait and mine.profile_id = p_target
  join public.profiles p on p.id = pt.profile_id
  where pt.profile_id <> p_target and p.type in ('main', 'contact') and p.deleted_at is null
    and (select count(*) from public.profile_traits x where x.profile_id = p_target)
        >= app.trait_cfg('min_traits', 3)
  group by pt.profile_id
  having count(*) >= app.trait_cfg('min_shared', 3);
$$;

-- Signal einer ähnlichen Person zu einem Produkt: +1 Wunsch/gefallen, -1 nicht gefallen
create or replace function app.trait_signals(p_target uuid)
returns table (product_id uuid, profile_id uuid, shared int, signal int)
language sql
stable
security definer
set search_path = ''
as $$
  select distinct on (r.product_id, r.profile_id) r.product_id, r.profile_id, pe.shared,
    case when r.type = 'owned' and r.satisfaction in ('1', '2') then -1 else 1 end
  from public.reactions r
  join app.trait_peers(p_target) pe on pe.profile_id = r.profile_id
  where r.type = 'wish' or (r.type = 'owned' and r.satisfaction in ('1', '2', '4', '5'))
  -- eigene Erfahrung schlägt Wunsch
  order by r.product_id, r.profile_id, case r.type when 'owned' then 0 else 1 end;
$$;

create or replace function app.trait_suggestions(p_target uuid, p_limit int default 10)
returns table (product_id uuid, score int, reason jsonb)
language sql
stable
security definer
set search_path = ''
as $$
  with agg as (
    select s.product_id,
           count(*) filter (where s.signal > 0)::int as happy,
           count(*) filter (where s.signal < 0)::int as unhappy,
           sum(s.shared * s.signal)::int as score
    from app.trait_signals(p_target) s
    join public.products pr on pr.id = s.product_id and pr.custom_profile_id is null
    where exists (select 1 from public.videos v
                  where v.product_id = s.product_id and v.status = 'live' and not v.is_ad)
      and not exists (select 1 from public.reactions o
                      where o.profile_id = p_target and o.product_id = s.product_id
                        and o.type in ('wish', 'owned', 'not_interested'))
      and not exists (select 1 from public.wishlist_items wi
                      join public.wishlists wl on wl.id = wi.wishlist_id
                      where wl.profile_id = p_target and wi.product_id = s.product_id)
    group by s.product_id
  )
  select a.product_id, a.score, jsonb_build_object('code', 'similar_people', 'count', a.happy)
  from agg a
  where a.happy >= app.trait_cfg('min_peers', 2) and a.happy > a.unhappy
  order by a.score desc, a.happy desc, a.product_id
  limit least(greatest(coalesce(p_limit, 10), 1), 50);
$$;

create or replace function public.get_gift_fit(p_product_id uuid, p_for_profile_id uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  t         public.profiles;
  v_traits  int;
  v_happy   int;
  v_unhappy int;
  v_min     int := app.trait_cfg('min_peers', 2);
  reasons   jsonb := '[]'::jsonb;
begin
  if app.my_main_profile_id() is null
     or p_for_profile_id = app.my_main_profile_id()
     or not app.can_view_profile(p_for_profile_id) then
    raise exception 'profile not found' using errcode = 'WL404';
  end if;
  select * into t from public.profiles where id = p_for_profile_id;
  if t.type <> 'contact' then
    return app.gift_fit_from_likes(p_product_id, p_for_profile_id);
  end if;
  if not exists (select 1 from public.products where id = p_product_id) then
    raise exception 'product not found' using errcode = 'WL404';
  end if;

  if exists (select 1 from public.reactions r
             where r.profile_id = t.id and r.product_id = p_product_id and r.type = 'owned') then
    return jsonb_build_object('verdict', 'owned', 'name', t.name, 'reasons', '[]'::jsonb);
  end if;
  if exists (select 1 from public.wishlist_items wi
             join public.wishlists w on w.id = wi.wishlist_id
             where w.profile_id = t.id and wi.product_id = p_product_id
               and app.can_view_wishlist(w.id)) then
    return jsonb_build_object('verdict', 'wished', 'name', t.name, 'reasons', '[]'::jsonb);
  end if;

  select count(*) into v_traits from public.profile_traits where profile_id = t.id;
  if v_traits < app.trait_cfg('min_traits', 3) then
    return jsonb_build_object('verdict', 'needs_traits', 'name', t.name, 'reasons', '[]'::jsonb);
  end if;

  select count(*) filter (where signal > 0), count(*) filter (where signal < 0)
  into v_happy, v_unhappy
  from app.trait_signals(t.id) where product_id = p_product_id;

  -- anonym: erst ab v_min Personen je Richtung
  if v_happy >= v_min then
    reasons := reasons || jsonb_build_object('code', 'similar_people', 'count', v_happy);
  end if;
  if v_unhappy >= v_min then
    reasons := reasons || jsonb_build_object('code', 'similar_people_unhappy', 'count', v_unhappy);
  end if;

  return jsonb_build_object(
    'verdict', case
      when v_unhappy >= v_min and v_unhappy >= v_happy then 'unlikely'
      when v_happy >= v_min and v_unhappy > 0 then 'maybe'
      when v_happy >= v_min then 'good'
      else 'no_match' end,
    'name', t.name,
    'reasons', reasons);
end;
$$;

revoke all on function app.trait_signals(uuid) from public, anon, authenticated;
revoke all on function app.trait_peers(uuid) from public, anon, authenticated;
revoke all on function app.trait_suggestions(uuid, int) from public, anon, authenticated;
revoke all on function public.get_gift_fit(uuid, uuid) from public, anon;
grant execute on function public.get_gift_fit(uuid, uuid) to authenticated;
revoke all on function public.mark_gift_given(uuid) from public, anon;
grant execute on function public.mark_gift_given(uuid) to authenticated;
revoke all on function public.get_gift_feedback_requests() from public, anon;
grant execute on function public.get_gift_feedback_requests() to authenticated;
revoke all on function public.answer_gift_feedback(uuid, text, text) from public, anon;
grant execute on function public.answer_gift_feedback(uuid, text, text) to authenticated;
