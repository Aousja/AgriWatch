// Uses the existing local PostgreSQL WASM test installation; no live records.
const {PGlite}=require('../../.local/auth-report-tests/node_modules/@electric-sql/pglite');
const fs=require('node:fs');
const assert=require('node:assert/strict');
(async()=>{
 const directory=fs.mkdtempSync('.local/farm-db-test-');
 let db=new PGlite(directory);
 await db.exec(`create role anon; create role authenticated; create schema auth;
 create function auth.jwt() returns jsonb language sql stable as $$select current_setting('request.jwt.claims',true)::jsonb$$;
 create function auth.role() returns text language sql stable as $$select auth.jwt()->>'role'$$;
 grant usage on schema auth to authenticated,anon;`);
 for(const f of ['20261004_mobile_firebase_profiles.sql','20261203_farmer_workspace.sql','20261204_farmer_workspace_hardening.sql','20261205_farmer_workspace_retry.sql']) await db.exec(fs.readFileSync('supabase/migrations/'+f,'utf8'));
 await db.exec(`insert into mobile_firebase_profiles(firebase_uid,role) values('farmer-a','farmer'),('farmer-b','farmer'),('citizen','citizen');`);
 const claims=(uid,extra={})=>({sub:uid,iss:'https://securetoken.google.com/agriwatch-pakistan',aud:'agriwatch-pakistan',role:'authenticated',...extra});
 async function as(uid,fn,extra={}){await db.exec('set role authenticated');await db.query("select set_config('request.jwt.claims',$1,false)",[JSON.stringify(claims(uid,extra))]);try{return await fn()}finally{await db.exec('reset role')}}
 const fields=[{id:'field-a',name:'Test field',crop:'Wheat',area_acres:2}];
 const routines=[{field_id:'field-a',last_date:'2026-12-01',interval_days:7,method:'Manual',preferred_time:'06:00'}];
 const events=[{id:'event-a',field_id:'field-a',event_date:'2026-12-01',event_time:'06:00',method:'Manual',status:'completed'}];
 const save=(rev,f=fields,r=routines,e=events)=>db.query('select save_farmer_workspace($1,$2,$3,$4) as revision',[rev,JSON.stringify(f),JSON.stringify(r),JSON.stringify(e)]);
 const read=async()=> (await db.query('select read_farmer_workspace() as data')).rows[0].data;
 await as('farmer-a',async()=>{assert.equal((await save(0)).rows[0].revision,1);assert.equal((await read()).events.length,1);assert.equal((await save(0)).rows[0].revision,1);await assert.rejects(save(0,[],[],[]));await assert.rejects(save(1,fields,routines,[{...events[0],event_time:'99:99'}]));assert.equal((await read()).revision,1);await assert.rejects(db.query('select apply_farmer_workspace($1,$2,$3,$4)',[1,'[]','[]','[]']));});
 await as('farmer-b',async()=>{assert.equal((await read()).fields.length,0);assert.equal((await db.query("select * from farm_fields where owner_uid='farmer-a'")).rows.length,0);await assert.rejects(db.exec("update farm_fields set owner_uid='farmer-b'"));await assert.rejects(save(0,[],[],events));await save(0,[{...fields[0],area_acres:null}],[],[]);assert.equal((await read()).fields[0].area_acres,null);});
 await as('citizen',async()=>{await assert.rejects(read());await assert.rejects(save(0))});
 await as('farmer-a',()=>assert.rejects(read()),{iss:'https://untrusted.invalid'});
 await as('farmer-a',()=>assert.rejects(save(1)),{agriwatch_role:'admin'});
 await as('farmer-a',()=>assert.rejects(read()),{firebase:{sign_in_provider:'anonymous'}});
 await as('farmer-a',async()=>{
   for(const table of ['farmer_workspaces','farm_fields','irrigation_routines','irrigation_events']) {
     await assert.rejects(db.exec(`delete from ${table}`));
   }
   await assert.rejects(save(1,fields,routines,[{...events[0],event_date:'infinity'}]));
   await assert.rejects(db.exec("update mobile_firebase_profiles set role='farmer' where firebase_uid='citizen'"));
   assert.equal((await read()).revision,1);
 });
 await db.exec('set role anon');await assert.rejects(read());await db.exec('reset role');
 // Close the database and reopen its disk files, simulating a process restart.
 await db.close(); db=new PGlite(directory);
 // Independent request/session reads persisted records, then edits history.
 await as('farmer-a',async()=>{assert.equal((await read()).fields[0].id,'field-a');await save(1,fields,routines,[{...events[0],status:'skipped'}]);assert.equal((await read()).events[0].status,'skipped')});
 await db.exec("update mobile_firebase_profiles set role='citizen' where firebase_uid='farmer-a'");await as('farmer-a',()=>assert.rejects(read()));
 await db.exec("delete from mobile_firebase_profiles where firebase_uid='farmer-a'");assert.equal((await db.query('select * from irrigation_events')).rows.length,0);
 await db.close();console.log('PASS: migrations, persistence across requests, history updates, foreign-owner isolation, citizen/anonymous/issuer/role rejection, stale revision, rollback, revocation and cascade');
})().catch(e=>{console.error(e.message);process.exitCode=1});
