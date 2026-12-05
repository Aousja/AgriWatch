'use strict';

const FIREBASE_ISSUER = 'https://securetoken.google.com/agriwatch-pakistan';
const SUPABASE_ISSUER = 'https://gtbfmrefgwodphjurvdq.supabase.co/auth/v1';

// Server-side adapter only. No JWT minting, account creation, email matching or
// service credential in a client. Authentication middleware must supply tokens
// over HTTPS and must not log them. This module is not deployed automatically.
async function verifiedFirebase(token, firebaseAuth) {
  const claims = await firebaseAuth.verifyIdToken(token, true);
  if (!claims.sub || claims.iss !== FIREBASE_ISSUER || claims.aud !== 'agriwatch-pakistan'
      || claims.firebase?.sign_in_provider === 'anonymous'
      || claims.role !== 'authenticated') throw new Error('Unsupported Firebase identity');
  return { issuer: FIREBASE_ISSUER, subject: claims.sub };
}

async function verifiedSupabase(token, supabaseAuth) {
  // getUser validates with the configured Project A Auth service; never decode
  // an unverified JWT and use its sub as a binding proof.
  const { data, error } = await supabaseAuth.getUser(token);
  if (error || !data?.user?.id || data.user.is_anonymous) throw new Error('Invalid native Supabase session');
  return { issuer: SUPABASE_ISSUER, subject: data.user.id };
}

async function bindVerifiedSessions({ firebaseToken, supabaseToken, firebaseAuth, supabaseAuth, rpc }) {
  if (!firebaseToken || !supabaseToken) throw new Error('Proof of both existing sessions is required');
  const proofs = await Promise.all([
    verifiedFirebase(firebaseToken, firebaseAuth), verifiedSupabase(supabaseToken, supabaseAuth),
  ]);
  const { data, error } = await rpc('aw_bind_verified_identities_v1', {
    proofs, requested_type: 'citizen', verifier: 'dual-provider-session-verification-v1',
  });
  if (error) throw new Error('Identity conflict or binding unavailable; review required');
  // Existing canonical account type and memberships are never modified by linking.
  return { accountId: data };
}

// Used only inside the existing protected approval service, after its admin
// check and request/organization verification. Client fields cannot set roles.
async function provisionVerifiedApplicant({ token, provider, firebaseAuth, supabaseAuth, rpc, verifyAdmin, adminToken }) {
  await verifyAdmin(adminToken);
  if (!['firebase','supabase'].includes(provider)) throw new Error('Unsupported provider');
  const proof = provider === 'firebase' ? await verifiedFirebase(token, firebaseAuth)
    : await verifiedSupabase(token, supabaseAuth);
  const { data, error } = await rpc('aw_bind_verified_identities_v1', {
    proofs: [proof], requested_type: 'authority', verifier: 'verified-institutional-approval-v1',
  });
  if (error) throw new Error('Applicant identity provisioning failed');
  // This prepares identity only: membership stays inactive until explicit approval.
  return { accountId: data };
}

module.exports = { verifiedFirebase, verifiedSupabase, bindVerifiedSessions, provisionVerifiedApplicant };
