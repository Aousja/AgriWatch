-- Additive hardening of the approved farm workspace; no profile/auth changes.
begin;
create or replace function public.require_farmer_workspace_owner() returns text
language plpgsql stable security definer set search_path='' as $$
declare owner text := auth.jwt()->>'sub';
begin
  if nullif(owner,'') is null
    or auth.jwt()->>'iss' is distinct from 'https://securetoken.google.com/agriwatch-pakistan'
    or auth.jwt()->>'aud' is distinct from 'agriwatch-pakistan'
    or auth.jwt()->>'role' is distinct from 'authenticated'
    or coalesce(auth.jwt()->>'agriwatch_role','') in ('admin','pdma_officer','ngo')
    or not exists(select 1 from public.mobile_firebase_profiles p where p.firebase_uid=owner and p.role='farmer') then
    raise exception 'Farmer account required' using errcode='42501';
  end if;
  return owner;
end $$;
revoke all on function public.require_farmer_workspace_owner() from public,anon;
grant execute on function public.require_farmer_workspace_owner() to authenticated;

alter table public.farmer_workspaces add column updated_at timestamptz not null default now();
-- Unknown acreage is NULL, never an invented zero. Existing values are retained.
alter table public.farm_fields alter column area_acres drop not null;
create index irrigation_events_owner_date on public.irrigation_events(owner_uid,event_date);
create index irrigation_events_field on public.irrigation_events(owner_uid,field_id);
alter table public.farm_fields add constraint field_id_valid check(length(trim(id)) between 1 and 128);
alter table public.irrigation_events add constraint event_id_valid check(length(trim(id)) between 1 and 128);
alter table public.irrigation_events add constraint event_time_valid check(event_time ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$');
alter table public.irrigation_routines add constraint routine_time_valid check(preferred_time ~ '^([01][0-9]|2[0-3]):[0-5][0-9]$');
alter table public.irrigation_events add constraint event_method_valid check(length(trim(method)) between 1 and 80);
alter table public.irrigation_routines add constraint routine_method_valid check(length(trim(method)) between 1 and 80);

do $$ declare t text; begin
 foreach t in array array['farmer_workspaces','farm_fields','irrigation_routines','irrigation_events'] loop
  execute format('drop policy own_farmer on public.%I',t);
  execute format('create policy own_farmer on public.%I for select to authenticated using(owner_uid=(select public.require_farmer_workspace_owner()))',t);
 end loop;
end $$;

create or replace function public.save_farmer_workspace(expected_revision bigint, fields jsonb, routines jsonb, events jsonb)
returns bigint language plpgsql security definer set search_path='' as $$
declare owner text := public.require_farmer_workspace_owner(); current_revision bigint;
begin
 if fields is null or routines is null or events is null or jsonb_typeof(fields)<>'array' or jsonb_typeof(routines)<>'array' or jsonb_typeof(events)<>'array' then
  raise exception 'Invalid workspace';
 end if;
 if jsonb_array_length(fields)>100 or jsonb_array_length(routines)>100 or jsonb_array_length(events)>5000 then raise exception 'Workspace limit exceeded'; end if;
 if exists(select 1 from jsonb_array_elements(routines || events) r
   where not exists(select 1 from jsonb_array_elements(fields) f where f->>'id'=r->>'field_id')) then
   raise exception 'Every watering record must reference a field in the saved workspace' using errcode='23503';
 end if;
 insert into public.farmer_workspaces(owner_uid) values(owner) on conflict do nothing;
 select revision into current_revision from public.farmer_workspaces where owner_uid=owner for update;
 if expected_revision is distinct from current_revision then raise exception 'Workspace changed; reload before saving' using errcode='40001'; end if;
 -- IDs and ownership remain stable. Only explicit omissions delete owned records.
 insert into public.farm_fields(owner_uid,id,name,crop,area_acres)
 select owner,x.id,x.name,x.crop,x.area_acres from jsonb_to_recordset(fields) as x(id text,name text,crop text,area_acres double precision)
 on conflict(owner_uid,id) do update set name=excluded.name,crop=excluded.crop,area_acres=excluded.area_acres;
 insert into public.irrigation_routines(owner_uid,field_id,last_date,interval_days,method,preferred_time)
 select owner,x.field_id,x.last_date,x.interval_days,x.method,x.preferred_time from jsonb_to_recordset(routines) as x(field_id text,last_date date,interval_days integer,method text,preferred_time text)
 on conflict(owner_uid,field_id) do update set last_date=excluded.last_date,interval_days=excluded.interval_days,method=excluded.method,preferred_time=excluded.preferred_time;
 insert into public.irrigation_events(owner_uid,id,field_id,event_date,event_time,method,status)
 select owner,x.id,x.field_id,x.event_date,x.event_time,x.method,x.status from jsonb_to_recordset(events) as x(id text,field_id text,event_date date,event_time text,method text,status text)
 on conflict(owner_uid,id) do update set field_id=excluded.field_id,event_date=excluded.event_date,event_time=excluded.event_time,method=excluded.method,status=excluded.status;
 delete from public.irrigation_events where owner_uid=owner and id not in(select value->>'id' from jsonb_array_elements(events));
 delete from public.irrigation_routines where owner_uid=owner and field_id not in(select value->>'field_id' from jsonb_array_elements(routines));
 delete from public.farm_fields where owner_uid=owner and id not in(select value->>'id' from jsonb_array_elements(fields));
 update public.farmer_workspaces set revision=revision+1,updated_at=now() where owner_uid=owner returning revision into current_revision;
 return current_revision;
end $$;
create or replace function public.read_farmer_workspace() returns jsonb language plpgsql stable security invoker set search_path='' as $$
declare owner text := public.require_farmer_workspace_owner(); result jsonb;
begin
 select jsonb_build_object('revision',coalesce((select revision from public.farmer_workspaces where owner_uid=owner),0),
 'fields',coalesce((select jsonb_agg(f order by f.name) from public.farm_fields f where owner_uid=owner),'[]'::jsonb),
 'routines',coalesce((select jsonb_agg(r order by r.field_id) from public.irrigation_routines r where owner_uid=owner),'[]'::jsonb),
 'events',coalesce((select jsonb_agg(e order by e.event_date,e.id) from public.irrigation_events e where owner_uid=owner),'[]'::jsonb)) into result;
 return result;
end $$;
commit;
