-- REVIEW CANDIDATE, NOT a hosted migration. Execute only after catalog review.
-- Existing auth users, profile roles, farm owners, complaints and RLS stay intact.
begin;
create table public.aw_accounts (
  id uuid primary key default gen_random_uuid(),
  account_type text not null check (account_type in ('farmer','citizen','authority')),
  created_at timestamptz not null default now()
);
create table public.aw_identities (
  issuer text not null, subject text not null check (length(subject)>0),
  account_id uuid not null references public.aw_accounts,
  verified_at timestamptz not null default now(), verified_by text not null,
  primary key(issuer,subject),
  check (issuer in ('https://securetoken.google.com/agriwatch-pakistan',
    'https://gtbfmrefgwodphjurvdq.supabase.co/auth/v1'))
);
create table public.aw_identity_events (
  id bigint generated always as identity primary key, account_id uuid not null references public.aw_accounts,
  issuer text not null, subject text not null, verified_by text not null, created_at timestamptz not null default now()
);
create table public.aw_organizations (
  id uuid primary key default gen_random_uuid(), name text not null check(length(btrim(name))>0),
  kind text not null check(kind in ('government','ngo','technical')),
  verified boolean not null default false, active boolean not null default false
);
-- Populate from the reviewed geographic catalog; no fuzzy matching or invented IDs.
create table public.aw_jurisdictions (
  id text primary key, province text not null, district text not null,
  unique(province,district)
);
create table public.aw_memberships (
  id uuid primary key default gen_random_uuid(), account_id uuid not null references public.aw_accounts,
  organization_id uuid not null references public.aw_organizations,
  designation text not null default '', jurisdiction_id text not null references public.aw_jurisdictions,
  capabilities text[] not null default '{}', active boolean not null default false,
  expires_at timestamptz, approved_by text not null, approved_at timestamptz not null default now(),
  check (capabilities <@ array['case.read','case.review','case.respond','case.resolve','case.close',
    'case.route','case.refer','case.escalate','case.escalation.receive','case.oversight','alert.manage','analytics.read']::text[]),
  unique(account_id,organization_id,jurisdiction_id)
);
create table public.aw_routing_rules (
  id uuid primary key default gen_random_uuid(), category text not null,
  jurisdiction_id text not null references public.aw_jurisdictions,
  recipient_membership uuid not null references public.aw_memberships,
  priority integer not null default 0, active boolean not null default false,
  direct_assignment boolean not null default false, version integer not null default 1 check(version>0),
  check(category in ('crop_damage','irrigation','drinking_water','disaster','humanitarian','technical','review'))
);
create table public.aw_cases (
  complaint_id uuid primary key references public.complaints(id),
  jurisdiction_id text not null references public.aw_jurisdictions,
  category text not null check(category in ('crop_damage','irrigation','drinking_water','disaster','humanitarian','technical','review')),
  status text not null default 'Pending assignment' check(status in
    ('Pending assignment','Assigned','Under review','More information required','In progress','Resolved','Closed')),
  assigned_membership uuid references public.aw_memberships,
  routing_rule uuid references public.aw_routing_rules, routing_version integer,
  routing_reason text not null, revision integer not null default 0,
  transfer_membership uuid references public.aw_memberships, transfer_kind text,
  check ((transfer_membership is null) = (transfer_kind is null)),
  check (transfer_kind is null or transfer_kind in ('refer','escalate'))
);
create table public.aw_case_events (
  id bigint generated always as identity primary key, complaint_id uuid not null references public.complaints(id),
  actor_account uuid references public.aw_accounts, actor_membership uuid references public.aw_memberships,
  kind text not null, message text not null, reporter_visible boolean not null default true,
  created_at timestamptz not null default now(), request_id uuid,
  destination_membership uuid references public.aw_memberships,
  unique(complaint_id,request_id)
);
create table public.aw_notifications (
  id bigint generated always as identity primary key, membership_id uuid not null references public.aw_memberships,
  complaint_id uuid not null references public.complaints, message text not null,
  created_at timestamptz not null default now()
);
create table public.aw_submissions (
  issuer text not null, subject text not null, request_id uuid not null,
  payload jsonb not null, complaint_id uuid not null references public.complaints(id),
  primary key(issuer,subject,request_id)
);
create table public.aw_membership_reviews (
 id bigint generated always as identity primary key, request_ref text not null,
 membership_id uuid not null references public.aw_memberships, reviewer uuid not null,
 action text not null check(action in ('approve','revoke')), reason text not null,
 created_at timestamptz not null default now()
);

-- PostgREST must validate JWT signatures upstream. Never cast Firebase sub to UUID.
create function public.aw_account_id() returns uuid language sql stable security definer
set search_path = pg_catalog, public as $$
 select i.account_id from public.aw_identities i where i.issuer=auth.jwt()->>'iss' and i.subject=auth.jwt()->>'sub'
 and public.aw_pilot_allowed('authority')
 and auth.jwt()->>'role'='authenticated'
 and ((i.issuer='https://securetoken.google.com/agriwatch-pakistan'
       and auth.jwt()->>'aud'='agriwatch-pakistan'
       and coalesce(auth.jwt()->'firebase'->>'sign_in_provider','') <> 'anonymous')
   or (i.issuer='https://gtbfmrefgwodphjurvdq.supabase.co/auth/v1'
       and auth.jwt()->>'aud'='authenticated' and coalesce((auth.jwt()->>'is_anonymous')::boolean,false)=false))
$$;

-- Trusted server only: caller MUST verify provider tokens before invoking.
-- Does not merge two established canonical accounts, rewrite ownership or create auth users.
create function public.aw_bind_verified_identities_v1(proofs jsonb, requested_type text, verifier text)
returns uuid language plpgsql security definer set search_path=pg_catalog,public as $$
declare item jsonb; existing uuid; chosen uuid; count_proofs integer;
begin
 if requested_type not in ('farmer','citizen','authority') or length(btrim(verifier))=0 then
   raise exception 'Invalid verified binding request'; end if;
 count_proofs:=jsonb_array_length(proofs);
 if count_proofs not between 1 and 2 then raise exception 'One or two verified proofs required'; end if;
 -- Serialize binding/provisioning so concurrent requests cannot create split identities.
 lock table public.aw_identities in share row exclusive mode;
 for item in select value from jsonb_array_elements(proofs) loop
   if item->>'issuer' not in ('https://securetoken.google.com/agriwatch-pakistan',
       'https://gtbfmrefgwodphjurvdq.supabase.co/auth/v1') or coalesce(length(item->>'subject'),0)=0 then
     raise exception 'Unsupported verified identity'; end if;
   if not exists (select 1 from public.aw_pilot_subjects p where p.issuer=item->>'issuer'
     and p.subject=item->>'subject' and p.scope='authority' and p.enabled and p.expires_at>now()) then
     raise exception 'Identity is not enrolled in the Authority pilot' using errcode='42501'; end if;
   select account_id into existing from public.aw_identities where issuer=item->>'issuer' and subject=item->>'subject';
   if existing is not null then
     if chosen is not null and chosen<>existing then raise exception 'Conflicting established identities; manual review required'; end if;
     chosen:=existing;
   end if;
 end loop;
 if chosen is null then insert into public.aw_accounts(account_type) values(requested_type) returning id into chosen; end if;
 for item in select value from jsonb_array_elements(proofs) loop
   insert into public.aw_identities(issuer,subject,account_id,verified_by)
   values(item->>'issuer',item->>'subject',chosen,verifier) on conflict do nothing;
   if found then insert into public.aw_identity_events(account_id,issuer,subject,verified_by)
     values(chosen,item->>'issuer',item->>'subject',verifier); end if;
 end loop;
 return chosen;
end $$;

create function public.aw_active_member(member_id uuid) returns boolean language sql stable security definer
set search_path=pg_catalog,public as $$
 select exists(select 1 from public.aw_memberships m join public.aw_organizations o on o.id=m.organization_id
 where m.id=member_id and m.active and (m.expires_at is null or m.expires_at>now()) and o.verified and o.active
 and exists (select 1 from public.aw_identities i join public.aw_pilot_subjects p using (issuer,subject)
   where i.account_id=m.account_id and p.scope='authority' and p.enabled and p.expires_at>now()))
$$;
create function public.aw_owns_complaint(case_id uuid) returns boolean language sql stable security definer
set search_path=pg_catalog,public as $$
 select public.aw_pilot_allowed('authority') and exists(select 1 from public.complaints c where c.id=case_id and (
   (c.firebase_uid=auth.jwt()->>'sub' and c.user_id is null
    and auth.jwt()->>'iss'='https://securetoken.google.com/agriwatch-pakistan'
    and auth.jwt()->>'aud'='agriwatch-pakistan' and auth.jwt()->>'role'='authenticated'
    and coalesce(auth.jwt()->'firebase'->>'sign_in_provider','')<>'anonymous')
   or (c.user_id::text=auth.jwt()->>'sub' and c.firebase_uid is null
    and auth.jwt()->>'iss'='https://gtbfmrefgwodphjurvdq.supabase.co/auth/v1'
    and auth.jwt()->>'aud'='authenticated' and auth.jwt()->>'role'='authenticated'
    and coalesce((auth.jwt()->>'is_anonymous')::boolean,false)=false)))
$$;
create function public.aw_can_read_case(case_id uuid, member_id uuid) returns boolean language sql stable security definer
set search_path=pg_catalog,public as $$
 select exists(select 1 from public.aw_cases c join public.aw_memberships m on m.id=member_id
 join public.aw_organizations o on o.id=m.organization_id
 where c.complaint_id=case_id and m.account_id=public.aw_account_id() and public.aw_active_member(m.id)
 and 'case.read'=any(m.capabilities) and (
   c.assigned_membership=m.id or c.transfer_membership=m.id
   or (o.kind<>'ngo' and 'case.oversight'=any(m.capabilities) and m.jurisdiction_id=c.jurisdiction_id)))
$$;

create function public.aw_workspace_v1() returns jsonb language sql stable security definer
set search_path=pg_catalog,public as $$
 select jsonb_build_object('memberships',coalesce(jsonb_agg(jsonb_build_object(
 'id',m.id,'organization',o.name,'organization_kind',o.kind,'designation',m.designation,
 'jurisdiction',j.district || ', ' || j.province,'capabilities',m.capabilities)), '[]'::jsonb))
 from public.aw_memberships m join public.aw_organizations o on o.id=m.organization_id
 join public.aw_jurisdictions j on j.id=m.jurisdiction_id
 where m.account_id=public.aw_account_id() and public.aw_active_member(m.id)
$$;

-- Restricted projection: no phone, CNIC, farm data, attachment URLs or internal notes.
create function public.aw_cases_v1(member_id uuid) returns jsonb language sql stable security definer
set search_path=pg_catalog,public as $$
 select coalesce(jsonb_agg(jsonb_build_object('id',c.id,'ref',c.ref,'category',c.category,
 'district',c.district,'description',c.description,'status',
 case when w.assigned_membership is not null and not public.aw_active_member(w.assigned_membership)
 and w.status not in ('Resolved','Closed') then 'Pending assignment' else w.status end,'revision',w.revision,
 'organization',o.name,'assigned',w.assigned_membership=member_id,
 'transfer_to_me',w.transfer_membership=member_id,
 'events',(select coalesce(jsonb_agg(jsonb_build_object('kind',e.kind,'message',e.message,
 'created_at',e.created_at) order by e.id),'[]'::jsonb) from public.aw_case_events e
 where e.complaint_id=c.id and e.reporter_visible)) order by c.created_at desc),'[]'::jsonb)
 from public.complaints c join public.aw_cases w on w.complaint_id=c.id
 left join public.aw_memberships a on a.id=w.assigned_membership
 left join public.aw_organizations o on o.id=a.organization_id
 where public.aw_can_read_case(c.id,member_id)
$$;
create function public.aw_notifications_v1(member_id uuid) returns jsonb language sql stable security definer
set search_path=pg_catalog,public as $$
 select coalesce(jsonb_agg(jsonb_build_object('message',n.message,'created_at',n.created_at)
 order by n.id desc),'[]'::jsonb) from public.aw_notifications n
 where n.membership_id=member_id and public.aw_can_read_case(n.complaint_id,member_id)
$$;

create function public.aw_route_case_v1(case_id uuid, category_key text, location_id text)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public as $$
declare recipient uuid; rule_id uuid; rule_version integer; candidates integer; reason text;
begin
 if not public.aw_owns_complaint(case_id) then raise exception 'Report owner required' using errcode='42501'; end if;
 perform 1 from public.complaints where id=case_id for update;
 if exists(select 1 from public.aw_cases where complaint_id=case_id) then
   return jsonb_build_object('status',(select status from public.aw_cases where complaint_id=case_id)); end if;
 if not exists(select 1 from public.aw_jurisdictions j join public.complaints c on c.id=case_id
   where j.id=location_id and j.district=c.district) then raise exception 'Incident district must match reviewed geography'; end if;
 -- Lock eligibility against concurrent revocation during this assignment transaction.
 lock table public.aw_memberships, public.aw_organizations, public.aw_routing_rules in share mode;
 select count(*) into candidates from public.aw_routing_rules r join public.aw_memberships m on m.id=r.recipient_membership
 join public.aw_organizations o on o.id=m.organization_id and o.kind<>'ngo'
 where r.active and r.direct_assignment and r.category=category_key and r.jurisdiction_id=location_id
 and m.jurisdiction_id=location_id and 'case.read'=any(m.capabilities) and public.aw_active_member(m.id);
 if candidates=1 then
   select m.id,r.id,r.version into recipient,rule_id,rule_version
   from public.aw_routing_rules r join public.aw_memberships m on m.id=r.recipient_membership
   join public.aw_organizations o on o.id=m.organization_id and o.kind<>'ngo'
   where r.active and r.direct_assignment and r.category=category_key and r.jurisdiction_id=location_id
   and m.jurisdiction_id=location_id and 'case.read'=any(m.capabilities) and public.aw_active_member(m.id);
   reason:='Assigned through verified routing rule';
 else reason:=case when candidates=0 then 'No verified recipient available' else 'Multiple eligible recipients require review' end;
 end if;
 insert into public.aw_cases(complaint_id,jurisdiction_id,category,status,assigned_membership,routing_rule,routing_version,routing_reason)
 values(case_id,location_id,category_key,case when recipient is null then 'Pending assignment' else 'Assigned' end,
 recipient,rule_id,rule_version,reason);
 insert into public.aw_case_events(complaint_id,actor_account,kind,message)
 values(case_id,public.aw_account_id(),'routing',reason);
 if recipient is not null then insert into public.aw_notifications(membership_id,complaint_id,message)
 values(recipient,case_id,'A complaint has been assigned to your workspace.'); end if;
 return jsonb_build_object('status',case when recipient is null then 'Pending assignment' else 'Assigned' end,'reason',reason);
end $$;

create function public.aw_case_action_v1(case_id uuid, member_id uuid, expected_revision integer,
 action text, message text, request_id uuid, destination uuid default null)
returns integer language plpgsql security definer set search_path=pg_catalog,public as $$
declare c public.aw_cases; m public.aw_memberships; required_cap text; next_status text; previous public.aw_case_events;
begin
 if request_id is null or coalesce(length(btrim(message)),0)<3 or length(message)>4000 then raise exception 'A reason/response and request ID are required'; end if;
 lock table public.aw_memberships,public.aw_organizations in share mode;
 select * into c from public.aw_cases where complaint_id=case_id for update;
 if not public.aw_can_read_case(case_id,member_id) then raise exception 'Case access denied' using errcode='42501'; end if;
 select * into m from public.aw_memberships where id=member_id;
 select * into previous from public.aw_case_events e where e.actor_account=m.account_id and e.request_id=aw_case_action_v1.request_id;
 if found then
   if previous.complaint_id<>case_id or previous.actor_membership<>member_id or previous.kind<>action
    or previous.message<>btrim(message) or previous.destination_membership is distinct from destination then raise exception 'Conflicting retry'; end if;
   return c.revision;
 end if;
 if c.revision is distinct from expected_revision then raise exception 'Case changed; refresh before acting' using errcode='40001'; end if;
 required_cap:=case action when 'review' then 'case.review' when 'respond' then 'case.respond'
 when 'request_information' then 'case.respond' when 'resolve' then 'case.resolve' when 'close' then 'case.close'
 when 'refer' then 'case.refer' when 'escalate' then 'case.escalate' when 'assign' then 'case.route'
 when 'accept_transfer' then 'case.review' when 'decline_transfer' then 'case.review' end;
 if required_cap is null or not required_cap=any(m.capabilities) then raise exception 'Capability denied' using errcode='42501'; end if;
 if action not in ('assign','accept_transfer','decline_transfer') and c.assigned_membership is distinct from member_id then
   raise exception 'Assigned caseworker required' using errcode='42501'; end if;
 if action='assign' and (m.jurisdiction_id<>c.jurisdiction_id or
   (select kind from public.aw_organizations where id=m.organization_id)='ngo') then raise exception 'Routing scope denied'; end if;
 if action in ('assign','refer','escalate') then
   if c.transfer_membership is not null or destination=member_id or destination is null
    or not public.aw_active_member(destination) or not exists(select 1 from public.aw_memberships d
     where d.id=destination and 'case.read'=any(d.capabilities)
     and (d.jurisdiction_id=c.jurisdiction_id or (action='escalate' and 'case.escalation.receive'=any(d.capabilities)
       and exists(select 1 from public.aw_organizations o where o.id=d.organization_id and o.kind='government')))) then raise exception 'Destination is not eligible'; end if;
   if c.status in ('Resolved','Closed') then raise exception 'Case is not active'; end if;
   if action='assign' then c.assigned_membership:=destination; c.status:='Assigned';
   else c.transfer_membership:=destination; c.transfer_kind:=action; end if;
 elsif action in ('accept_transfer','decline_transfer') then
   if c.transfer_membership is distinct from member_id then raise exception 'Destination membership required'; end if;
   if action='accept_transfer' then c.assigned_membership:=member_id; c.status:='Assigned'; end if;
   c.transfer_membership:=null; c.transfer_kind:=null;
 else
   next_status:=case
    when action='review' and c.status in ('Assigned','In progress') then 'Under review'
    when action='respond' and c.status in ('Under review','In progress','More information required') then 'In progress'
    when action='request_information' and c.status in ('Under review','In progress') then 'More information required'
    when action='resolve' and c.status in ('Under review','In progress') and c.transfer_membership is null then 'Resolved'
    when action='close' and c.status='Resolved' then 'Closed' end;
   if next_status is null then raise exception 'Invalid state transition'; end if;
   c.status:=next_status;
 end if;
 update public.aw_cases set status=c.status,assigned_membership=c.assigned_membership,
 transfer_membership=c.transfer_membership,transfer_kind=c.transfer_kind,revision=revision+1 where complaint_id=case_id returning revision into c.revision;
 insert into public.aw_case_events(complaint_id,actor_account,actor_membership,kind,message,request_id,destination_membership)
 values(case_id,m.account_id,member_id,action,btrim(message),request_id,destination);
 if destination is not null then insert into public.aw_notifications(membership_id,complaint_id,message)
 values(destination,case_id,'A case assignment or transfer needs your attention.'); end if;
 return c.revision;
end $$;

-- Compatibility adapter for existing submission categories. Ambiguous water
-- complaints go to review, not an invented water/irrigation recipient.
create function public.aw_route_new_report_v1(case_id uuid) returns jsonb language plpgsql security definer
set search_path=pg_catalog,public as $$
declare category_key text; location_id text; location_count integer; saved_category text; saved_district text;
begin
 if not public.aw_owns_complaint(case_id) then raise exception 'Report owner required' using errcode='42501'; end if;
 select category,district into saved_category,saved_district from public.complaints where id=case_id;
 category_key:=case saved_category
  when 'Observed drought conditions affecting a community' then 'disaster'
  when 'Incorrect or missing AgriWatch drought alert' then 'technical'
  when 'Crop Damage' then 'crop_damage'
  else 'review' end;
 select count(*),min(id) into location_count,location_id from public.aw_jurisdictions where district=saved_district;
 if location_count<>1 then return jsonb_build_object('status','Pending assignment',
   'reason','Confirm incident province and district before routing'); end if;
 return public.aw_route_case_v1(case_id,category_key,location_id);
end $$;

-- Mobile submission uses the existing complaint defaults and owner columns.
-- One transaction commits the receipt, routing and idempotency record.
create function public.aw_submit_report_v1(request_id uuid, category_key text, location_id text,
 description text, reporter_name text, reporter_role text)
returns jsonb language plpgsql security definer set search_path=pg_catalog,public as $$
declare actor text:=auth.jwt()->>'sub'; actor_issuer text:=auth.jwt()->>'iss';
 district_name text; category_label text; payload jsonb; receipt public.complaints; previous public.aw_submissions;
begin
 if actor_issuer is distinct from 'https://securetoken.google.com/agriwatch-pakistan'
   or public.aw_pilot_allowed('authority') is distinct from true
   or auth.jwt()->>'aud' is distinct from 'agriwatch-pakistan'
   or auth.jwt()->>'role' is distinct from 'authenticated'
   or coalesce(auth.jwt()->'firebase'->>'sign_in_provider','') in ('','anonymous')
   or coalesce(length(actor),0)=0 then raise exception 'Signed-in mobile reporter required' using errcode='42501'; end if;
 if request_id is null or coalesce(length(btrim(description)),0) not between 10 and 4000
   or length(coalesce(reporter_name,''))>200 or reporter_role is null or reporter_role not in ('farmer','public')
   then raise exception 'Invalid report details'; end if;
 select j.district into district_name from public.aw_jurisdictions j where j.id=location_id;
 category_label:=case category_key when 'crop_damage' then 'Crop Damage'
   when 'irrigation' then 'Irrigation Shortage' when 'drinking_water' then 'Water Shortage'
   when 'disaster' then 'Observed drought conditions affecting a community'
   when 'humanitarian' then 'Relief Not Received' when 'technical' then 'Incorrect or missing AgriWatch drought alert'
   when 'review' then 'Other drought-related situation' end;
 if district_name is null or category_label is null then raise exception 'Select a reviewed jurisdiction and category'; end if;
 payload:=jsonb_build_array(category_key,location_id,btrim(description),reporter_name,reporter_role);
 perform pg_advisory_xact_lock(hashtextextended(actor_issuer||':'||actor||':'||request_id,0));
 select s.* into previous from public.aw_submissions s where s.issuer=actor_issuer
  and s.subject=actor and s.request_id=aw_submit_report_v1.request_id;
 if found then
   if previous.payload is distinct from payload then raise exception 'Request ID already used for different details'; end if;
   select * into strict receipt from public.complaints c where c.id=previous.complaint_id;
 else
   insert into public.complaints(firebase_uid,reporter_name,reporter_role,category,district,description)
   values(actor,reporter_name,reporter_role,category_label,district_name,btrim(description)) returning * into receipt;
   perform public.aw_route_case_v1(receipt.id,category_key,location_id);
   insert into public.aw_submissions values(actor_issuer,actor,request_id,payload,receipt.id);
 end if;
 return to_jsonb(receipt);
end $$;

create function public.aw_case_destinations_v1(case_id uuid, member_id uuid, action text)
returns jsonb language plpgsql stable security definer set search_path=pg_catalog,public as $$
declare c public.aw_cases; m public.aw_memberships; cap text; result jsonb;
begin
 if not public.aw_can_read_case(case_id,member_id) then raise exception 'Case access denied' using errcode='42501'; end if;
 select * into c from public.aw_cases where complaint_id=case_id;
 select * into m from public.aw_memberships where id=member_id;
 cap:=case action when 'assign' then 'case.route' when 'refer' then 'case.refer' when 'escalate' then 'case.escalate' end;
 if cap is null or not cap=any(m.capabilities) or
  (action<>'assign' and c.assigned_membership is distinct from member_id) then raise exception 'Capability denied'; end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',d.id,'organization',o.name,'jurisdiction',j.district||', '||j.province)), '[]'::jsonb)
 into result from public.aw_memberships d join public.aw_organizations o on o.id=d.organization_id
 join public.aw_jurisdictions j on j.id=d.jurisdiction_id
 where d.id<>member_id and public.aw_active_member(d.id) and 'case.read'=any(d.capabilities)
 and (d.jurisdiction_id=c.jurisdiction_id or (action='escalate' and 'case.escalation.receive'=any(d.capabilities) and o.kind='government'));
 return result;
end $$;

create function public.aw_report_tracking_v1(case_id uuid) returns jsonb language plpgsql stable security definer
set search_path=pg_catalog,public as $$
declare result jsonb;
begin
 if not public.aw_owns_complaint(case_id) then raise exception 'Report owner required' using errcode='42501'; end if;
 select jsonb_build_object('status',case when c.assigned_membership is not null
 and not public.aw_active_member(c.assigned_membership) and c.status not in ('Resolved','Closed')
 then 'Pending assignment' else c.status end,'revision',c.revision,'routing_reason',c.routing_reason,
 'organization',o.name,'events',(select coalesce(jsonb_agg(jsonb_build_object('kind',e.kind,'message',e.message,
 'created_at',e.created_at) order by e.id),'[]'::jsonb) from public.aw_case_events e
 where e.complaint_id=case_id and e.reporter_visible)) into result
 from public.aw_cases c left join public.aw_memberships m on m.id=c.assigned_membership
 left join public.aw_organizations o on o.id=m.organization_id where c.complaint_id=case_id;
 return result;
end $$;

-- Called by the protected native-Supabase web dashboard, not mobile. Reuses the
-- existing trusted admin helper and existing access request ownership fields.
create function public.aw_review_membership_v1(request_ref text, organization uuid, jurisdiction text,
 designation text, capabilities text[], review_action text, reason text)
returns uuid language plpgsql security definer set search_path=pg_catalog,public as $$
declare admin_id uuid; request_row jsonb; account uuid; member uuid; identity_issuer text; identity_subject text;
begin
 if auth.jwt()->>'iss' is distinct from 'https://gtbfmrefgwodphjurvdq.supabase.co/auth/v1'
  or public.aw_pilot_allowed('authority_admin') is distinct from true
  or auth.jwt()->>'aud' is distinct from 'authenticated' or auth.jwt()->>'role' is distinct from 'authenticated'
  or (auth.jwt()->>'is_anonymous') = 'true' then
   raise exception 'Protected native web administrator required' using errcode='42501'; end if;
 admin_id:=(auth.jwt()->>'sub')::uuid;
 if public.is_agriwatch_admin(admin_id) is distinct from true then raise exception 'Administrator required' using errcode='42501'; end if;
 if review_action is null or review_action not in ('approve','revoke') or coalesce(length(btrim(reason)),0)<3 then raise exception 'Review action and reason required'; end if;
 select to_jsonb(r) into request_row from public.access_requests r where r.id::text=request_ref for update;
 if request_row is null or (review_action='approve' and coalesce(request_row->>'status','') not in ('pending','approved')) then raise exception 'Pending or approved institutional request required'; end if;
 -- Project A's access_requests table stores a Firebase UID only. The native
 -- website signup tables are separate legacy workflows, not identity proofs.
 identity_issuer:='https://securetoken.google.com/agriwatch-pakistan';
 identity_subject:=request_row->>'firebase_uid';
 if not exists (select 1 from public.aw_pilot_subjects p where p.issuer=identity_issuer
   and p.subject=identity_subject and p.scope='authority' and p.enabled and p.expires_at>now()) then
   raise exception 'Request owner is not enrolled in the Authority pilot' using errcode='42501'; end if;
 select account_id into account from public.aw_identities where issuer=identity_issuer and subject=identity_subject;
 if account is null then raise exception 'Verify and bind applicant identity before approval'; end if;
 if exists(select 1 from public.aw_identities where account_id=account
   and issuer='https://gtbfmrefgwodphjurvdq.supabase.co/auth/v1' and subject=admin_id::text) then raise exception 'Self approval is prohibited'; end if;
 lock table public.aw_organizations in share mode;
 if review_action='approve' and not exists(select 1 from public.aw_organizations where id=organization and verified and active) then raise exception 'Verified active organization required'; end if;
 if review_action='approve' then
  insert into public.aw_memberships(account_id,organization_id,jurisdiction_id,designation,capabilities,active,approved_by)
  values(account,organization,jurisdiction,designation,capabilities,true,admin_id::text)
  on conflict(account_id,organization_id,jurisdiction_id) do update set
   designation=excluded.designation,capabilities=excluded.capabilities,active=true,
   approved_by=excluded.approved_by,approved_at=now()
  returning id into member;
  update public.access_requests set status='approved' where id::text=request_ref;
 else
  update public.aw_memberships set active=false where account_id=account and organization_id=organization
   and jurisdiction_id=jurisdiction returning id into member;
  if member is null then raise exception 'Membership not found'; end if;
 end if;
 insert into public.aw_membership_reviews(request_ref,membership_id,reviewer,action,reason)
 values(request_ref,member,admin_id,review_action,btrim(reason));
 return member;
end $$;

create function public.aw_admin_directory_v1() returns jsonb language plpgsql stable security definer
set search_path=pg_catalog,public as $$
begin
 if auth.jwt()->>'iss' is distinct from 'https://gtbfmrefgwodphjurvdq.supabase.co/auth/v1'
   or public.aw_pilot_allowed('authority_admin') is distinct from true
   or auth.jwt()->>'aud' is distinct from 'authenticated'
   or auth.jwt()->>'role' is distinct from 'authenticated'
   or (auth.jwt()->>'is_anonymous') = 'true'
   or public.is_agriwatch_admin((auth.jwt()->>'sub')::uuid) is distinct from true then
   raise exception 'Protected native web administrator required' using errcode='42501';
 end if;
 return jsonb_build_object(
   'capabilities',to_jsonb(array['case.read','case.review','case.respond','case.resolve','case.close',
     'case.route','case.refer','case.escalate','case.escalation.receive','case.oversight','alert.manage','analytics.read']),
   'organizations',(select coalesce(jsonb_agg(jsonb_build_object('id',o.id,'name',o.name,'active',o.active) order by o.name),'[]')
     from public.aw_organizations o where o.verified or exists(select 1 from public.aw_memberships m where m.organization_id=o.id)),
   'jurisdictions',public.aw_jurisdictions_v1(),
   'memberships',(select coalesce(jsonb_agg(jsonb_build_object('id',m.id,'organization_id',o.id,
      'organization_name',o.name,'jurisdiction',j.district||', '||j.province,'jurisdiction_id',j.id,
      'designation',m.designation,'capabilities',m.capabilities,'active',public.aw_active_member(m.id),
      'request_ref',(select v.request_ref from public.aw_membership_reviews v where v.membership_id=m.id order by v.id desc limit 1))
      order by o.name,j.district,m.id),'[]')
    from public.aw_memberships m join public.aw_organizations o on o.id=m.organization_id
    join public.aw_jurisdictions j on j.id=m.jurisdiction_id));
end $$;

create function public.aw_jurisdictions_v1() returns jsonb language sql stable security definer
set search_path=pg_catalog,public as $$
 select coalesce(jsonb_agg(jsonb_build_object('id',id,'province',province,'district',district) order by province,district),'[]'::jsonb)
 from public.aw_jurisdictions
 where public.aw_pilot_allowed('authority') or public.aw_pilot_allowed('authority_admin')
$$;
create function public.aw_report_reply_v1(case_id uuid, expected_revision integer, message text, request_id uuid)
returns integer language plpgsql security definer set search_path=pg_catalog,public as $$
declare c public.aw_cases; previous public.aw_case_events;
begin
 if not public.aw_owns_complaint(case_id) then raise exception 'Report owner required' using errcode='42501'; end if;
 select * into c from public.aw_cases where complaint_id=case_id for update;
 select * into previous from public.aw_case_events e where e.complaint_id=case_id and e.request_id=aw_report_reply_v1.request_id;
 if found then
   if previous.kind<>'reporter_reply' or previous.message<>btrim(message) then raise exception 'Conflicting retry'; end if;
   return c.revision;
 end if;
 if c.complaint_id is null or c.status<>'More information required' or c.revision is distinct from expected_revision then raise exception 'Refresh report before replying'; end if;
 if coalesce(length(btrim(message)),0)<3 or length(message)>4000 or request_id is null then raise exception 'Reply required'; end if;
 insert into public.aw_case_events(complaint_id,actor_account,kind,message,request_id)
 values(case_id,public.aw_account_id(),'reporter_reply',btrim(message),request_id);
 update public.aw_cases set status='Under review',revision=revision+1 where complaint_id=case_id returning revision into c.revision;
 return c.revision;
end $$;

-- RPC-only surface. No new client can SELECT base tables, forge grants or edit audit.
do $$ declare t record; f record; begin
 for t in select tablename from pg_tables where schemaname='public' and tablename like 'aw\_%' escape '\' loop
   execute format('alter table public.%I enable row level security',t.tablename);
   execute format('revoke all on public.%I from public,anon,authenticated',t.tablename);
 end loop;
 for f in select p.oid::regprocedure as signature from pg_proc p join pg_namespace n on n.oid=p.pronamespace
 where n.nspname='public' and p.proname like 'aw\_%' escape '\' loop
   execute format('revoke all on function %s from public,anon,authenticated',f.signature);
 end loop;
end $$;
grant execute on function public.aw_workspace_v1(),public.aw_cases_v1(uuid),public.aw_notifications_v1(uuid),
 public.aw_route_case_v1(uuid,text,text),public.aw_case_action_v1(uuid,uuid,integer,text,text,uuid,uuid),
 public.aw_case_destinations_v1(uuid,uuid,text),
 public.aw_route_new_report_v1(uuid),
 public.aw_submit_report_v1(uuid,text,text,text,text,text),
 public.aw_jurisdictions_v1(),public.aw_admin_directory_v1(),public.aw_review_membership_v1(text,uuid,text,text,text[],text,text),
 public.aw_report_tracking_v1(uuid),public.aw_report_reply_v1(uuid,integer,text,uuid) to authenticated;
grant execute on function public.aw_bind_verified_identities_v1(jsonb,text,text) to service_role;
commit;
