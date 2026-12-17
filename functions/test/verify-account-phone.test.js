'use strict';

const assert = require('node:assert/strict');
const { test } = require('node:test');
const { verifyAccountPhone } = require('../verify-account-phone');

const phone = '+923001234567';

async function run({ account = { id: 'session-owner' }, provider = 'phone', age = 10, rejected = false } = {}) {
  const calls = [];
  const req = {
    method: 'POST',
    get: () => 'Bearer supabase-session',
    body: { firebaseToken: 'firebase-phone-proof', userId: 'client-id', phone: '+923002222222' },
  };
  const res = {
    code: 200,
    set() {},
    status(code) { this.code = code; return this; },
    json(body) { this.body = body; },
  };
  await verifyAccountPhone(req, res, {
    project: 'https://example.supabase.co',
    serviceKey: 'server-only',
    nowSeconds: () => 1000,
    firebaseAuth: {
      async verifyIdToken(token, checkRevoked) {
        assert.equal(token, 'firebase-phone-proof');
        assert.equal(checkRevoked, true);
        if (rejected) throw new Error('invalid token');
        return { firebase: { sign_in_provider: provider }, phone_number: phone, auth_time: 1000 - age };
      },
    },
    async request(url, options) {
      calls.push({ path: url.pathname, options });
      return calls.length === 1 ? { ok: true, json: async () => account } : { ok: true };
    },
  });
  return { calls, res };
}

test('verified phone is saved only on the authenticated Supabase account', async () => {
  const { calls, res } = await run();
  assert.equal(calls[0].options.headers.authorization, 'Bearer supabase-session');
  assert.equal(calls[1].path, '/auth/v1/admin/users/session-owner');
  assert.deepEqual(JSON.parse(calls[1].options.body), { phone, phone_confirm: true });
  assert.deepEqual(res.body, { phone });
});

test('stale or non-phone Firebase sign-ins never reach the Supabase admin API', async () => {
  for (const options of [{ age: 301 }, { provider: 'google.com' }, { rejected: true }]) {
    const { calls, res } = await run(options);
    assert.equal(res.code, 401);
    assert.equal(calls.length, 1);
  }
});

test('a verified phone cannot replace another phone on the account', async () => {
  const { calls, res } = await run({ account: { id: 'session-owner', phone: '923009876543' } });
  assert.equal(res.code, 409);
  assert.equal(calls.length, 1);
});
