'use strict';

// Pure planning logic for moving Firebase Auth users to Supabase Auth.
// See AgriWatch_web/docs/migration/AUTH_MIGRATION.md. No network calls here.

const normalizeEmail = (value) =>
  typeof value === 'string' && value.trim() ? value.trim().toLowerCase() : null;

// Pakistani numbers in E.164 (+92XXXXXXXXXX); Supabase stores phones without "+".
const normalizePhone = (value) => {
  if (typeof value !== 'string') return null;
  const digits = value.replace(/\D/g, '');
  return digits.length >= 10 ? digits : null;
};

const providerIds = (user) => (user.providerData || []).map((p) => p.providerId);

// An email proves ownership only when Firebase verified it (or Google issued it).
const trustedEmail = (user) => {
  const email = normalizeEmail(user.email);
  if (!email) return null;
  return user.emailVerified || providerIds(user).includes('google.com') ? email : null;
};

function indexSupabaseUsers(users) {
  const byEmail = new Map();
  const byPhone = new Map();
  for (const user of users) {
    const email = normalizeEmail(user.email);
    if (email && user.email_confirmed_at) byEmail.set(email, user);
    const phone = normalizePhone(user.phone);
    if (phone && user.phone_confirmed_at) byPhone.set(phone, user);
  }
  return { byEmail, byPhone };
}

/**
 * Decide, for each Firebase user, whether to link an existing Supabase user,
 * create a new one, or leave it for manual review.
 * Returns [{ firebaseUid, action: 'link'|'create'|'review'|'skip', supabaseUid?, matchedBy?, reason?, create? }]
 */
function planMigration(firebaseUsers, supabaseUsers, existingMap = new Map()) {
  const { byEmail, byPhone } = indexSupabaseUsers(supabaseUsers);
  const claimed = new Map([...existingMap.values()].map((uid) => [uid, true]));
  const plan = [];
  for (const user of firebaseUsers) {
    const firebaseUid = user.uid;
    if (existingMap.has(firebaseUid)) {
      plan.push({ firebaseUid, action: 'skip', supabaseUid: existingMap.get(firebaseUid), reason: 'already mapped' });
      continue;
    }
    if (user.disabled) {
      plan.push({ firebaseUid, action: 'review', reason: 'disabled in Firebase' });
      continue;
    }
    const email = trustedEmail(user);
    const phone = normalizePhone(user.phoneNumber);
    if (!email && !phone) {
      plan.push({
        firebaseUid,
        action: 'review',
        reason: normalizeEmail(user.email) ? 'email not verified in Firebase' : 'no email or phone (anonymous?)',
      });
      continue;
    }
    const emailMatch = email ? byEmail.get(email) : undefined;
    const phoneMatch = phone ? byPhone.get(phone) : undefined;
    if (emailMatch && phoneMatch && emailMatch.id !== phoneMatch.id) {
      plan.push({ firebaseUid, action: 'review', reason: 'email and phone belong to different Supabase users' });
      continue;
    }
    const match = emailMatch || phoneMatch;
    if (match) {
      if (claimed.has(match.id)) {
        plan.push({ firebaseUid, action: 'review', reason: 'Supabase user already mapped to another Firebase user' });
        continue;
      }
      claimed.set(match.id, true);
      plan.push({ firebaseUid, action: 'link', supabaseUid: match.id, matchedBy: emailMatch ? 'email' : 'phone' });
      continue;
    }
    plan.push({
      firebaseUid,
      action: 'create',
      matchedBy: 'created',
      create: {
        ...(email ? { email, email_confirm: true } : {}),
        ...(phone ? { phone: `+${phone}`, phone_confirm: true } : {}),
        user_metadata: user.displayName ? { full_name: user.displayName } : {},
        // app_metadata is server-only (users cannot edit it), so it is safe to keep the old id.
        app_metadata: { firebase_uid: firebaseUid, migrated_from: 'firebase' },
      },
    });
  }
  return plan;
}

const csvCell = (value) => {
  const text = value == null ? '' : String(value);
  return /[",\n]/.test(text) ? `"${text.replace(/"/g, '""')}"` : text;
};

function mapCsv(rows) {
  const lines = ['firebase_uid,supabase_uid,matched_by'];
  for (const row of rows) lines.push([row.firebaseUid, row.supabaseUid, row.matchedBy].map(csvCell).join(','));
  return `${lines.join('\n')}\n`;
}

module.exports = { normalizeEmail, normalizePhone, trustedEmail, planMigration, mapCsv };
