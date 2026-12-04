-- Read-only readiness evidence. Run against the explicitly selected staging
-- project before applying farm migrations; never reset a project to make these pass.
select current_database() as database_name,
       to_regclass('public.mobile_firebase_profiles') as trusted_profile_table,
       to_regclass('public.farmer_workspaces') as workspaces,
       to_regclass('public.farm_fields') as fields,
       to_regclass('public.irrigation_routines') as routines,
       to_regclass('public.irrigation_events') as events;

select n.nspname as schema_name, p.proname as function_name,
       pg_get_function_identity_arguments(p.oid) as arguments,
       p.prosecdef as security_definer,
       p.proconfig as function_settings
from pg_proc p join pg_namespace n on n.oid=p.pronamespace
where n.nspname='public' and p.proname in
  ('require_farmer_workspace_owner','save_farmer_workspace',
   'apply_farmer_workspace','read_farmer_workspace');

select schemaname, tablename, policyname, roles, cmd, qual, with_check
from pg_policies where schemaname='public' and tablename in
  ('mobile_firebase_profiles','farmer_workspaces','farm_fields',
   'irrigation_routines','irrigation_events');

select table_name, grantee, privilege_type
from information_schema.table_privileges
where table_schema='public' and grantee in ('anon','authenticated')
and table_name in ('farmer_workspaces','farm_fields','irrigation_routines','irrigation_events');
