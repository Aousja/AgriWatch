-- Use supabase db query --read-only. Returns catalog metadata and counts only.
with targets as (
  select c.oid, c.relname, n.nspname, c.relrowsecurity from pg_class c
  join pg_namespace n on n.oid=c.relnamespace
  where c.relkind in ('r','p','v') and (
    (n.nspname='public' and c.relname ~ '(complaint|report|profile|registration|request|admin|role|farm|irrigation|district|^aw_)')
    or (n.nspname='auth' and c.relname in ('users','identities','sso_providers'))
    or (n.nspname='supabase_migrations' and c.relname='schema_migrations'))
)
select
 (select jsonb_agg(to_jsonb(x)) from (select t.nspname,t.relname,t.relrowsecurity,
   (select jsonb_object_agg(a.attname,format_type(a.atttypid,a.atttypmod)) from pg_attribute a
    where a.attrelid=t.oid and a.attnum>0 and not a.attisdropped) as columns,
   (select jsonb_agg(pg_get_constraintdef(k.oid)) from pg_constraint k where k.conrelid=t.oid) as constraints
   from targets t) x) as relations,
 (select jsonb_agg(to_jsonb(p)) from pg_policies p join targets t on t.nspname=p.schemaname and t.relname=p.tablename) as policies,
 (select jsonb_agg(to_jsonb(g)) from information_schema.column_privileges g
   join targets t on t.nspname=g.table_schema and t.relname=g.table_name
   where g.grantee in ('anon','authenticated','PUBLIC')) as column_grants,
 (select jsonb_agg(jsonb_build_object('name',p.proname,'signature',pg_get_function_identity_arguments(p.oid),
   'security_definer',p.prosecdef,'settings',p.proconfig,'acl',p.proacl))
   from pg_proc p join pg_namespace n on n.oid=p.pronamespace
   where n.nspname='public' and p.proname ~ '(complaint|report|profile|request|admin|farm|irrigation|^aw_)') as functions,
 (select count(*) from auth.users) as auth_users,
 (select jsonb_object_agg(provider,n) from (select provider,count(*) n from auth.identities group by provider) i) as identity_counts;
