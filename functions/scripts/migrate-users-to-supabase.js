'use strict';

// Move Firebase Auth users to Supabase Auth (project gtbfmrefgwodphjurvdq).
// Dry run by default: reads both user lists and writes a plan; changes nothing.
//
//   SUPABASE_URL=https://<ref>.supabase.co SUPABASE_SERVICE_ROLE_KEY=... \
//   GOOGLE_APPLICATION_CREDENTIALS=<admin key json> \
//   node scripts/migrate-users-to-supabase.js [--apply] [--out <dir>]
//
// --apply creates the missing Supabase users (no password: Firebase hashes
// cannot be imported; users sign in with OTP / Google or set a new password)
// and writes rows into public.auth_identity_map. Never commit the keys or the
// output files: they contain personal data.

const fs = require('node:fs');
const path = require('node:path');
const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { planMigration, mapCsv } = require('../identity-migration');

const args = process.argv.slice(2);
const apply = args.includes('--apply');
const outDir = args.includes('--out') ? args[args.indexOf('--out') + 1] : 'migration-output';
const url = (process.env.SUPABASE_URL || '').replace(/\/$/, '');
const key = process.env.SUPABASE_SERVICE_ROLE_KEY || '';
if (!url || !key) {
  console.error('Set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY (environment only).');
  process.exit(2);
}
const headers = { apikey: key, Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' };

async function supabase(method, route, body) {
  const response = await fetch(`${url}${route}`, { method, headers: { ...headers, Prefer: 'return=representation' }, body: body ? JSON.stringify(body) : undefined });
  const text = await response.text();
  if (!response.ok) throw new Error(`${method} ${route} -> ${response.status}: ${text.slice(0, 300)}`);
  return text ? JSON.parse(text) : null;
}

async function firebaseUsers() {
  const users = [];
  let token;
  do {
    const page = await getAuth().listUsers(1000, token);
    users.push(...page.users.map((u) => u.toJSON()));
    token = page.pageToken;
  } while (token);
  return users;
}

async function supabaseUsers() {
  const users = [];
  for (let page = 1; ; page++) {
    const data = await supabase('GET', `/auth/v1/admin/users?page=${page}&per_page=1000`);
    const batch = data.users || [];
    users.push(...batch);
    if (batch.length < 1000) return users;
  }
}

async function existingMap() {
  const rows = await supabase('GET', '/rest/v1/auth_identity_map?select=firebase_uid,supabase_uid');
  return new Map(rows.map((r) => [r.firebase_uid, r.supabase_uid]));
}

async function main() {
  initializeApp();
  const [fb, sb, mapped] = await Promise.all([firebaseUsers(), supabaseUsers(), existingMap()]);
  const plan = planMigration(fb, sb, mapped);
  const count = (action) => plan.filter((p) => p.action === action).length;
  console.log(`Firebase users: ${fb.length}; Supabase users: ${sb.length}; already mapped: ${mapped.size}`);
  console.log(`link: ${count('link')}, create: ${count('create')}, review: ${count('review')}, skip: ${count('skip')}`);

  fs.mkdirSync(outDir, { recursive: true });
  const review = plan.filter((p) => p.action === 'review').map((p) => `${p.firebaseUid},${p.reason}`);
  fs.writeFileSync(path.join(outDir, 'review.csv'), `firebase_uid,reason\n${review.join('\n')}\n`);
  if (!apply) {
    console.log(`Dry run. Review ${path.join(outDir, 'review.csv')}, then rerun with --apply.`);
    return;
  }

  const done = [];
  for (const step of plan) {
    try {
      if (step.action === 'create') {
        const created = await supabase('POST', '/auth/v1/admin/users', step.create);
        step.supabaseUid = created.id;
      }
      if (step.action === 'create' || step.action === 'link') {
        await supabase('POST', '/rest/v1/auth_identity_map?on_conflict=firebase_uid', {
          firebase_uid: step.firebaseUid, supabase_uid: step.supabaseUid, matched_by: step.matchedBy,
        });
        done.push(step);
      }
    } catch (error) {
      console.error(`Failed for ${step.firebaseUid}: ${error.message}`);
    }
  }
  fs.writeFileSync(path.join(outDir, 'identity_map.csv'), mapCsv([...plan.filter((p) => p.action === 'skip'), ...done]));
  console.log(`Mapped ${done.length} users. identity_map.csv is for the API cutover scripts.`);
}

main().catch((error) => {
  console.error(error.message);
  process.exit(1);
});
