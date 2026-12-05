-- An empty result means the expected Project A baseline is present.
-- The assembler embeds this same query in the transaction's hard guard.
with required_columns(table_name,column_name,data_type) as (
  values
    ('mobile_firebase_profiles','firebase_uid','text'),
    ('mobile_firebase_profiles','role','text'),
    ('farmer_fields','user_id','uuid'),
    ('access_requests','id','uuid'),
    ('access_requests','firebase_uid','text'),
    ('access_requests','status','text'),
    ('complaints','id','uuid'),
    ('complaints','ref','text'),
    ('complaints','status','text'),
    ('complaints','firebase_uid','text'),
    ('complaints','user_id','uuid'),
    ('complaints','reporter_name','text'),
    ('complaints','reporter_role','text'),
    ('complaints','district','text'),
    ('complaints','category','text'),
    ('complaints','description','text'),
    ('complaints','created_at','timestamp with time zone')
)
select 'Missing or incompatible column: ' || v.table_name || '.' || v.column_name as failure
from required_columns v
where not exists (
  select 1 from information_schema.columns c where c.table_schema='public'
    and c.table_name=v.table_name and c.column_name=v.column_name and c.data_type=v.data_type
)
union all
select 'Missing ownership RLS: ' || v.name
from (values ('complaints'),('access_requests'),('mobile_firebase_profiles'),('farmer_fields')) v(name)
where not exists (select 1 from pg_class c where c.oid=to_regclass('public.'||v.name) and c.relrowsecurity)
union all
select 'Expected legacy complaint authorization is missing'
where to_regprocedure('public.is_agriwatch_admin(uuid)') is null
  or to_regprocedure('public.agriwatch_complaints_web_uid_v1()') is null
  or to_regprocedure('public.agriwatch_report_pdma_read_v1(uuid,text,timestamp with time zone)') is null
  or not exists (
    select 1 from pg_policies where schemaname='public' and tablename='complaints'
      and policyname='M08 complaint owner admin or assigned PDMA read'
  )
union all
select 'Expected server-generated complaint receipt defaults are missing'
where not exists (
  select 1 from information_schema.columns where table_schema='public' and table_name='complaints'
    and column_name='ref' and column_default like '%CMP-%' and is_nullable='NO'
) or not exists (
  select 1 from information_schema.columns where table_schema='public' and table_name='complaints'
    and column_name='id' and column_default='gen_random_uuid()'
)
union all
select 'Batch requires an unmodified pre-Authority, pre-mobile-farm catalog'
where exists (
  select 1 from pg_class c join pg_namespace n on n.oid=c.relnamespace where n.nspname='public'
    and (left(c.relname,3)='aw_' or c.relname in ('farmer_workspaces','farm_fields','irrigation_routines','irrigation_events'))
) or exists (
  select 1 from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public'
    and (left(p.proname,3)='aw_' or p.proname in ('save_farmer_workspace','read_farmer_workspace','apply_farmer_workspace','require_farmer_workspace_owner'))
);
