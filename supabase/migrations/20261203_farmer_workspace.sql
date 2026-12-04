-- Approved additive farm persistence. Requires existing mobile Firebase profiles.
-- Deploy only after staging ownership/concurrency tests. Does not migrate Firestore profiles.
begin;
create table public.farmer_workspaces (
  owner_uid text primary key references public.mobile_firebase_profiles(firebase_uid) on delete cascade,
  revision bigint not null default 0
);
create table public.farm_fields (
  owner_uid text not null references public.farmer_workspaces(owner_uid) on delete cascade,
  id text not null,
  name text not null check (length(trim(name)) between 1 and 120),
  crop text not null check (length(crop) between 1 and 80),
  area_acres double precision not null check (area_acres > 0 and area_acres < 'Infinity'::float8),
  primary key(owner_uid,id), unique(owner_uid,name)
);
create table public.irrigation_routines (
  owner_uid text not null, field_id text not null,
  last_date date not null, interval_days integer not null check(interval_days between 1 and 365),
  method text not null, preferred_time text not null,
  primary key(owner_uid,field_id),
  foreign key(owner_uid,field_id) references public.farm_fields(owner_uid,id) on delete cascade
);
create table public.irrigation_events (
  owner_uid text not null, id text not null, field_id text not null,
  event_date date not null, event_time text not null, method text not null,
  status text not null check(status in ('planned','completed','skipped')),
  primary key(owner_uid,id),
  foreign key(owner_uid,field_id) references public.farm_fields(owner_uid,id) on delete cascade
);
-- Policies bind Firebase subject and the existing stored farmer role. No client grants.
do $$ declare t text; begin
  foreach t in array array['farmer_workspaces','farm_fields','irrigation_routines','irrigation_events'] loop
    execute format('alter table public.%I enable row level security',t);
    execute format('create policy own_farmer on public.%I for all to authenticated using (owner_uid = auth.jwt()->>''sub'' and exists(select 1 from public.mobile_firebase_profiles p where p.firebase_uid=auth.jwt()->>''sub'' and p.role=''farmer'')) with check (owner_uid = auth.jwt()->>''sub'' and exists(select 1 from public.mobile_firebase_profiles p where p.firebase_uid=auth.jwt()->>''sub'' and p.role=''farmer''))',t);
    execute format('revoke all on public.%I from anon, authenticated',t);
    execute format('grant select on public.%I to authenticated',t);
  end loop;
end $$;
-- Atomic snapshots with optimistic concurrency. Owner is always token-derived.
create function public.save_farmer_workspace(expected_revision bigint, fields jsonb, routines jsonb, events jsonb)
returns bigint language plpgsql security definer set search_path = '' as $$
declare owner text := auth.jwt()->>'sub'; current_revision bigint;
begin
  if owner is null
     or auth.jwt()->>'iss' is distinct from 'https://securetoken.google.com/agriwatch-pakistan'
     or auth.jwt()->>'aud' is distinct from 'agriwatch-pakistan'
     or auth.jwt()->>'role' is distinct from 'authenticated'
     or not exists(select 1 from public.mobile_firebase_profiles p where p.firebase_uid=owner and p.role='farmer') then
    raise exception 'Farmer account required' using errcode='42501';
  end if;
  if jsonb_typeof(fields) <> 'array' or jsonb_typeof(routines) <> 'array' or jsonb_typeof(events) <> 'array'
     or fields is null or routines is null or events is null then raise exception 'Invalid workspace'; end if;
  if jsonb_array_length(fields)>100 or jsonb_array_length(events)>5000 or jsonb_array_length(routines)>100 then raise exception 'Workspace limit exceeded'; end if;
  insert into public.farmer_workspaces(owner_uid) values(owner) on conflict do nothing;
  select revision into current_revision from public.farmer_workspaces where owner_uid=owner for update;
  if expected_revision is distinct from current_revision then raise exception 'Workspace changed; reload before saving' using errcode='40001'; end if;
  delete from public.farm_fields where owner_uid=owner;
  insert into public.farm_fields select owner,x.id,x.name,x.crop,x.area_acres from jsonb_to_recordset(fields) as x(id text,name text,crop text,area_acres double precision);
  insert into public.irrigation_routines select owner,x.field_id,x.last_date,x.interval_days,x.method,x.preferred_time from jsonb_to_recordset(routines) as x(field_id text,last_date date,interval_days integer,method text,preferred_time text);
  insert into public.irrigation_events select owner,x.id,x.field_id,x.event_date,x.event_time,x.method,x.status from jsonb_to_recordset(events) as x(id text,field_id text,event_date date,event_time text,method text,status text);
  update public.farmer_workspaces set revision=revision+1 where owner_uid=owner returning revision into current_revision;
  return current_revision;
end $$;
revoke all on function public.save_farmer_workspace(bigint,jsonb,jsonb,jsonb) from public,anon;
grant execute on function public.save_farmer_workspace(bigint,jsonb,jsonb,jsonb) to authenticated;
create function public.read_farmer_workspace() returns jsonb language sql stable security invoker set search_path='' as $$
select jsonb_build_object('revision',coalesce((select revision from public.farmer_workspaces where owner_uid=auth.jwt()->>'sub'),0),
'fields',coalesce((select jsonb_agg(f) from public.farm_fields f where owner_uid=auth.jwt()->>'sub'),'[]'::jsonb),
'routines',coalesce((select jsonb_agg(r) from public.irrigation_routines r where owner_uid=auth.jwt()->>'sub'),'[]'::jsonb),
'events',coalesce((select jsonb_agg(e) from public.irrigation_events e where owner_uid=auth.jwt()->>'sub'),'[]'::jsonb));
$$;
revoke all on function public.read_farmer_workspace() from public,anon;
grant execute on function public.read_farmer_workspace() to authenticated;
commit;
