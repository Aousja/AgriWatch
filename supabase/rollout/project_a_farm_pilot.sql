-- Final guard for both farm RPCs and the direct SELECT policies in the batch.
create or replace function public.require_farmer_workspace_owner() returns text
language plpgsql stable security definer set search_path = '' as $$
declare
  owner text := auth.jwt()->>'sub';
begin
  if auth.jwt()->>'iss' is distinct from 'https://securetoken.google.com/agriwatch-pakistan'
    or public.aw_pilot_allowed('farm') is distinct from true
    or coalesce(auth.jwt()->>'agriwatch_role','') in ('admin','pdma_officer','ngo','authority')
    or not exists (
      select 1 from public.mobile_firebase_profiles p
      where p.firebase_uid = owner and p.role = 'farmer'
    ) then
    raise exception 'Enrolled Firebase farmer required' using errcode = '42501';
  end if;
  return owner;
end $$;
