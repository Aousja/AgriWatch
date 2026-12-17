'use strict';

const { getAuth } = require('firebase-admin/auth');
const { supabaseServiceRoleKey } = require('./approve-access-request');

const PHONE_PATTERN = /^\+923\d{9}$/;
const PROOF_MAX_AGE_SECONDS = 300;

async function verifyAccountPhone(req, res, {
  firebaseAuth = getAuth(),
  project = process.env.SUPABASE_URL,
  serviceKey = supabaseServiceRoleKey.value(),
  request = fetch,
  nowSeconds = () => Math.floor(Date.now() / 1000),
} = {}) {
  res.set('Cache-Control', 'no-store');
  if (req.method !== 'POST') return res.status(405).json({ error: 'method_not_allowed' });

  const supabaseToken = /^Bearer (\S+)$/.exec(req.get('authorization') || '')?.[1];
  const firebaseToken = req.body?.firebaseToken;
  if (!supabaseToken || typeof firebaseToken !== 'string' || firebaseToken.length > 8192) {
    return res.status(401).json({ error: 'verification_required' });
  }

  if (!project || !serviceKey) return res.status(503).json({ error: 'unavailable' });

  try {
    const accountResponse = await request(new URL('/auth/v1/user', project), {
      headers: { apikey: serviceKey, authorization: `Bearer ${supabaseToken}` },
      signal: AbortSignal.timeout(10000),
    });
    if (!accountResponse.ok) return res.status(401).json({ error: 'sign_in_required' });
    const account = await accountResponse.json();
    if (!account.id || account.is_anonymous) return res.status(401).json({ error: 'sign_in_required' });

    let proof;
    try {
      proof = await firebaseAuth.verifyIdToken(firebaseToken, true);
    } catch {
      return res.status(401).json({ error: 'verification_required' });
    }
    const now = nowSeconds();
    const phone = proof.phone_number;
    if (proof.firebase?.sign_in_provider !== 'phone' || !PHONE_PATTERN.test(phone || '')
        || !Number.isInteger(proof.auth_time) || proof.auth_time > now + 30
        || now - proof.auth_time > PROOF_MAX_AGE_SECONDS) {
      return res.status(401).json({ error: 'verification_required' });
    }

    const previousPhone = account.phone && `+${account.phone.replace(/^\+/, '')}`;
    if (previousPhone && previousPhone !== phone) {
      return res.status(409).json({ error: 'account_already_has_phone' });
    }
    const updated = await request(new URL(`/auth/v1/admin/users/${encodeURIComponent(account.id)}`, project), {
      method: 'PUT',
      headers: { apikey: serviceKey, authorization: `Bearer ${serviceKey}`, 'content-type': 'application/json' },
      body: JSON.stringify({ phone, phone_confirm: true }),
      signal: AbortSignal.timeout(10000),
    });
    if (!updated.ok) {
      const status = [409, 422].includes(updated.status) ? 409 : 503;
      return res.status(status).json({ error: status === 409 ? 'phone_unavailable' : 'unavailable' });
    }
    return res.json({ phone });
  } catch {
    return res.status(503).json({ error: 'unavailable' });
  }
}

module.exports = { verifyAccountPhone };
