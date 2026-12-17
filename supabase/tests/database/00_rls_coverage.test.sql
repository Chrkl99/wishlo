-- Meta-Test: Jede Tabelle in public hat RLS, anon hat keinen Tabellenzugriff,
-- und jede Tabelle hat mindestens eine Policy oder ist bewusst Backend-only.
begin;
create extension if not exists pgtap with schema extensions;
select plan(7);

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
                              'affiliate_sync_log', 'report_events')
    order by 1
  ),
  '{}'::text[],
  'Jede Tabelle hat mindestens eine Policy (sonst wäre sie für die App unerreichbar)');

select is(
  array(
    select distinct table_name::text from information_schema.role_table_grants
    where table_schema = 'public' and grantee in ('anon', 'authenticated')
      and privilege_type in ('TRUNCATE', 'TRIGGER', 'REFERENCES')
    order by 1
  ),
  '{}'::text[],
  'App-Rollen haben kein TRUNCATE/TRIGGER/REFERENCES (TRUNCATE würde RLS umgehen)');

select is(
  array(
    select g.table_name || ':' || g.privilege_type
    from information_schema.role_table_grants g
    where g.table_schema = 'public' and g.grantee = 'authenticated'
      and g.privilege_type in ('INSERT', 'UPDATE', 'DELETE')
      and not exists (
        select 1 from pg_policies p
        where p.schemaname = 'public' and p.tablename = g.table_name
          and (p.cmd = 'ALL' or p.cmd = g.privilege_type))
    order by 1
  ),
  '{}'::text[],
  'Schreibrechte nur, wo eine Policy das Schreiben regelt');

select is(
  array(
    select p.proname::text from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and has_function_privilege('anon', p.oid, 'execute')
    order by 1
  ),
  array['get_group_invite', 'get_shared_wishlist', 'get_wishlist_items', 'join_gift_group_as_guest',
        'prepare_guest_payment'],
  'Ohne Anmeldung nur Teilen-Links und Gastzugang');

select is(
  array(
    select p.proname::text from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.prosecdef and has_function_privilege('public', p.oid, 'execute')
    order by 1
  ),
  '{}'::text[],
  'Keine Backend-Funktion (security definer) ist für PUBLIC freigegeben');

select * from finish();
rollback;
