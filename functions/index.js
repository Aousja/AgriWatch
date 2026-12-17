'use strict';

const { initializeApp } = require('firebase-admin/app');
const { getAuth } = require('firebase-admin/auth');
const { getFirestore } = require('firebase-admin/firestore');
const { getMessaging } = require('firebase-admin/messaging');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { logger } = require('firebase-functions');
const { onRequest } = require('firebase-functions/v2/https');
const { onUserCreated } = require('firebase-functions/v2/identity');
const { assignAuthenticatedBridgeClaim } = require('./auth-bridge');
const { verifyAccountPhone } = require('./verify-account-phone');
const { firestoreLog, runDroughtAlerts } = require('./drought-alerts');
const {
  handleReviewRequest,
  supabaseServiceRoleKey,
} = require('./approve-access-request');

initializeApp();

/**
 * Persist the Supabase-required role on every Firebase user created after
 * this function is deployed.
 *
 * Authentication event delivery is at-least-once, and setting the same
 * claim repeatedly is safe, so this handler is intentionally idempotent.
 */
exports.setAuthenticatedRoleOnUserCreated = onUserCreated(async (event) => {
  await assignAuthenticatedBridgeClaim(event, getAuth());
});

/**
 * Approves or rejects a shared access request after validating the Supabase
 * web-admin session. The browser supplies only requestId and action.
 */
exports.reviewAccessRequest = onRequest({
  cors: true,
  secrets: [supabaseServiceRoleKey],
}, handleReviewRequest);

// Stage independently; deploying this name does not replace the live endpoint.
exports.reviewAccessRequestStaging = onRequest({
  cors: true,
  secrets: [supabaseServiceRoleKey],
}, handleReviewRequest);

exports.verifyAccountPhone = onRequest({ secrets: [supabaseServiceRoleKey] }, verifyAccountPhone);

/**
 * Every morning, push a drought warning to each district whose pipeline
 * forecast is above normal. Each level is sent once per forecast month;
 * failed sends are retried on the next run.
 */
exports.sendDroughtAlerts = onSchedule({
  schedule: 'every day 08:00',
  timeZone: 'Asia/Karachi',
  timeoutSeconds: 300,
  retryCount: 0,
}, async () => {
  await runDroughtAlerts({
    messaging: getMessaging(),
    log: firestoreLog(getFirestore()),
    logger,
  });
});
