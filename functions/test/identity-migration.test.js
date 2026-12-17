'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const { planMigration, mapCsv, normalizePhone } = require('../identity-migration');

const sbUser = (id, extra) => ({ id, email: null, phone: null, ...extra });
const confirmed = '2026-01-01T00:00:00Z';

test('links by verified email and by verified phone', () => {
  const plan = planMigration(
    [
      { uid: 'f1', email: 'Ali@Example.com', emailVerified: true },
      { uid: 'f2', phoneNumber: '+92 300 1234567' },
    ],
    [
      sbUser('s1', { email: 'ali@example.com', email_confirmed_at: confirmed }),
      sbUser('s2', { phone: '923001234567', phone_confirmed_at: confirmed }),
    ],
  );
  assert.deepEqual(plan.map((p) => [p.action, p.supabaseUid, p.matchedBy]), [
    ['link', 's1', 'email'],
    ['link', 's2', 'phone'],
  ]);
});

test('never matches an unverified email; Google emails count as verified', () => {
  const plan = planMigration(
    [
      { uid: 'f1', email: 'a@x.pk', emailVerified: false },
      { uid: 'f2', email: 'b@x.pk', emailVerified: false, providerData: [{ providerId: 'google.com' }] },
    ],
    [sbUser('s1', { email: 'a@x.pk', email_confirmed_at: confirmed }), sbUser('s2', { email: 'b@x.pk', email_confirmed_at: confirmed })],
  );
  assert.equal(plan[0].action, 'review');
  assert.equal(plan[1].action, 'link');
});

test('creates a passwordless Supabase user carrying the Firebase uid in app_metadata', () => {
  const [step] = planMigration([{ uid: 'f9', phoneNumber: '+923001112223', displayName: 'Farmer' }], []);
  assert.equal(step.action, 'create');
  assert.equal(step.create.phone, '+923001112223');
  assert.equal(step.create.phone_confirm, true);
  assert.equal(step.create.password, undefined);
  assert.deepEqual(step.create.app_metadata, { firebase_uid: 'f9', migrated_from: 'firebase' });
});

test('conflicts, disabled and anonymous users go to manual review', () => {
  const plan = planMigration(
    [
      { uid: 'f1', email: 'a@x.pk', emailVerified: true, phoneNumber: '+923000000001' },
      { uid: 'f2', disabled: true, email: 'c@x.pk', emailVerified: true },
      { uid: 'f3' },
    ],
    [
      sbUser('s1', { email: 'a@x.pk', email_confirmed_at: confirmed }),
      sbUser('s2', { phone: '923000000001', phone_confirmed_at: confirmed }),
    ],
  );
  assert.deepEqual(plan.map((p) => p.action), ['review', 'review', 'review']);
});

test('one Supabase user is never mapped to two Firebase users; reruns skip mapped users', () => {
  const sb = [sbUser('s1', { email: 'a@x.pk', email_confirmed_at: confirmed })];
  const plan = planMigration(
    [
      { uid: 'f1', email: 'a@x.pk', emailVerified: true },
      { uid: 'f2', email: 'A@x.pk', emailVerified: true },
    ],
    sb,
  );
  assert.deepEqual(plan.map((p) => p.action), ['link', 'review']);
  const rerun = planMigration([{ uid: 'f1', email: 'a@x.pk', emailVerified: true }], sb, new Map([['f1', 's1']]));
  assert.equal(rerun[0].action, 'skip');
});

test('map CSV and phone normalisation', () => {
  assert.equal(normalizePhone('0300'), null);
  assert.equal(mapCsv([{ firebaseUid: 'f1', supabaseUid: 's1', matchedBy: 'email' }]), 'firebase_uid,supabase_uid,matched_by\nf1,s1,email\n');
});
