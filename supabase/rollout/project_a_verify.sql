-- Read-only check after the approved schema batch, before any enrollment.
select
  (select count(*) from public.aw_pilot_subjects) as enrolled_subject_scopes,
  (select count(*) from public.aw_identities) as canonical_bindings,
  (select count(*) from public.aw_cases) as authority_cases,
  (select count(*) from public.farmer_workspaces) as mobile_workspaces,
  (select count(*) from public.complaints where firebase_uid is not null) as firebase_owned_reports,
  (select count(*) from public.complaints where user_id is not null) as native_owned_reports,
  (select count(*) from public.farmer_fields) as native_fields,
  (select count(*) from public.mobile_firebase_profiles) as mobile_profiles,
  (select count(*) from auth.users) as native_users,
  (
    select bool_and(c.relrowsecurity)
    from pg_class c join pg_namespace n on n.oid=c.relnamespace
    where n.nspname='public' and c.relkind='r'
      and (left(c.relname,3)='aw_' or c.relname in
        ('farmer_workspaces','farm_fields','irrigation_routines','irrigation_events'))
  ) as new_table_rls,
  has_table_privilege('authenticated','public.aw_pilot_subjects','SELECT,INSERT,UPDATE,DELETE') as public_enrollment_access,
  has_table_privilege('service_role','public.aw_pilot_subjects','SELECT,INSERT,UPDATE,DELETE') as service_enrollment_access,
  has_table_privilege('authenticated','public.farm_fields','INSERT,UPDATE,DELETE') as direct_farm_writes,
  has_function_privilege('anon','public.aw_workspace_v1()','EXECUTE') as anonymous_authority_rpc,
  has_function_privilege('authenticated','public.aw_bind_verified_identities_v1(jsonb,text,text)','EXECUTE') as public_binding_rpc,
  has_function_privilege('service_role','public.aw_bind_verified_identities_v1(jsonb,text,text)','EXECUTE') as service_binding_rpc;
