const util = require("util");
const db = require("../config/db");
const { normalizeApiRoleFromRoleName, sqlRoleNameSubquery } = require("./roleHelper");

const dbQuery = util.promisify(db.query).bind(db);

const DEFAULT_SETTINGS = {
  trial_days: "30",
  pro_price_monthly: "9.99",
  pro_currency: "USD",
  payment_instructions:
    "Contact support or your admin to activate Pro after your free trial.",
  pro_features_label: "AI Coach, smart workout generator, video support calls",
  payment_demo_enabled: "false",
};

const STAFF_ROLES = new Set(["admin", "coach", "nutritionist"]);

function parseDate(v) {
  if (!v) return null;
  const d = v instanceof Date ? v : new Date(v);
  return Number.isNaN(d.getTime()) ? null : d;
}

function addDays(base, days) {
  const d = new Date(base);
  d.setDate(d.getDate() + days);
  return d;
}

function toMysqlDatetime(d) {
  return d.toISOString().slice(0, 19).replace("T", " ");
}

async function ensureSettingsSeeded() {
  await dbQuery(`
    CREATE TABLE IF NOT EXISTS app_settings (
      setting_key VARCHAR(100) PRIMARY KEY,
      setting_value TEXT
    )
  `);
  for (const [k, v] of Object.entries(DEFAULT_SETTINGS)) {
    await dbQuery(
      `INSERT INTO app_settings (setting_key, setting_value)
       VALUES (?, ?)
       ON DUPLICATE KEY UPDATE setting_key = setting_key`,
      [k, v]
    );
  }
}

async function getSettings() {
  await ensureSettingsSeeded();
  const rows = await dbQuery("SELECT setting_key, setting_value FROM app_settings");
  const out = { ...DEFAULT_SETTINGS };
  for (const r of rows || []) {
    out[r.setting_key] = r.setting_value != null ? String(r.setting_value) : "";
  }
  return out;
}

async function updateSettings(patch) {
  const allowed = Object.keys(DEFAULT_SETTINGS);
  const updated = [];
  for (const k of allowed) {
    if (patch[k] === undefined) continue;
    await dbQuery(
      `INSERT INTO app_settings (setting_key, setting_value)
       VALUES (?, ?)
       ON DUPLICATE KEY UPDATE setting_value = VALUES(setting_value)`,
      [k, String(patch[k])]
    );
    updated.push(k);
  }
  return { updated, settings: await getSettings() };
}

async function fetchUserRow(userId) {
  const rows = await dbQuery(
    `SELECT u.*, ${sqlRoleNameSubquery("u")} AS _role_nm FROM users u WHERE u.user_id = ?`,
    [userId]
  );
  return rows && rows[0] ? rows[0] : null;
}

function hasSubscriptionHistory(user) {
  if (!user) return false;
  const started = user.trial_started_at;
  if (started != null && String(started).trim() !== "") {
    const s = String(started);
    if (!s.startsWith("0000-00-00")) return true;
  }
  if (user.trial_ends_at != null && String(user.trial_ends_at).trim() !== "") {
    const e = String(user.trial_ends_at);
    if (!e.startsWith("0000-00-00")) return true;
  }
  if (user.pro_expires_at != null && String(user.pro_expires_at).trim() !== "") {
    const p = String(user.pro_expires_at);
    if (!p.startsWith("0000-00-00")) return true;
  }
  const src = user.subscription_source;
  if (src != null && String(src).trim() !== "") return true;
  return false;
}

function resolveSubscription(user, settings = DEFAULT_SETTINGS) {
  const now = new Date();
  const role = normalizeApiRoleFromRoleName(user?._role_nm || user?.role);
  const trialEnds = parseDate(user?.trial_ends_at);
  const proExpires = parseDate(user?.pro_expires_at);
  const trialStarted = parseDate(user?.trial_started_at);
  const tier = (user?.subscription_tier || "free").toString().toLowerCase();

  if (role && STAFF_ROLES.has(role)) {
    return {
      tier: "pro",
      isPro: true,
      reason: "staff",
      trialStartedAt: trialStarted,
      trialEndsAt: trialEnds,
      proExpiresAt: proExpires,
      daysRemaining: null,
      trialDaysTotal: parseInt(settings.trial_days, 10) || 30,
      priceMonthly: settings.pro_price_monthly,
      currency: settings.pro_currency,
      paymentInstructions: settings.payment_instructions,
      proFeaturesLabel: settings.pro_features_label,
    };
  }

  let isPro = false;
  let reason = "free";

  if (proExpires && proExpires > now) {
    isPro = true;
    reason = user?.subscription_source === "admin" ? "admin_grant" : "paid";
  } else if (trialEnds && trialEnds > now) {
    isPro = true;
    reason = "trial";
  } else if (trialEnds && trialEnds <= now) {
    isPro = false;
    reason = "trial_expired";
  } else if (proExpires && proExpires <= now) {
    isPro = false;
    reason = "paid_expired";
  } else if (tier === "pro" && !trialEnds && !proExpires) {
    isPro = false;
    reason = "expired";
  }

  let daysRemaining = 0;
  if (isPro) {
    const end = proExpires && proExpires > now ? proExpires : trialEnds;
    if (end) {
      daysRemaining = Math.max(
        0,
        Math.ceil((end.getTime() - now.getTime()) / (24 * 60 * 60 * 1000))
      );
    }
  }

  return {
    tier: isPro ? "pro" : "free",
    isPro,
    reason,
    trialStartedAt: trialStarted,
    trialEndsAt: trialEnds,
    proExpiresAt: proExpires,
    daysRemaining,
    trialDaysTotal: parseInt(settings.trial_days, 10) || 30,
    priceMonthly: settings.pro_price_monthly,
    currency: settings.pro_currency,
    paymentInstructions: settings.payment_instructions,
    proFeaturesLabel: settings.pro_features_label,
  };
}

async function buildSubscriptionResponse(userId) {
  const settings = await getSettings();
  const user = await fetchUserRow(userId);
  if (!user) return null;
  const sub = resolveSubscription(user, settings);
  return { settings, subscription: sub };
}

async function startTrialForUser(userId, { force = false } = {}) {
  const settings = await getSettings();
  const days = Math.max(1, parseInt(settings.trial_days, 10) || 30);
  const user = await fetchUserRow(userId);
  if (!user) return null;

  if (!force && hasSubscriptionHistory(user)) {
    return resolveSubscription(user, settings);
  }

  const now = new Date();
  const ends = addDays(now, days);
  await dbQuery(
    `UPDATE users SET
       subscription_tier = 'pro',
       trial_started_at = ?,
       trial_ends_at = ?,
       subscription_source = 'trial',
       pro_expires_at = NULL
     WHERE user_id = ?`,
    [toMysqlDatetime(now), toMysqlDatetime(ends), userId]
  );
  const updated = await fetchUserRow(userId);
  return resolveSubscription(updated, settings);
}

async function grantProUntil(userId, untilDate, source = "admin") {
  await dbQuery(
    `UPDATE users SET
       subscription_tier = 'pro',
       pro_expires_at = ?,
       subscription_source = ?
     WHERE user_id = ?`,
    [toMysqlDatetime(untilDate), source, userId]
  );
  return buildSubscriptionResponse(userId);
}

async function extendTrialDays(userId, extraDays) {
  const user = await fetchUserRow(userId);
  if (!user) return null;
  const settings = await getSettings();
  const now = new Date();
  const base =
    user.trial_ends_at && parseDate(user.trial_ends_at) > now
      ? parseDate(user.trial_ends_at)
      : now;
  const ends = addDays(base, Math.max(1, extraDays));
  const started = user.trial_started_at ? user.trial_started_at : toMysqlDatetime(now);
  await dbQuery(
    `UPDATE users SET
       subscription_tier = 'pro',
       trial_started_at = COALESCE(trial_started_at, ?),
       trial_ends_at = ?,
       subscription_source = 'trial'
     WHERE user_id = ?`,
    [started, toMysqlDatetime(ends), userId]
  );
  return buildSubscriptionResponse(userId);
}

async function revokePro(userId) {
  await dbQuery(
    `UPDATE users SET
       subscription_tier = 'free',
       trial_ends_at = NULL,
       pro_expires_at = NULL,
       subscription_source = NULL
     WHERE user_id = ?`,
    [userId]
  );
  return buildSubscriptionResponse(userId);
}

async function activatePaidSubscription(userId, months = 1) {
  const user = await fetchUserRow(userId);
  if (!user) return null;
  const now = new Date();
  let base = now;
  const existing = parseDate(user.pro_expires_at);
  if (existing && existing > now) base = existing;
  const ends = addDays(base, Math.max(1, months) * 30);
  await dbQuery(
    `UPDATE users SET
       subscription_tier = 'pro',
       trial_ends_at = NULL,
       pro_expires_at = ?,
       subscription_source = 'paid'
     WHERE user_id = ?`,
    [toMysqlDatetime(ends), userId]
  );
  return buildSubscriptionResponse(userId);
}

async function expireSubscriptionForUser(userId) {
  await dbQuery(
    `UPDATE users SET
       subscription_tier = 'free',
       trial_ends_at = NULL,
       pro_expires_at = NULL,
       subscription_source = NULL
     WHERE user_id = ?`,
    [userId]
  );
  return buildSubscriptionResponse(userId);
}

async function userHasProAccess(userId) {
  const data = await buildSubscriptionResponse(userId);
  return Boolean(data?.subscription?.isPro);
}

/** Read-only subscription status — never mutates DB on login/dashboard. */
async function getMemberSubscription(userId) {
  const settings = await getSettings();
  const user = await fetchUserRow(userId);
  if (!user) return null;
  const role = normalizeApiRoleFromRoleName(user._role_nm);
  if (STAFF_ROLES.has(role)) {
    return resolveSubscription(user, settings);
  }
  return resolveSubscription(user, settings);
}

/**
 * One-time trial for brand-new accounts only (register / legacy users with no history).
 * Do NOT call on every login or dashboard refresh.
 */
async function ensureTrialForMember(userId) {
  const settings = await getSettings();
  const user = await fetchUserRow(userId);
  if (!user) return null;
  const role = normalizeApiRoleFromRoleName(user._role_nm);
  if (STAFF_ROLES.has(role)) {
    return resolveSubscription(user, settings);
  }
  if (!hasSubscriptionHistory(user)) {
    return startTrialForUser(userId);
  }
  return resolveSubscription(user, settings);
}

async function getProStats() {
  const settings = await getSettings();
  const rows = await dbQuery(
    `SELECT user_id, trial_ends_at, pro_expires_at, trial_started_at, subscription_tier,
            ${sqlRoleNameSubquery("u")} AS _role_nm
     FROM users u`
  );
  let trialActive = 0;
  let paidActive = 0;
  let expired = 0;
  const now = new Date();
  for (const u of rows || []) {
    const role = normalizeApiRoleFromRoleName(u._role_nm);
    if (STAFF_ROLES.has(role)) continue;
    const sub = resolveSubscription(u, settings);
    if (sub.isPro && sub.reason === "trial") trialActive += 1;
    else if (sub.isPro && (sub.reason === "paid" || sub.reason === "admin_grant"))
      paidActive += 1;
    else if (
      sub.reason === "trial_expired" ||
      sub.reason === "paid_expired" ||
      sub.reason === "expired"
    )
      expired += 1;
  }
  return { trialActive, paidActive, expired, settings };
}

module.exports = {
  getSettings,
  updateSettings,
  startTrialForUser,
  buildSubscriptionResponse,
  resolveSubscription,
  grantProUntil,
  extendTrialDays,
  revokePro,
  activatePaidSubscription,
  expireSubscriptionForUser,
  userHasProAccess,
  getProStats,
  fetchUserRow,
  ensureTrialForMember,
  getMemberSubscription,
  hasSubscriptionHistory,
};