-- =============================================================================
-- 01 Grundlagen: Extensions, interne Schemas, Enums, generische Trigger
-- =============================================================================

create extension if not exists pgcrypto with schema extensions;
create extension if not exists citext with schema extensions;

-- Internes Schema für Hilfsfunktionen (RLS). Wird NICHT über die API exponiert.
create schema if not exists app;
grant usage on schema app to anon, authenticated, service_role;

-- ---------------------------------------------------------------------------
-- Enums
-- ---------------------------------------------------------------------------
create type public.profile_type as enum ('main', 'child');
create type public.profile_visibility as enum ('public', 'friends', 'link');
create type public.manager_role as enum ('owner', 'co_parent');
create type public.age_group as enum ('age_0_2', 'age_3_5', 'age_6_9', 'age_10_13', 'age_14_17');
create type public.friendship_status as enum ('pending', 'accepted', 'blocked');
create type public.occasion as enum ('any', 'birthday', 'christmas', 'easter', 'communion', 'wedding', 'other');
create type public.price_range as enum ('lt_25', 'r25_50', 'r50_100', 'r100_250', 'gte_250');
create type public.video_status as enum ('processing', 'review', 'live', 'removed');
create type public.reaction_type as enum ('like', 'owned', 'not_interested');
create type public.comment_status as enum ('visible', 'hidden', 'removed');
create type public.wishlist_kind as enum ('default', 'custom');
create type public.gift_group_status as enum ('open', 'funded', 'paid_out', 'completed', 'refunded', 'cancelled');
create type public.split_mode as enum ('equal', 'custom');
create type public.group_role as enum ('organizer', 'member');
create type public.payment_method as enum ('card', 'apple_pay', 'google_pay', 'sepa_debit', 'paypal');
create type public.payment_status as enum ('pending', 'succeeded', 'failed', 'refunded');
create type public.conversation_type as enum ('direct', 'group', 'gift_group');
create type public.message_type as enum ('text', 'image', 'video', 'shared_video', 'shared_product', 'poll');
create type public.report_target as enum ('video', 'comment', 'message', 'profile');
create type public.report_status as enum ('open', 'in_review', 'resolved', 'rejected');

-- ---------------------------------------------------------------------------
-- Generische Trigger-Funktionen
-- ---------------------------------------------------------------------------
create or replace function app.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

-- true, wenn der aktuelle Aufruf von einem App-Client (anon/authenticated) kommt,
-- nicht von service_role / postgres (Edge Functions, Migrationen, Seeds).
-- Achtung: innerhalb von security-definer-Funktionen ist current_user der
-- Eigentümer. Trigger, die das hier nutzen, dürfen daher NICHT security definer
-- sein. Vertrauenswürdige RPCs (security definer) gelten so korrekt als Backend.
create or replace function app.is_client_call()
returns boolean
language sql
stable
set search_path = ''
as $$
  select current_user in ('anon', 'authenticated');
$$;
