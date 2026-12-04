-- Safe replay after a committed save loses its network response.
-- Only the immediately preceding, identical request can be replayed.
begin;
-- Firebase anonymous sessions must not gain farm access even if a stale
-- profile exists. The verified subject is text, never auth.uid() (UUID).
create or replace function public.require_farmer_workspace_owner() returns text
language plpgsql stable security definer set search_path='' as $$
declare owner text := auth.jwt()->>'sub';
begin
  if nullif(owner,'') is null
    or auth.jwt()->>'iss' is distinct from 'https://securetoken.google.com/agriwatch-pakistan'
    or auth.jwt()->>'aud' is distinct from 'agriwatch-pakistan'
    or auth.jwt()->>'role' is distinct from 'authenticated'
    or auth.jwt()->'firebase'->>'sign_in_provider' = 'anonymous'
    or coalesce(auth.jwt()->>'agriwatch_role','') in ('admin','pdma_officer','ngo')
    or not exists(select 1 from public.mobile_firebase_profiles p where p.firebase_uid=owner and p.role='farmer') then
    raise exception 'Farmer account required' using errcode='42501';
  end if;
  return owner;
end $$;
alter table public.irrigation_routines add constraint routine_finite_date check(isfinite(last_date));
alter table public.irrigation_events add constraint event_finite_date check(isfinite(event_date));
alter table public.farmer_workspaces
  add column last_expected_revision bigint,
  add column last_payload jsonb;

alter function public.save_farmer_workspace(bigint,jsonb,jsonb,jsonb)
  rename to apply_farmer_workspace;
revoke all on function public.apply_farmer_workspace(bigint,jsonb,jsonb,jsonb)
  from public, anon, authenticated;

create function public.save_farmer_workspace(expected_revision bigint, fields jsonb, routines jsonb, events jsonb)
returns bigint language plpgsql security definer set search_path='' as $$
declare
  owner text := public.require_farmer_workspace_owner();
  current_row public.farmer_workspaces%rowtype;
  payload jsonb := jsonb_build_object('fields',fields,'routines',routines,'events',events);
  saved_revision bigint;
begin
  insert into public.farmer_workspaces(owner_uid) values(owner) on conflict do nothing;
  select * into current_row from public.farmer_workspaces where owner_uid=owner for update;
  if current_row.last_expected_revision = expected_revision and current_row.last_payload = payload then
    return current_row.revision;
  end if;
  saved_revision := public.apply_farmer_workspace(expected_revision,fields,routines,events);
  update public.farmer_workspaces set last_expected_revision=expected_revision,last_payload=payload where owner_uid=owner;
  return saved_revision;
end $$;
revoke all on function public.save_farmer_workspace(bigint,jsonb,jsonb,jsonb) from public,anon;
grant execute on function public.save_farmer_workspace(bigint,jsonb,jsonb,jsonb) to authenticated;
commit;
