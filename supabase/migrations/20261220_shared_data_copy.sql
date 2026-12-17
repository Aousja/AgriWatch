-- Phase 2 data copy: Firebase-owned rows -> shared tables, through public.auth_identity_map.
-- Run AFTER 20261218_auth_identity_map.sql, the user migration (--apply) and
-- 20261219_shared_data_model.sql. Idempotent: rerunning copies only what is missing.
-- Reads old tables; never updates or deletes them. Writes only to chosen tables.
-- Run as the database owner (SQL editor), one transaction; check the counts it returns.

begin;

-- 1. Profiles: mobile_firebase_profiles -> website_signup_requests.
--    citizen -> public (approved, like a web sign-up); farmer -> farmer (pending:
--    farmers are approved by an admin on the web, never by migration); pdma_officer -> pdma
--    (pending; officer access is only granted by the existing approval workflow).
--    admin rows are NOT copied: admins stay in the public.admins allowlist.
with source as (
  select m.supabase_uid, p.*,
         case p.role when 'citizen' then 'public' when 'farmer' then 'farmer'
                     when 'pdma_officer' then 'pdma' end as web_role
  from public.mobile_firebase_profiles p
  join public.auth_identity_map m on m.firebase_uid = p.firebase_uid
), inserted as (
  insert into public.website_signup_requests (user_id, role, status, email, full_name, district, phone, documents, submitted_at)
  select s.supabase_uid, s.web_role, case when s.web_role = 'public' then 'approved' else 'pending' end,
         s.email, s.name, s.district, s.phone_number, '[]'::jsonb, s.created_at
  from source s
  where s.web_role is not null
  on conflict (user_id, role) do nothing
  returning 1
)
select 'profiles copied' as step, count(*) from inserted;

-- 2. Fields: farm_fields -> farmer_fields (keeps the app's field id as client_id).
with inserted as (
  insert into public.farmer_fields (user_id, client_id, legacy_owner_uid, field_name, crop, area_acres)
  select m.supabase_uid, f.id, f.owner_uid, f.name, f.crop, round(f.area_acres::numeric, 2)
  from public.farm_fields f
  join public.auth_identity_map m on m.firebase_uid = f.owner_uid
  where not exists (select 1 from public.farmer_fields t
                    where t.user_id = m.supabase_uid and t.client_id = f.id)
  on conflict do nothing
  returning 1
)
select 'fields copied' as step, count(*) from inserted;

-- 3. Reports: give Firebase-made reports their Supabase owner. Fills user_id only where it is
--    empty; firebase_uid is kept for audit. (This is the one UPDATE: complaints is the chosen
--    shared table, and the new "Shared owner reads own reports" policy keeps them visible.)
with updated as (
  update public.complaints c
  set user_id = m.supabase_uid
  from public.auth_identity_map m
  where c.user_id is null and c.firebase_uid = m.firebase_uid
  returning 1
)
select 'reports linked' as step, count(*) from updated;

-- Not copied (see DATA_MIGRATION.md):
--   irrigation_routines / irrigation_events (app) and irrigation_plans (web): the Irrigation
--   Agent API owns irrigation data and needs location, soil and sowing date these rows lack.
--   Farmers re-enter their farm once in the agent; old rows stay readable where they are.
--   access_requests (Firebase NGO/officer requests): re-decided through the web approval queue.

commit;
