'use strict';

/**
 * Daily drought push alerts.
 *
 * Reads every district's monthly rainfall-drought forecast from the AgriWatch
 * pipeline (M03/M05) and, when a district's warning level is above normal,
 * sends one push notification to the topic `district_<loc id>` that the
 * mobile app subscribes to. A district is alerted once per level per
 * forecast month: a later rise from "drought" to "severe" is sent again, a
 * repeat or a fall is not.
 */

const PIPELINE_URL = process.env.AGRIWATCH_PIPELINE_URL
  || 'https://agriwatch-pipeline.vercel.app';
const LOG_COLLECTION = 'push_drought_alert_log';
const LEVEL_RANK = { normal: 0, drought: 1, severe: 2 };

const MONTHS_EN = ['January', 'February', 'March', 'April', 'May', 'June', 'July',
  'August', 'September', 'October', 'November', 'December'];
const MONTHS_UR = ['جنوری', 'فروری', 'مارچ', 'اپریل', 'مئی', 'جون', 'جولائی',
  'اگست', 'ستمبر', 'اکتوبر', 'نومبر', 'دسمبر'];

/** Same rule as the app: letters and digits only, joined by underscores. */
function topicSlug(value) {
  return String(value).toLowerCase().replace(/[^a-z0-9]+/g, '_').replace(/^_+|_+$/g, '');
}

function districtTopic(locId) {
  return `district_${topicSlug(locId)}`;
}

/**
 * The alert for one forecast, or null when none is due.
 * @param {object} forecast  `/forecast/{loc_id}` response
 * @param {number} sentRank  highest level already sent for this month (0 = none)
 */
function alertFor(forecast, sentRank = 0) {
  const location = forecast && forecast.location;
  const drought = forecast && forecast.rainfall_drought_forecast;
  if (!location || !drought) return null;
  const level = drought.warning_level;
  const rank = LEVEL_RANK[level] || 0;
  if (rank === 0 || rank <= sentRank) return null;

  const [year, month] = String(drought.target_month).split('-').map(Number);
  if (!year || !month) return null;
  const pct = Math.round(Number(drought.p_drought) * 100);
  const severe = level === 'severe';
  const name = location.name;
  const monthEn = `${MONTHS_EN[month - 1]} ${year}`;
  const monthUr = `${MONTHS_UR[month - 1]} ${year}`;

  return {
    locId: location.loc_id,
    targetMonth: drought.target_month,
    level,
    rank,
    message: {
      topic: districtTopic(location.loc_id),
      notification: {
        title: severe
          ? `Severe drought warning: ${name} | شدید خشک سالی کا انتباہ`
          : `Drought warning: ${name} | خشک سالی کا انتباہ`,
        body:
          `Research forecast for ${monthEn}: ${pct}% chance of drought. `
          + 'Plan your water use and check AgriWatch for details.\n'
          + `${monthUr} کی تحقیقی پیشگوئی: خشک سالی کا امکان ${pct}٪۔ `
          + 'پانی کا استعمال سوچ سمجھ کر کریں اور تفصیل ایگری واچ میں دیکھیں۔',
      },
      data: {
        type: 'drought_alert',
        loc_id: String(location.loc_id),
        district: String(name),
        target_month: String(drought.target_month),
        warning_level: String(level),
        p_drought: String(drought.p_drought),
        forecast_status: String(drought.forecast_status || ''),
      },
      android: { priority: 'high' },
    },
  };
}

async function fetchJson(url, { fetchImpl = fetch, timeoutMs = 30000 } = {}) {
  const response = await fetchImpl(url, { signal: AbortSignal.timeout(timeoutMs) });
  if (!response.ok) throw new Error(`${url} -> HTTP ${response.status}`);
  return response.json();
}

/** Runs `worker` over `items`, at most `limit` at a time. */
async function mapLimited(items, limit, worker) {
  const results = new Array(items.length);
  let next = 0;
  async function lane() {
    while (next < items.length) {
      const index = next++;
      results[index] = await worker(items[index], index);
    }
  }
  await Promise.all(Array.from({ length: Math.min(limit, items.length) }, lane));
  return results;
}

/**
 * Firestore record of what was sent, so a level is alerted once per month.
 * @param {FirebaseFirestore.Firestore} db
 */
function firestoreLog(db) {
  const doc = (locId, month) => db.collection(LOG_COLLECTION).doc(`${locId}_${month}`);
  return {
    async sentRank(locId, month) {
      const snap = await doc(locId, month).get();
      return snap.exists ? Number(snap.get('rank')) || 0 : 0;
    },
    async record(alert, messageId) {
      await doc(alert.locId, alert.targetMonth).set({
        loc_id: alert.locId,
        target_month: alert.targetMonth,
        level: alert.level,
        rank: alert.rank,
        topic: alert.message.topic,
        message_id: messageId || null,
        sent_at: new Date().toISOString(),
      }, { merge: true });
    },
  };
}

/**
 * One run: fetch forecasts, send the alerts that are due, record them.
 * With `dryRun`, nothing is sent or recorded; the alerts are returned.
 */
async function runDroughtAlerts({
  messaging,
  log,
  fetchImpl = fetch,
  pipelineUrl = PIPELINE_URL,
  dryRun = false,
  logger = console,
} = {}) {
  const locations = await fetchJson(`${pipelineUrl}/locations`, { fetchImpl });
  const districts = locations.filter((row) => row.level === 'district');
  const summary = { districts: districts.length, failedForecasts: 0, alerts: [], sent: 0, failedSends: 0 };

  await mapLimited(districts, 6, async (district) => {
    let forecast;
    try {
      forecast = await fetchJson(
        `${pipelineUrl}/forecast/${encodeURIComponent(district.loc_id)}`,
        { fetchImpl },
      );
    } catch (error) {
      summary.failedForecasts += 1;
      logger.warn(`Forecast unavailable for ${district.loc_id}: ${error.message}`);
      return;
    }
    const month = forecast && forecast.rainfall_drought_forecast
      && forecast.rainfall_drought_forecast.target_month;
    const sentRank = dryRun || !log || !month ? 0 : await log.sentRank(district.loc_id, month);
    const alert = alertFor(forecast, sentRank);
    if (!alert) return;
    summary.alerts.push(alert);
    if (dryRun) return;
    try {
      const messageId = await messaging.send(alert.message);
      await log.record(alert, messageId);
      summary.sent += 1;
    } catch (error) {
      // Not recorded, so the next daily run retries it.
      summary.failedSends += 1;
      logger.error(`Push failed for ${alert.locId}: ${error.message}`);
    }
  });

  logger.info(`Drought alerts: ${summary.districts} districts, ${summary.alerts.length} due, `
    + `${summary.sent} sent, ${summary.failedSends} send failures, `
    + `${summary.failedForecasts} forecasts unavailable${dryRun ? ' (dry run)' : ''}.`);
  return summary;
}

module.exports = {
  LEVEL_RANK,
  alertFor,
  districtTopic,
  firestoreLog,
  runDroughtAlerts,
  topicSlug,
};
