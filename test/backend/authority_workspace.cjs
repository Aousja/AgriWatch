// Isolated PostgreSQL integration tests. Never contacts a hosted project.
const {PGlite}=require('../../.local/auth-report-tests/node_modules/@electric-sql/pglite');
const assert=require('node:assert/strict');
const {readFileSync}=require('node:fs');
const {assemble,deployment,rollback}=require('../../scripts/project_a_rollout.cjs');
(async()=>{
 const db=new PGlite();
 await db.exec(`create role anon; create role authenticated; create role service_role;
 create schema auth; create function auth.jwt() returns jsonb language sql stable as $$select current_setting('request.jwt.claims',true)::jsonb$$;
 create table auth.users(id uuid primary key);
 grant usage on schema auth to authenticated,anon;
 create table complaints(id uuid primary key default gen_random_uuid(),
 ref text unique not null default ('CMP-' || upper(substr(replace(gen_random_uuid()::text,'-',''),1,12))),
 firebase_uid text,user_id uuid,reporter_name text,reporter_role text,
 category text,district text,description text,status text not null default 'Under Review',
 created_at timestamptz default now());
 alter table complaints enable row level security;
 create table access_requests(id uuid primary key, firebase_uid text,status text not null);
 alter table access_requests enable row level security;
 create table mobile_firebase_profiles(firebase_uid text primary key, role text not null, name text);
 alter table mobile_firebase_profiles enable row level security;
 create table farmer_fields(id uuid primary key default gen_random_uuid(),user_id uuid not null,field_name text not null);
 alter table farmer_fields enable row level security;
 create function is_agriwatch_admin(candidate uuid) returns boolean language sql as
 $$select candidate='90000000-0000-4000-8000-000000000001'::uuid$$;
 create function agriwatch_complaints_web_uid_v1() returns uuid language sql as
 $$select case when auth.jwt()->>'iss'='https://gtbfmrefgwodphjurvdq.supabase.co/auth/v1' then (auth.jwt()->>'sub')::uuid end$$;
 create function agriwatch_report_pdma_read_v1(uuid,text,timestamptz) returns boolean language sql as $$select false$$;
 grant select on complaints to authenticated;
 create policy "M08 complaint owner admin or assigned PDMA read" on complaints for select to authenticated
 using (public.is_agriwatch_admin(public.agriwatch_complaints_web_uid_v1())
   or (firebase_uid is null and user_id=public.agriwatch_complaints_web_uid_v1())
   or (user_id is null and firebase_uid=auth.jwt()->>'sub' and auth.jwt()->>'iss'='https://securetoken.google.com/agriwatch-pakistan'));
 insert into complaints(ref,firebase_uid,reporter_name,category,district) values
 ('CMP-LEGACY','legacy-owner','Legacy Person','Crop Damage','Lahore');
 insert into farmer_fields(user_id,field_name) values('80000000-0000-4000-8000-000000000001','Native legacy field');
 insert into mobile_firebase_profiles values('legacy-owner','farmer','Legacy Person'),('pilot-farm','farmer','Demo Farmer');`);
 const legacy = async()=> (await db.query(`select
   (select to_jsonb(c) from complaints c where ref='CMP-LEGACY') complaint,
   (select to_jsonb(f) from farmer_fields f limit 1) field,
   (select to_jsonb(p) from mobile_firebase_profiles p where firebase_uid='legacy-owner') profile,
   (select qual from pg_policies where tablename='complaints' and policyname='M08 complaint owner admin or assigned PDMA read') policy`)).rows[0];
 const before=await legacy();
 await db.exec(assemble(deployment));
 assert.deepEqual(await legacy(),before);
 const postflight=readFileSync('supabase/rollout/project_a_verify.sql','utf8');
 const verified=(await db.query(postflight)).rows[0];
 for(const k of ['enrolled_subject_scopes','canonical_bindings','authority_cases','mobile_workspaces']) assert.equal(Number(verified[k]),0);
 for(const k of ['public_enrollment_access','service_enrollment_access','direct_farm_writes','anonymous_authority_rpc','public_binding_rpc']) assert.equal(verified[k],false);
 for(const k of ['new_table_rls','service_binding_rpc']) assert.equal(verified[k],true);
 await assert.rejects(db.exec(assemble(deployment)),/unmodified/);
 await db.exec('rollback');
 const fb='https://securetoken.google.com/agriwatch-pakistan',native='https://gtbfmrefgwodphjurvdq.supabase.co/auth/v1';
 const bind=async(proofs)=> (await db.query('select aw_bind_verified_identities_v1($1,$2,$3) id',[JSON.stringify(proofs),'authority','local-test-verifier'])).rows[0].id;
 await assert.rejects(bind([{issuer:fb,subject:'legacy-owner'}]),/not enrolled/);
 for (const subject of ['officer','ngo','outsider','reporter']) {
   await db.query("insert into aw_pilot_subjects(issuer,subject,scope,expires_at) values($1,$2,'authority',now()+interval '1 day')",[fb,subject]);
 }
 await db.query("insert into aw_pilot_subjects(issuer,subject,scope,expires_at) values($1,'00000000-0000-4000-8000-000000000001','authority',now()+interval '1 day'),($1,'90000000-0000-4000-8000-000000000001','authority_admin',now()+interval '1 day'),($2,'pilot-farm','farm',now()+interval '1 day')",[native,fb]);
 const officer=await bind([{issuer:fb,subject:'officer'},{issuer:native,subject:'00000000-0000-4000-8000-000000000001'}]);
 assert.equal(await bind([{issuer:fb,subject:'officer'}]),officer);
 const ngo=await bind([{issuer:fb,subject:'ngo'}]);
 const outsider=await bind([{issuer:fb,subject:'outsider'}]);
 await assert.rejects(bind([{issuer:fb,subject:'officer'},{issuer:fb,subject:'ngo'}]));
 await assert.rejects(bind([{issuer:'https://attacker.invalid',subject:'officer'}]));
 await db.exec(`insert into aw_organizations(id,name,kind,verified,active) values
 ('10000000-0000-4000-8000-000000000001','Agriculture','government',true,true),
 ('10000000-0000-4000-8000-000000000002','Relief partner','ngo',true,true);
 insert into aw_jurisdictions values('punjab-lahore','Punjab','Lahore'),('punjab-multan','Punjab','Multan');`);
 const member='20000000-0000-4000-8000-000000000001',ngoMember='20000000-0000-4000-8000-000000000002';
 await db.query(`insert into aw_memberships(id,account_id,organization_id,jurisdiction_id,capabilities,active,approved_by)
 values($1,$2,'10000000-0000-4000-8000-000000000001','punjab-lahore',
 '{case.read,case.review,case.respond,case.resolve,case.close,case.route,case.refer,case.escalate,case.oversight}',true,'test'),
 ($3,$4,'10000000-0000-4000-8000-000000000002','punjab-lahore','{case.read,case.review,case.respond,case.oversight}',true,'test')`,[member,officer,ngoMember,ngo]);
 const caseA='30000000-0000-4000-8000-000000000001',caseB='30000000-0000-4000-8000-000000000002';
 await db.query(`insert into complaints(id,ref,firebase_uid,category,district,description) values
 ($1,'CMP-EXISTING-A','reporter','Crop Damage','Lahore','Recorded crop damage'),
 ($2,'CMP-EXISTING-B','reporter','Water shortage','Lahore','Recorded water shortage')`,[caseA,caseB]);
 await db.query(`insert into aw_routing_rules(category,jurisdiction_id,recipient_membership,active,direct_assignment)
 values('crop_damage','punjab-lahore',$1,true,true),('irrigation','punjab-lahore',$1,true,true),
 ('drinking_water','punjab-lahore',$2,true,true)`,[member,ngoMember]);
 async function as(sub,fn,extra={}){
   await db.exec('set role authenticated');
   await db.query("select set_config('request.jwt.claims',$1,false)",[JSON.stringify({sub,iss:fb,aud:'agriwatch-pakistan',role:'authenticated',firebase:{sign_in_provider:'phone'},...extra})]);
   try{return await fn();}finally{await db.exec('reset role');}
 }
 const rpc=async(name,args=[])=> (await db.query(`select ${name}(${args.map((_,i)=>'$'+(i+1)).join(',')}) result`,args)).rows[0].result;
 await as('legacy-owner',async()=>{
   assert.equal((await db.query("select count(*)::int n from complaints where ref='CMP-LEGACY'")).rows[0].n,1);
   await assert.rejects(rpc('aw_route_new_report_v1',[before.complaint.id]),/owner required/);
   await assert.rejects(rpc('read_farmer_workspace'),/Enrolled Firebase farmer required/);
   await assert.rejects(rpc('aw_submit_report_v1',['40000000-0000-4000-8000-000000000100','crop_damage','punjab-lahore','Legacy reporter cannot enter the pilot.','Legacy Person','farmer']));
 });
 await as('pilot-farm',async()=>{
   const inputs=[0,JSON.stringify([{id:'demo-field',name:'Demo field',crop:'Wheat',area_acres:null}]),'[]','[]'];
   assert.equal(Number(await rpc('save_farmer_workspace',inputs)),1);
   assert.equal(Number(await rpc('save_farmer_workspace',inputs)),1);
   assert.equal((await rpc('read_farmer_workspace')).fields[0].id,'demo-field');
   await assert.rejects(db.exec("update aw_pilot_subjects set enabled=true"));
 });
 const rows=()=>rpc('aw_cases_v1',[member]);
 await as('officer',async()=>{
   assert.equal((await rpc('aw_workspace_v1')).memberships.length,1);
   await assert.rejects(db.query('select * from aw_identities'));
   await assert.rejects(bind([{issuer:fb,subject:'forged'}]));
   await assert.rejects(db.exec("insert into aw_accounts(account_type) values('authority')"));
 });
 await as('00000000-0000-4000-8000-000000000001',async()=>{
   assert.equal((await rpc('aw_workspace_v1')).memberships[0].id,member);
 },{iss:native,aud:'authenticated'});
 await as('officer',async()=>assert.equal((await rpc('aw_workspace_v1')).memberships.length,0),{iss:'https://attacker.invalid'});
 await as('officer',async()=>assert.equal((await rpc('aw_workspace_v1')).memberships.length,0),{firebase:{sign_in_provider:'anonymous'}});
 await as('reporter',async()=>{
   assert.equal((await rpc('aw_route_new_report_v1',[caseA])).status,'Assigned');
   assert.equal((await rpc('aw_route_case_v1',[caseB,'drinking_water','punjab-lahore'])).status,'Pending assignment');
   assert.equal((await rpc('aw_route_case_v1',[caseA,'crop_damage','punjab-lahore'])).status,'Assigned');
 });
 await as('outsider',async()=>{assert.equal((await rows()).length,0);await assert.rejects(rpc('aw_report_tracking_v1',[caseA]));});
 await as('ngo',async()=>{assert.equal((await rpc('aw_cases_v1',[ngoMember])).length,0);assert.equal((await db.query('select * from complaints')).rows.length,0);});
 const action=(kind,rev,key,note='Recorded action',dest=null,who=member)=>rpc('aw_case_action_v1',[caseA,who,rev,kind,note,key,dest]);
 const key=i=>'40000000-0000-4000-8000-'+String(i).padStart(12,'0');
 await as('officer',async()=>{
   assert.equal((await rows()).length,2); // assigned plus authorized fallback queue
   assert.equal((await rows())[0].ref,'CMP-EXISTING-A');
   assert.equal(await action('review',0,key(1)),1);
   assert.equal(await action('review',0,key(1)),1); // exact retry
   await assert.rejects(action('respond',0,key(2))); // stale revision
   await assert.rejects(action('resolve',1,key(1))); // conflicting retry
   assert.equal(await action('request_information',1,key(3),'Please describe the damage'),2);
 });
 await as('reporter',async()=>{
   const tracking=await rpc('aw_report_tracking_v1',[caseA]);
   assert.equal(tracking.status,'More information required');
   assert.equal(tracking.events.at(-1).message,'Please describe the damage');
   assert.equal(await rpc('aw_report_reply_v1',[caseA,2,'The field is affected',key(4)]),3);
 });
 await as('officer',async()=>{
   assert.equal(await action('refer',3,key(5),'Relief assistance review',ngoMember),4);
 });
 await as('ngo',async()=>{
   const visible=await rpc('aw_cases_v1',[ngoMember]);assert.equal(visible.length,1);
   assert.equal(visible[0].transfer_to_me,true);
   await assert.rejects(action('respond',4,key(6),'Not yet assigned',null,ngoMember));
   assert.equal(await action('accept_transfer',4,key(7),'Accepted for assistance',null,ngoMember),5);
   await assert.rejects(action('resolve',5,key(8),'No resolve permission',null,ngoMember));
 });
 await db.query('update aw_memberships set active=false where id=$1',[ngoMember]);
 await as('ngo',async()=>{assert.equal((await rpc('aw_cases_v1',[ngoMember])).length,0);assert.equal((await rpc('aw_notifications_v1',[ngoMember])).length,0);});
 await as('reporter',async()=>assert.equal((await rpc('aw_report_tracking_v1',[caseA])).status,'Pending assignment'));
 const request='50000000-0000-4000-8000-000000000001';
 await db.query("insert into access_requests(id,firebase_uid,status) values($1,'outsider','pending')",[request]);
 const review=()=>rpc('aw_review_membership_v1',[request,'10000000-0000-4000-8000-000000000001','punjab-multan','Department representative',['case.read','case.review'],'approve','Verified organizational request']);
 await as('outsider',()=>assert.rejects(review()));
 await as('00000000-0000-4000-8000-000000000001',()=>assert.rejects(review()),{iss:native,aud:'authenticated'});
 await as('90000000-0000-4000-8000-000000000001',async()=>{
   const approved=await review();assert.ok(approved);
   assert.equal((await rpc('aw_admin_directory_v1')).memberships.find(item=>item.id===approved).request_ref,request);
   await rpc('aw_review_membership_v1',[request,'10000000-0000-4000-8000-000000000001','punjab-multan','',[],'revoke','Verified access revoked']);
 },{iss:native,aud:'authenticated'});
 assert.equal((await db.query('select count(*)::int n from aw_membership_reviews')).rows[0].n,2);
 await as('outsider',async()=>assert.equal((await rpc('aw_workspace_v1')).memberships.length,0));
 await as('outsider',()=>assert.rejects(rpc('aw_admin_directory_v1')));
 const submission=[key(20),'crop_damage','punjab-lahore','The crop was damaged by drought.','Test Reporter','farmer'];
 let newReport;
 let irrigation;
 await as('reporter',async()=>{
   newReport=await rpc('aw_submit_report_v1',submission);
   assert.match(newReport.ref,/^CMP-/);
   assert.equal((await rpc('aw_submit_report_v1',submission)).id,newReport.id);
   await assert.rejects(rpc('aw_submit_report_v1',[...submission.slice(0,3),'Different description',...submission.slice(4)]));
   assert.equal((await rpc('aw_report_tracking_v1',[newReport.id])).status,'Assigned');
 });
 await as('officer',async()=>{
   const act=(revision,kind,requestId,message)=>rpc('aw_case_action_v1',[newReport.id,member,revision,kind,message,requestId,null]);
   await assert.rejects(act(null,'review',key(21),'Start investigation'));
   assert.equal(await act(0,'review',key(21),'Start investigation'),1);
   assert.equal(await act(1,'request_information',key(22),'What acreage was affected?'),2);
 });
 await as('reporter',async()=>{
   const args=[newReport.id,2,'Two acres were affected',key(26)];
   assert.equal(await rpc('aw_report_reply_v1',args),3);
   assert.equal(await rpc('aw_report_reply_v1',args),3);
 });
 await as('officer',async()=>{
   const act=(revision,kind,requestId,message)=>rpc('aw_case_action_v1',[newReport.id,member,revision,kind,message,requestId,null]);
   assert.match((await rows()).find(row=>row.id===newReport.id).ref,/^CMP-[0-9A-F]{12}$/);
   assert.equal(await act(3,'respond',key(27),'Investigation complete'),4);
   assert.equal(await act(4,'resolve',key(23),'Damage assessed'),5);
   assert.equal(await act(5,'close',key(24),'Case closed'),6);
 });
 await as('reporter',async()=>{
   const tracking=await rpc('aw_report_tracking_v1',[newReport.id]);
   assert.equal(tracking.status,'Closed');
   assert.ok(tracking.events.some(event=>event.message==='Investigation complete'));
   irrigation=await rpc('aw_submit_report_v1',[key(25),'irrigation','punjab-lahore','The canal has been dry for weeks.','Test Reporter','farmer']);
   assert.equal(irrigation.category,'Irrigation Shortage');
   assert.equal((await rpc('aw_report_tracking_v1',[irrigation.id])).status,'Assigned');
 });
 const crossDistrict='20000000-0000-4000-8000-000000000003';
 await db.query(`insert into aw_memberships(id,account_id,organization_id,jurisdiction_id,capabilities,active,approved_by)
 values($1,$2,'10000000-0000-4000-8000-000000000002','punjab-multan','{case.read,case.review,case.escalation.receive}',true,'test')`,[crossDistrict,outsider]);
 const escalate=()=>rpc('aw_case_action_v1',[irrigation.id,member,0,'escalate','Requires wider coordination',key(28),crossDistrict]);
 // An NGO cross-district target remains ineligible even with an escalation capability.
 await as('officer',()=>assert.rejects(escalate()));
 await db.exec("insert into aw_organizations(id,name,kind,verified,active) values('10000000-0000-4000-8000-000000000003','Regional government','government',true,true)");
 await db.query("update aw_memberships set organization_id='10000000-0000-4000-8000-000000000003' where id=$1",[crossDistrict]);
 await as('outsider',async()=>assert.equal((await rpc('aw_cases_v1',[crossDistrict])).length,0));
 await as('officer',async()=>assert.equal(await escalate(),1));
 await as('outsider',async()=>{
   const visible=await rpc('aw_cases_v1',[crossDistrict]);
   assert.equal(visible.length,1);
   assert.equal(visible[0].ref,irrigation.ref);
   assert.equal(visible[0].transfer_to_me,true);
 });
 await db.query("update aw_pilot_subjects set expires_at=now()-interval '1 second' where issuer=$1 and subject='outsider'",[fb]);
 await as('outsider',async()=>assert.equal((await rpc('aw_cases_v1',[crossDistrict])).length,0));
 await db.exec('set role anon');await assert.rejects(rpc('aw_workspace_v1'));await db.exec('reset role');
 assert.equal((await db.query('select ref from complaints where id=$1',[caseA])).rows[0].ref,'CMP-EXISTING-A');
 assert.equal((await db.query('select count(*)::int n from aw_accounts')).rows[0].n,3);
 await db.exec(assemble(rollback));
 await as('officer',()=>assert.rejects(rpc('aw_workspace_v1')));
 await as('pilot-farm',()=>assert.rejects(rpc('read_farmer_workspace')));
 assert.deepEqual(await legacy(),before);
 assert.equal((await db.query('select count(*)::int n from complaints')).rows[0].n,5);
 assert.equal((await db.query('select count(*)::int n from farm_fields')).rows[0].n,1);
 assert.ok((await db.query('select count(*)::int n from aw_case_events')).rows[0].n>0);
 await db.close();console.log('PASS: identity compatibility, conflict rejection, RPC isolation, routing/fallback, NGO scope, transitions, retry/revision, tracking, transfer and revocation');
})().catch(error=>{console.error(error);process.exitCode=1;});
