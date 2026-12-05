'use strict';
const test=require('node:test');
const assert=require('node:assert/strict');
const {bindVerifiedSessions, provisionVerifiedApplicant}=require('../identity-compatibility');
const claims={sub:'firebase-user',iss:'https://securetoken.google.com/agriwatch-pakistan',aud:'agriwatch-pakistan',role:'authenticated',firebase:{sign_in_provider:'phone'}};
function dependencies(){return {firebaseToken:'fixture-firebase',supabaseToken:'fixture-native',
 firebaseAuth:{verifyIdToken:async(token,revoked)=>{assert.equal(revoked,true);return claims;}},
 supabaseAuth:{getUser:async()=>({data:{user:{id:'native-user'}}})},
 rpc:async(name,args)=>{assert.equal(name,'aw_bind_verified_identities_v1');assert.equal(args.proofs.length,2);return {data:'canonical-user'};}};}
test('two provider-verified sessions resolve without minting a token or rewriting names',async()=>{
 assert.deepEqual(await bindVerifiedSessions(dependencies()),{accountId:'canonical-user'});
});
test('missing proof, revoked token and anonymous identities cannot bind',async()=>{
 await assert.rejects(bindVerifiedSessions({...dependencies(),supabaseToken:null}));
 await assert.rejects(bindVerifiedSessions({...dependencies(),firebaseAuth:{verifyIdToken:async()=>{throw Error('revoked');}}}));
 await assert.rejects(bindVerifiedSessions({...dependencies(),firebaseAuth:{verifyIdToken:async()=>({...claims,firebase:{sign_in_provider:'anonymous'}})}}));
 await assert.rejects(bindVerifiedSessions({...dependencies(),supabaseAuth:{getUser:async()=>({data:{user:{id:'x',is_anonymous:true}}})}}));
});
test('conflicting canonical bindings fail without automatic merge',async()=>{
 await assert.rejects(bindVerifiedSessions({...dependencies(),rpc:async()=>({error:{message:'conflict'}})}),/review required/);
});
test('institutional provisioning requires trusted web approval first',async()=>{
 let called=false;
 await assert.rejects(provisionVerifiedApplicant({...dependencies(),provider:'firebase',token:'fixture',
 verifyAdmin:async()=>{throw Error('denied');},rpc:async()=>{called=true;}}));
 assert.equal(called,false);
});
