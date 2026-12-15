-- Meta-Test: Jede Tabelle in public hat RLS, anon hat keinen Tabellenzugriff,
-- und jede Tabelle hat mindestens eine Policy oder ist bewusst Backend-only.
begin;
create extension if not exists pgtap with schema extensions;
select plan(3);

select is(
  array(select tablename::text from pg_tables where schemaname = 'public' and not rowsecurity order by 1),
  '{}'::text[],
  'RLS ist auf jeder Tabelle in public aktiviert');

select is(
  array(
    select distinct table_name::text from information_schema.role_table_grants
    where table_schema = 'public' and grantee = 'anon' order by 1
  ),
  '{}'::text[],
  'anon hat auf keine Tabelle direkte Rechte');

select is(
  array(
    select t.tablename::text from pg_tables t
    where t.schemaname = 'public'
      and not exists (select 1 from pg_policies p where p.schemaname = 'public' and p.tablename = t.tablename)
      -- bewusst nur fürs Backend (Service-Rolle)
      and t.tablename not in ('moderation_events', 'product_link_requests', 'wishlist_views',
                              'offer_fetches', 'offer_refresh_requests', 'offer_clicks', 'stripe_events', 'push_outbox', 'media_cleanup',
                              'clicks', 'affiliate_transactions', 'creator_payouts', 'amazon_revenue', 'video_stats',
                              'affiliate_sync_log')
    order by 1
  ),
  '{}'::text[],
  'Jede Tabelle hat mindestens eine Policy (sonst wäre sie für die App unerreichbar)');

select * from finish();
rollback;
