'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const { alertFor, districtTopic, runDroughtAlerts } = require('../drought-alerts');

const forecast = (level, { locId = 'DIST_PK301', name = 'Faisalabad', month = '2026-12-01', p = 0.41 } = {}) => ({
  location: { loc_id: locId, name, level: 'district' },
  rainfall_drought_forecast: {
    target_month: month, warning_level: level, p_drought: p, forecast_status: 'RESEARCH_PROTOTYPE',
  },
});

test('topic matches the app: district_<pipeline id>', () => {
  assert.equal(districtTopic('DIST_PK501'), 'district_dist_pk501');
});

test('normal districts get no alert', () => {
  assert.equal(alertFor(forecast('normal')), null);
});

test('a drought warning is sent to the district topic in English and Urdu', () => {
  const alert = alertFor(forecast('drought'));
  assert.equal(alert.message.topic, 'district_dist_pk301');
  assert.match(alert.message.notification.title, /^Drought warning: Faisalabad/);
  assert.match(alert.message.notification.body, /December 2026: 41% chance of drought/);
  assert.match(alert.message.notification.body, /دسمبر 2026/);
  assert.equal(alert.message.data.warning_level, 'drought');
  // FCM data values must all be strings.
  for (const value of Object.values(alert.message.data)) assert.equal(typeof value, 'string');
});

test('a level is sent once per month; only a rise is sent again', () => {
  assert.equal(alertFor(forecast('drought'), 1), null);
  assert.equal(alertFor(forecast('drought'), 2), null);
  assert.equal(alertFor(forecast('severe'), 1).level, 'severe');
});

function fakePipeline(forecasts, failing = []) {
  return async (url) => {
    const ok = (body) => ({ ok: true, status: 200, json: async () => body });
    if (url.endsWith('/locations')) {
      return ok(forecasts.map((f) => ({ ...f.location }))
        .concat([{ loc_id: 'TEH_X', level: 'tehsil', name: 'ignored' }]));
    }
    const id = decodeURIComponent(url.split('/forecast/')[1]);
    if (failing.includes(id)) return { ok: false, status: 500, json: async () => ({}) };
    return ok(forecasts.find((f) => f.location.loc_id === id));
  };
}

const quiet = { info() {}, warn() {}, error() {} };

function memoryLog() {
  const rows = new Map();
  return {
    rows,
    async sentRank(locId, month) { return rows.get(`${locId}_${month}`) || 0; },
    async record(alert) { rows.set(`${alert.locId}_${alert.targetMonth}`, alert.rank); },
  };
}

test('a run sends due alerts, records them, and skips them next time', async () => {
  const forecasts = [
    forecast('drought', { locId: 'DIST_A', name: 'A' }),
    forecast('normal', { locId: 'DIST_B', name: 'B' }),
    forecast('severe', { locId: 'DIST_C', name: 'C' }),
  ];
  const sent = [];
  const messaging = { send: async (m) => { sent.push(m.topic); return `id-${sent.length}`; } };
  const log = memoryLog();
  const fetchImpl = fakePipeline(forecasts);

  const first = await runDroughtAlerts({ messaging, log, fetchImpl, logger: quiet });
  assert.equal(first.districts, 3);
  assert.deepEqual(sent.sort(), ['district_dist_a', 'district_dist_c']);
  assert.equal(first.sent, 2);

  const second = await runDroughtAlerts({ messaging, log, fetchImpl, logger: quiet });
  assert.equal(second.sent, 0);
  assert.equal(sent.length, 2);
});

test('a failed send is not recorded, so the next run retries it', async () => {
  const forecasts = [forecast('drought', { locId: 'DIST_A', name: 'A' })];
  const log = memoryLog();
  const fetchImpl = fakePipeline(forecasts);
  const failing = { send: async () => { throw new Error('FCM down'); } };
  const first = await runDroughtAlerts({ messaging: failing, log, fetchImpl, logger: quiet });
  assert.equal(first.failedSends, 1);
  assert.equal(log.rows.size, 0);

  const sent = [];
  const working = { send: async (m) => { sent.push(m.topic); return 'id'; } };
  await runDroughtAlerts({ messaging: working, log, fetchImpl, logger: quiet });
  assert.deepEqual(sent, ['district_dist_a']);
});

test('an unavailable forecast does not stop the other districts', async () => {
  const forecasts = [
    forecast('drought', { locId: 'DIST_A', name: 'A' }),
    forecast('drought', { locId: 'DIST_B', name: 'B' }),
  ];
  const sent = [];
  const summary = await runDroughtAlerts({
    messaging: { send: async (m) => { sent.push(m.topic); return 'id'; } },
    log: memoryLog(),
    fetchImpl: fakePipeline(forecasts, ['DIST_A']),
    logger: quiet,
  });
  assert.equal(summary.failedForecasts, 1);
  assert.deepEqual(sent, ['district_dist_b']);
});

test('dry run sends and records nothing', async () => {
  let sends = 0;
  const log = memoryLog();
  const summary = await runDroughtAlerts({
    messaging: { send: async () => { sends += 1; } },
    log,
    fetchImpl: fakePipeline([forecast('severe', { locId: 'DIST_A', name: 'A' })]),
    dryRun: true,
    logger: quiet,
  });
  assert.equal(summary.alerts.length, 1);
  assert.equal(sends, 0);
  assert.equal(log.rows.size, 0);
});

test('the daily function is scheduled at 08:00 Pakistan time', () => {
  const fn = require('../index').sendDroughtAlerts;
  assert.equal(fn.__endpoint.scheduleTrigger.schedule, 'every day 08:00');
  assert.equal(fn.__endpoint.scheduleTrigger.timeZone, 'Asia/Karachi');
});
