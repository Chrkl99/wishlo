-- =============================================================================
-- 07 Chat, Moderation, Konfiguration
-- =============================================================================

create table public.conversations (
  id           uuid primary key default gen_random_uuid(),
  type         public.conversation_type not null,
  gift_group_id uuid unique references public.gift_groups (id) on delete cascade,
  title        text check (char_length(title) <= 80),
  created_by   uuid references public.profiles (id) on delete set null,
  created_at   timestamptz not null default now(),
  constraint gift_group_conversation check ((type = 'gift_group') = (gift_group_id is not null))
);

create table public.conversation_members (
  conversation_id uuid not null references public.conversations (id) on delete cascade,
  profile_id      uuid not null references public.profiles (id) on delete cascade,
  muted_until     timestamptz,
  last_read_at    timestamptz,   -- Lesebestätigung
  joined_at       timestamptz not null default now(),
  primary key (conversation_id, profile_id)
);
create index conversation_members_profile_idx on public.conversation_members (profile_id);
create trigger conversation_members_main before insert or update on public.conversation_members
  for each row execute function app.require_main_profile('profile_id');

create table public.messages (
  id                uuid primary key default gen_random_uuid(),
  conversation_id   uuid not null references public.conversations (id) on delete cascade,
  sender_profile_id uuid references public.profiles (id) on delete set null,
  type              public.message_type not null default 'text',
  body              text check (char_length(body) <= 4000),
  media_url         text,
  shared_video_id   uuid references public.videos (id) on delete set null,
  shared_product_id uuid references public.products (id) on delete set null,
  created_at        timestamptz not null default now(),
  deleted_at        timestamptz
);
create index messages_conversation_idx on public.messages (conversation_id, created_at);
create trigger messages_main before insert on public.messages
  for each row execute function app.require_main_profile('sender_profile_id');

-- Löschen für alle nur innerhalb 1 Stunde und nur als "deleted_at setzen".
create or replace function app.guard_message_update()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if app.is_client_call() then
    if old.deleted_at is not null
       or new.deleted_at is null
       or old.created_at < now() - interval '1 hour'
       or new.body is distinct from old.body
       or new.media_url is distinct from old.media_url
       or new.conversation_id <> old.conversation_id
       or new.sender_profile_id is distinct from old.sender_profile_id
       or new.type <> old.type then
      raise exception 'messages can only be deleted for everyone within 1 hour'
        using errcode = 'insufficient_privilege';
    end if;
  end if;
  return new;
end;
$$;
create trigger messages_guard before update on public.messages
  for each row execute function app.guard_message_update();

create table public.reports (
  id                   uuid primary key default gen_random_uuid(),
  reporter_profile_id  uuid not null references public.profiles (id) on delete cascade,
  target_type          public.report_target not null,
  target_id            uuid not null,
  reason               text not null check (char_length(reason) between 1 and 1000),
  status               public.report_status not null default 'open',
  created_at           timestamptz not null default now()
);
create index reports_open_idx on public.reports (status, created_at) where status in ('open', 'in_review');
create trigger reports_main before insert on public.reports
  for each row execute function app.require_main_profile('reporter_profile_id');

-- ---------------------------------------------------------------------------
-- Konfiguration (Werte nicht im Code)
-- ---------------------------------------------------------------------------

-- Servicegebühr = Stripe-Gebühr der Zahlungsart: percent_bp (Basispunkte,
-- 150 = 1,50 %) + fixed_cents. PayPal ist bis zur Stripe-Freigabe deaktiviert.
create table public.payment_fee_config (
  currency    char(3) not null,
  method      public.payment_method not null,
  percent_bp  integer not null check (percent_bp >= 0),
  fixed_cents integer not null check (fixed_cents >= 0),
  enabled     boolean not null default true,
  updated_at  timestamptz not null default now(),
  primary key (currency, method)
);

-- Stripe-Connect-Auszahlungskosten an den Organisator.
create table public.payout_fee_config (
  currency                   char(3) primary key,
  active_account_month_cents integer not null check (active_account_month_cents >= 0),
  percent_bp                 integer not null check (percent_bp >= 0),
  fixed_cents                integer not null check (fixed_cents >= 0),
  updated_at                 timestamptz not null default now()
);

-- Allgemeine Schlüssel/Wert-Einstellungen (z. B. Cache-Dauer der Preise).
create table public.app_settings (
  key        text primary key,
  value      jsonb not null,
  updated_at timestamptz not null default now()
);

-- Startwerte (Stripe EU-Standardpreise, vor Livegang prüfen)
insert into public.country_config (country, currency, default_locale) values
  ('DE', 'EUR', 'de'),
  ('AT', 'EUR', 'de'),
  ('US', 'USD', 'en');
update public.country_config set enabled = false where country = 'US';

insert into public.payment_fee_config (currency, method, percent_bp, fixed_cents, enabled) values
  ('EUR', 'card',       150, 25, true),
  ('EUR', 'apple_pay',  150, 25, true),
  ('EUR', 'google_pay', 150, 25, true),
  ('EUR', 'sepa_debit',   0, 35, true),
  ('EUR', 'paypal',     299, 35, false);

insert into public.payout_fee_config (currency, active_account_month_cents, percent_bp, fixed_cents) values
  ('EUR', 200, 25, 10);

insert into public.app_settings (key, value) values
  ('offers_cache_ttl_hours', '6'::jsonb),
  ('message_delete_window_minutes', '60'::jsonb),
  ('gift_group_reminder_days', '[2, 1]'::jsonb);

insert into public.categories (slug, sort_order) values
  ('tech', 10), ('home', 20), ('kitchen', 30), ('fashion', 40), ('beauty', 50),
  ('sports', 60), ('outdoor', 70), ('books', 80), ('games', 90), ('toys', 100),
  ('music', 110), ('travel', 120), ('food_drink', 130), ('diy', 140), ('pets', 150),
  ('experiences', 160);
