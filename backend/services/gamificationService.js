/**
 * XP + streak + level titles (lightweight — no heavy rules engine).
 */

const LEVEL_BANDS = [
  { minXp: 0, level: 1, title: "Beginner" },
  { minXp: 300, level: 2, title: "Mover" },
  { minXp: 900, level: 3, title: "Builder" },
  { minXp: 2200, level: 4, title: "Dedicated" },
  { minXp: 5000, level: 5, title: "Athlete" },
  { minXp: 10000, level: 6, title: "Elite" },
];

function levelFromXp(xpTotal) {
  const x = Math.max(0, Math.floor(Number(xpTotal) || 0));
  let meta = LEVEL_BANDS[0];
  for (const b of LEVEL_BANDS) {
    if (x >= b.minXp) meta = b;
  }
  const idx = LEVEL_BANDS.indexOf(meta);
  const next =
    idx < LEVEL_BANDS.length - 1 ? LEVEL_BANDS[idx + 1] : null;
  const xpInto = x - meta.minXp;
  const xpForNext = next ? next.minXp - meta.minXp : null;
  return {
    xpTotal: x,
    level: meta.level,
    levelTitle: meta.title,
    xpIntoLevel: xpForNext != null ? xpInto : x,
    xpForNextLevel: xpForNext,
  };
}

function _todayYmd() {
  return new Date().toISOString().slice(0, 10);
}

function _yesterdayYmd() {
  const d = new Date();
  d.setDate(d.getDate() - 1);
  return d.toISOString().slice(0, 10);
}

function _stripDate(v) {
  if (!v) return null;
  return String(v).slice(0, 10);
}

/**
 * Daily dashboard open: +5 XP once per calendar day, streak update.
 */
async function reconcileDashboardVisit(dbQuery, userId) {
  const today = _todayYmd();
  const yday = _yesterdayYmd();
  const rows = await dbQuery(
    "SELECT xp_total, streak_days, last_active_date, last_daily_xp_date FROM user_gamification WHERE user_id = ?",
    [userId]
  );
  const row = rows && rows[0];

  let xp = row ? Number(row.xp_total) || 0 : 0;
  let streak = row ? Number(row.streak_days) || 0 : 0;
  const last = _stripDate(row?.last_active_date);
  const lastXp = _stripDate(row?.last_daily_xp_date);

  let addXp = 0;
  if (lastXp !== today) addXp += 5;

  let newStreak = streak;
  if (!last) {
    newStreak = 1;
  } else if (last === today) {
    newStreak = streak;
  } else if (last === yday) {
    newStreak = streak + 1;
  } else {
    newStreak = 1;
  }

  const newXp = xp + addXp;

  if (!row) {
    await dbQuery(
      `INSERT INTO user_gamification (user_id, xp_total, streak_days, last_active_date, last_daily_xp_date)
       VALUES (?, ?, ?, ?, ?)`,
      [userId, newXp, newStreak, today, addXp ? today : null]
    );
  } else {
    await dbQuery(
      `UPDATE user_gamification SET
         xp_total = xp_total + ?,
         streak_days = ?,
         last_active_date = ?,
         last_daily_xp_date = CASE WHEN ? > 0 THEN ? ELSE last_daily_xp_date END
       WHERE user_id = ?`,
      [addXp, newStreak, today, addXp, today, userId]
    );
  }

  return {
    ...levelFromXp(newXp),
    streakDays: newStreak,
    dailyXpEarned: addXp,
  };
}

async function addXp(dbQuery, userId, amount) {
  const n = Math.floor(Number(amount) || 0);
  if (n <= 0) return;
  try {
    await dbQuery(
      `INSERT INTO user_gamification (user_id, xp_total, streak_days, last_active_date)
       VALUES (?, ?, 0, NULL)
       ON DUPLICATE KEY UPDATE xp_total = xp_total + ?`,
      [userId, n, n]
    );
  } catch (e) {
    console.warn("gamification addXp:", e.message || e);
  }
}

module.exports = {
  levelFromXp,
  reconcileDashboardVisit,
  addXp,
  LEVEL_BANDS,
};