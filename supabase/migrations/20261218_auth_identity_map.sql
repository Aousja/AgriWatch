-- Phase 1 (one identity): Firebase uid -> Supabase Auth uid map.
-- ADD-ONLY. Creates one table and two helper functions; touches no existing object.
-- Filled by functions/scripts/migrate-users-to-supabase.js (service role only).
-- Used by the Phase 2 data-copy SQL and by the API cutover scripts.
-- Do not run until the plan in AgriWatch_web/docs/migration/AUTH_MIGRATION.md is approved.

begin;

create table if not exists public.auth_identity_map (
  firebase_uid text primary key check (length(firebase_uid) between 1 and 128),
  supabase_uid uuid not null unique references auth.users(id) on delete restrict,
  matched_by text not null check (matched_by in ('email', 'phone', 'created', 'manual')),
  migrated_at timestamptz not null default now()
);

comment on table public.auth_identity_map is
  'One row per migrated Firebase Auth user. Written by the service role only.';

alter table public.auth_identity_map enable row level security;
revoke all on table public.auth_identity_map from public, anon, authenticated;
grant select, insert, update on table public.auth_identity_map to service_role;

-- A signed-in Supabase user may read their own legacy Firebase uid (needed to
-- find rows they created before the move). Nobody else's.
create or replace function public.agriwatch_my_firebase_uid_v1()
returns text
language sql
stable
security definer
set search_path = pg_catalog, public
as $function$
  select m.firebase_uid
  from public.auth_identity_map m
  where m.supabase_uid = auth.uid();
$function$;

revoke all on function public.agriwatch_my_firebase_uid_v1() from public, anon;
grant execute on function public.agriwatch_my_firebase_uid_v1() to authenticated;

-- Server-side lookup for data-copy SQL.
create or replace function public.agriwatch_supabase_uid_for_firebase_v1(legacy_uid text)
returns uuid
language sql
stable
security definer
set search_path = pg_catalog, public
as $function$
  select m.supabase_uid from public.auth_identity_map m where m.firebase_uid = legacy_uid;
$function$;

revoke all on function public.agriwatch_supabase_uid_for_firebase_v1(text) from public, anon, authenticated;
grant execute on function public.agriwatch_supabase_uid_for_firebase_v1(text) to service_role;

commit;
