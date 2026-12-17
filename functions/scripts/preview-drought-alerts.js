'use strict';

/**
 * Shows which drought alerts the daily function would send right now,
 * using the live pipeline. Sends nothing and needs no credentials.
 *
 *   node scripts/preview-drought-alerts.js
 */
const { runDroughtAlerts } = require('../drought-alerts');

runDroughtAlerts({ dryRun: true, logger: { info: console.log, warn() {}, error: console.error } })
  .then((summary) => {
    for (const alert of summary.alerts) {
      console.log(`\n[${alert.level}] ${alert.message.topic}`);
      console.log(alert.message.notification.title);
      console.log(alert.message.notification.body);
    }
  })
  .catch((error) => {
    console.error(error);
    process.exitCode = 1;
  });
