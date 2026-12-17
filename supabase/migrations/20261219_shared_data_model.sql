-- Phase 2 (one data model): shared tables keyed by the Supabase uid (auth.uid()).
-- ADD-ONLY: new columns, indexes, one table, functions, one trigger and one policy.
-- Nothing is dropped, renamed or deleted; old tables (mobile_firebase_profiles,
-- farm_fields, farmer_workspaces, irrigation_routines, irrigation_events,
-- irrigation_plans) are not touched.
-- Order and context: AgriWatch_web/docs/migration/DATA_MIGRATION.md.
--
-- Chosen tables
--   profiles / roles  -> public.website_signup_requests (user_id = auth.uid(), PK user_id+role)
--   fields            -> public.farmer_fields           (user_id = auth.uid())
--   irrigation        -> Irrigation Agent API (farms + "I irrigated" log); no Supabase table
--   drought reports   -> public.complaints (already shared) + public.drought_alerts (officer alerts)

begin;

-- 1. farmer_fields: keep the app's client-generated ids, and remember where copied rows came from.
alter table public.farmer_fields add column if not exists client_id text
  check (client_id is null or length(client_id) between 1 and 80);
alter table public.farmer_fields add column if not exists legacy_owner_uid text;
create unique index if not exists farmer_fields_user_client_uq
  on public.farmer_fields (user_id, client_id) where client_id is not null;
create unique index if not exists farmer_fields_legacy_uq
  on public.farmer_fields (legacy_owner_uid, client_id) where legacy_owner_uid is not null;

-- 2. Optimistic concurrency for whole-list saves (the app saves its field list at once).
create table if not exists public.farmer_field_revisions (
  user_id uuid primary key references auth.users(id) on delete cascade,
  revision bigint not null default 0
);
alter table public.farmer_field_revisions enable row level security;
revoke all on table public.farmer_field_revisions from public, anon, authenticated;
grant select on table public.farmer_field_revisions to authenticated;
drop policy if exists "Farmers read own field revision" on public.farmer_field_revisions;
create policy "Farmers read own field revision" on public.farmer_field_revisions
  for select to authenticated using (user_id = (select auth.uid()));

-- Any change to a farmer's fields (web or app) bumps their revision, so a stale
-- client cannot overwrite a newer list.
create or replace function public.agriwatch_bump_field_revision_v1()
returns trigger language plpgsql security definer set search_path = '' as $function$
declare owner uuid := coalesce(new.user_id, old.user_id);
begin
  insert into public.farmer_field_revisions as r (user_id, revision) values (owner, 1)
  on conflict (user_id) do update set revision = r.revision + 1;
  if tg_op = 'UPDATE' and old.user_id is distinct from new.user_id then
    insert into public.farmer_field_revisions as r (user_id, revision) values (old.user_id, 1)
    on conflict (user_id) do update set revision = r.revision + 1;
  end if;
  return null;
end;
$function$;
revoke all on function public.agriwatch_bump_field_revision_v1() from public, anon, authenticated;
drop trigger if exists farmer_fields_bump_revision on public.farmer_fields;
create trigger farmer_fields_bump_revision
  after insert or update or delete on public.farmer_fields
  for each row execute function public.agriwatch_bump_field_revision_v1();

create or replace function public.agriwatch_require_account_v1()
returns uuid language plpgsql stable security invoker set search_path = '' as $function$
declare me uuid := auth.uid();
begin
  if me is null or coalesce((auth.jwt() ->> 'is_anonymous')::boolean, false) then
    raise exception 'Sign in to AgriWatch first.' using errcode = '42501';
  end if;
  return me;
end;
$function$;
revoke all on function public.agriwatch_require_account_v1() from public, anon;
grant execute on function public.agriwatch_require_account_v1() to authenticated;

-- 3. Read / save the signed-in farmer's field list (same shape the app already uses).
create or replace function public.read_my_farm_fields_v1()
returns jsonb language plpgsql stable security definer set search_path = '' as $function$
declare me uuid := public.agriwatch_require_account_v1();
begin
  return jsonb_build_object(
    'revision', coalesce((select r.revision from public.farmer_field_revisions r where r.user_id = me), 0),
    'fields', coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', coalesce(f.client_id, f.id::text), 'name', f.field_name,
               'crop', f.crop, 'area_acres', f.area_acres) order by f.created_at, f.id)
      from public.farmer_fields f where f.user_id = me), '[]'::jsonb));
end;
$function$;

create or replace function public.save_my_farm_fields_v1(expected_revision bigint, fields jsonb)
returns bigint language plpgsql security definer set search_path = '' as $function$
declare
  me uuid := public.agriwatch_require_account_v1();
  current_revision bigint;
begin
  if jsonb_typeof(fields) is distinct from 'array' or jsonb_array_length(fields) > 200 then
    raise exception 'Fields must be a list of at most 200.' using errcode = '22023';
  end if;
  if exists (
    select 1 from jsonb_array_elements(fields) x
    where coalesce(length(x ->> 'id'), 0) not between 1 and 80
       or coalesce(length(trim(x ->> 'name')), 0) not between 1 and 120
       or coalesce(length(x ->> 'crop'), 0) not between 1 and 80
       or jsonb_typeof(x -> 'area_acres') is distinct from 'number'
       or (x ->> 'area_acres')::numeric <= 0 or (x ->> 'area_acres')::numeric >= 100000000
  ) or (select count(distinct x ->> 'id') <> count(*) from jsonb_array_elements(fields) x) then
    raise exception 'Each field needs a unique id, a name, a crop and an area above zero.' using errcode = '22023';
  end if;

  insert into public.farmer_field_revisions (user_id) values (me) on conflict (user_id) do nothing;
  select r.revision into current_revision from public.farmer_field_revisions r where r.user_id = me for update;
  if current_revision <> expected_revision then
    raise exception 'Your fields changed on another device. Reload and try again.' using errcode = '40001';
  end if;

  -- Fields the farmer removed from the list.
  delete from public.farmer_fields f
  where f.user_id = me
    and coalesce(f.client_id, f.id::text) not in (select x ->> 'id' from jsonb_array_elements(fields) x);

  update public.farmer_fields f
  set field_name = trim(x ->> 'name'), crop = x ->> 'crop',
      area_acres = (x ->> 'area_acres')::numeric, updated_at = now()
  from jsonb_array_elements(fields) x
  where f.user_id = me and coalesce(f.client_id, f.id::text) = x ->> 'id'
    and (f.field_name, f.crop, f.area_acres)
        is distinct from (trim(x ->> 'name'), x ->> 'crop', round((x ->> 'area_acres')::numeric, 2));

  insert into public.farmer_fields (user_id, client_id, field_name, crop, area_acres)
  select me, x ->> 'id', trim(x ->> 'name'), x ->> 'crop', (x ->> 'area_acres')::numeric
  from jsonb_array_elements(fields) x
  where not exists (select 1 from public.farmer_fields f
                    where f.user_id = me and coalesce(f.client_id, f.id::text) = x ->> 'id');

  select r.revision into current_revision from public.farmer_field_revisions r where r.user_id = me;
  return current_revision;
end;
$function$;

revoke all on function public.read_my_farm_fields_v1() from public, anon;
revoke all on function public.save_my_farm_fields_v1(bigint, jsonb) from public, anon;
grant execute on function public.read_my_farm_fields_v1() to authenticated;
grant execute on function public.save_my_farm_fields_v1(bigint, jsonb) to authenticated;

-- 4. complaints: after the data copy fills user_id on reports made with a Firebase
-- login, their owner must still see them. Existing policies only match
-- (firebase_uid is null and user_id = uid) or (user_id is null and firebase_uid = sub).
drop policy if exists "Shared owner reads own reports" on public.complaints;
create policy "Shared owner reads own reports" on public.complaints
  for select to authenticated using (user_id = (select auth.uid()));

commit;
