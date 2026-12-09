-- =============================================================================
-- 03 Soziales: Freundschaften (gegenseitig), Folgen (einseitig), Blockieren
-- Nur Hauptprofile – Kinderprofile haben keine sozialen Beziehungen.
-- =============================================================================

-- profile_a = anfragendes Profil, profile_b = angefragtes Profil
create table public.friendships (
  profile_a  uuid not null references public.profiles (id) on delete cascade,
  profile_b  uuid not null references public.profiles (id) on delete cascade,
  status     public.friendship_status not null default 'pending',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (profile_a, profile_b),
  constraint friendship_not_self check (profile_a <> profile_b)
);
-- Ein Paar nur einmal, egal in welcher Richtung
create unique index friendships_pair_unique
  on public.friendships (least(profile_a, profile_b), greatest(profile_a, profile_b));
create index friendships_b_idx on public.friendships (profile_b);

create trigger friendships_updated_at before update on public.friendships
  for each row execute function app.set_updated_at();
create trigger friendships_main_a before insert or update on public.friendships
  for each row execute function app.require_main_profile('profile_a');
create trigger friendships_main_b before insert or update on public.friendships
  for each row execute function app.require_main_profile('profile_b');

-- Statuswechsel aus der App: nur der Angefragte darf annehmen, Paar ist fix.
create or replace function app.guard_friendship_update()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.profile_a <> old.profile_a or new.profile_b <> old.profile_b then
    raise exception 'friendship pair cannot be changed' using errcode = 'check_violation';
  end if;
  if app.is_client_call()
     and old.status = 'pending' and new.status = 'accepted'
     and not app.is_my_main_profile(old.profile_b) then
    raise exception 'only the addressee can accept a friend request' using errcode = 'insufficient_privilege';
  end if;
  return new;
end;
$$;

create trigger friendships_guard before update on public.friendships
  for each row execute function app.guard_friendship_update();

create table public.follows (
  follower_id uuid not null references public.profiles (id) on delete cascade,
  creator_id  uuid not null references public.profiles (id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (follower_id, creator_id),
  constraint follow_not_self check (follower_id <> creator_id)
);
create index follows_creator_idx on public.follows (creator_id);
create trigger follows_main_follower before insert on public.follows
  for each row execute function app.require_main_profile('follower_id');
create trigger follows_main_creator before insert on public.follows
  for each row execute function app.require_main_profile('creator_id');

create table public.blocks (
  blocker_id uuid not null references public.profiles (id) on delete cascade,
  blocked_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  constraint block_not_self check (blocker_id <> blocked_id)
);
create trigger blocks_main_blocker before insert on public.blocks
  for each row execute function app.require_main_profile('blocker_id');
