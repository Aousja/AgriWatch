-- Preserve all data. This also disables new bindings and routing RPC calls
-- when followed by the Authority-specific revoke script in the rollback batch.
update public.aw_pilot_subjects set enabled=false where enabled;
revoke execute on function public.save_farmer_workspace(bigint,jsonb,jsonb,jsonb),
  public.read_farmer_workspace(), public.require_farmer_workspace_owner()
  from public, anon, authenticated;
revoke select on public.farmer_workspaces, public.farm_fields,
  public.irrigation_routines, public.irrigation_events from public, anon, authenticated;
