-- Reviewed rollback candidate only. Does not delete data or alter legacy APIs.
begin;
revoke execute on function public.aw_workspace_v1(), public.aw_cases_v1(uuid),
 public.aw_notifications_v1(uuid), public.aw_route_case_v1(uuid,text,text),
 public.aw_route_new_report_v1(uuid),
 public.aw_submit_report_v1(uuid,text,text,text,text,text),
 public.aw_case_action_v1(uuid,uuid,integer,text,text,uuid,uuid),
 public.aw_case_destinations_v1(uuid,uuid,text), public.aw_jurisdictions_v1(),
 public.aw_admin_directory_v1(),
 public.aw_review_membership_v1(text,uuid,text,text,text[],text,text),
 public.aw_report_tracking_v1(uuid), public.aw_report_reply_v1(uuid,integer,text,uuid)
 from authenticated;
revoke execute on function public.aw_bind_verified_identities_v1(jsonb,text,text) from service_role;
commit;
