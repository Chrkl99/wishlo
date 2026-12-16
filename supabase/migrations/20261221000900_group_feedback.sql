-- =============================================================================
-- Rückfrage "Hat es gefallen?" auch nach Geschenkgruppen
--
-- Nach der Auszahlung (das Geschenk wird gekauft) fragt Wishlo den
-- Beschenkten bzw. die Pfleger seines Profils, aber erst 2 Wochen nach
--   * dem Abschluss der Gruppe (Auszahlung) und
--   * dem Datum des Anlasses (Listendatum, sonst der nächste Geburtstag),
-- je nachdem, was später ist. Vorher ist die Rückfrage für den Beschenkten
-- unsichtbar: sonst wüsste er vorab, was er bekommt.
-- =============================================================================

alter table public.gift_feedback
  add column gift_group_id uuid unique references public.gift_groups (id) on delete cascade,
  add column due_at        timestamptz not null default now();

insert into public.app_settings (key, value)
values ('gift_feedback_delay_days', '14'::jsonb)
on conflict (key) do nothing;

-- Vor dem Fälligkeitstag sieht nur der Schenkende die Rückfrage
drop policy gift_feedback_select on public.gift_feedback;
create policy gift_feedback_select on public.gift_feedback
  for select to authenticated
  using (giver_profile_id = app.my_main_profile_id()
         or (due_at <= now() and app.is_profile_manager(recipient_profile_id)));

-- Datum des Anlasses einer Gruppe: Datum der Liste des Wunsches, sonst der
-- nächste Geburtstag ab Gruppenstart (nur wenn er in den nächsten 120 Tagen liegt)
create or replace function app.group_occasion_date(p_group_id uuid)
returns date
language sql
stable
security definer
set search_path = ''
as $$
  with g as (select * from public.gift_groups where id = p_group_id),
  bday as (
    select (make_date(y, p.birth_month, least(p.birth_day,
             extract(day from (make_date(y, p.birth_month, 1) + interval '1 month - 1 day'))::int))) as d
    from g
    join public.profiles p on p.id = g.recipient_profile_id
    cross join lateral (values (extract(year from g.created_at)::int),
                               (extract(year from g.created_at)::int + 1)) yrs(y)
    where p.birth_month is not null and p.birth_day is not null
  )
  select coalesce(
    (select wl.event_date from g
     join public.wishlist_items wi on wi.id = g.wishlist_item_id
     join public.wishlists wl on wl.id = wi.wishlist_id),
    (select min(b.d) from bday b, g
     where b.d >= g.created_at::date and b.d <= g.created_at::date + 120));
$$;

create or replace function app.group_feedback_due(p_group_id uuid)
returns timestamptz
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(coalesce(g.paid_out_at, now()),
                  coalesce(app.group_occasion_date(g.id)::timestamptz, '-infinity'))
         + make_interval(days => coalesce((select (value #>> '{}')::int from public.app_settings
                                           where key = 'gift_feedback_delay_days'), 14))
  from public.gift_groups g where g.id = p_group_id;
$$;

-- Nach der Auszahlung: Rückfrage anlegen (fällig später)
create or replace function app.group_feedback_on_payout()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.status in ('paid_out', 'completed') and new.product_id is not null
     and (tg_op = 'INSERT' or old.status not in ('paid_out', 'completed')) then
    insert into public.gift_feedback (giver_profile_id, recipient_profile_id, product_id, gift_group_id, due_at)
    values (new.organizer_profile_id, new.recipient_profile_id, new.product_id, new.id,
            app.group_feedback_due(new.id))
    on conflict (gift_group_id) do nothing;
  end if;
  return new;
end;
$$;

create trigger gift_groups_feedback after insert or update of status on public.gift_groups
  for each row execute function app.group_feedback_on_payout();

-- Liste: nur fällige; Gruppengeschenke als solche kenntlich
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
    'from_group', f.gift_group_id is not null,
    'created_at', f.created_at
  ) order by f.due_at desc), '[]'::jsonb)
  from public.gift_feedback f
  join public.products pr on pr.id = f.product_id
  join public.profiles r on r.id = f.recipient_profile_id
  left join public.profiles g on g.id = f.giver_profile_id and app.can_view_profile(g.id)
  where f.answered_at is null
    and f.due_at <= now()
    and app.is_profile_manager(r.id);
$$;

create or replace function public.answer_gift_feedback(p_id uuid, p_rating text, p_comment text default null)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  f public.gift_feedback;
  v_comment text := nullif(btrim(p_comment), '');
begin
  select * into f from public.gift_feedback where id = p_id and answered_at is null and due_at <= now();
  if not found or not app.is_profile_manager(f.recipient_profile_id) then
    raise exception 'feedback not found' using errcode = 'WL404';
  end if;
  -- Kinderprofile kommentieren nicht: nur Sterne
  if exists (select 1 from public.profiles where id = f.recipient_profile_id and type = 'child') then
    v_comment := null;
  end if;
  if p_rating is not null then
    insert into public.reactions (profile_id, product_id, type)
    values (f.recipient_profile_id, f.product_id, 'owned')
    on conflict do nothing;
    perform public.rate_owned(f.recipient_profile_id, f.product_id, p_rating, v_comment);
  end if;
  update public.gift_feedback
  set rating = app.normalize_satisfaction(p_rating), answered_at = now()
  where id = p_id;
end;
$$;

revoke all on function app.group_occasion_date(uuid) from public, anon, authenticated;
revoke all on function app.group_feedback_due(uuid) from public, anon, authenticated;
revoke all on function public.get_gift_feedback_requests() from public, anon;
grant execute on function public.get_gift_feedback_requests() to authenticated;
revoke all on function public.answer_gift_feedback(uuid, text, text) from public, anon;
grant execute on function public.answer_gift_feedback(uuid, text, text) to authenticated;
