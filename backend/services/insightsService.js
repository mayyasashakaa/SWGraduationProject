/**
 * Short progress copy for dashboard / progress screens (not only charts).
 */

function _ymd(d) {
  if (!d) return null;
  const s = String(d).slice(0, 10);
  return /^\d{4}-\d{2}-\d{2}$/.test(s) ? s : null;
}

function _daysBetween(a, b) {
  const t0 = new Date(`${a}T12:00:00Z`).getTime();
  const t1 = new Date(`${b}T12:00:00Z`).getTime();
  return Math.round((t1 - t0) / 86400000);
}

/**
 * @param {Array<{ weight: any, record_date: any }>} rowsAsc oldest → newest
 * @param {string|null} goal users.goal
 */
function buildWeightInsight(rowsAsc, goal) {
  const rows = Array.isArray(rowsAsc) ? [...rowsAsc] : [];
  rows.sort((a, b) =>
    String(a.record_date || "").localeCompare(String(b.record_date || ""))
  );

  if (rows.length < 2) {
    return {
      tone: "neutral",
      headline: "Keep logging weight",
      body:
        "Log at least twice a week to unlock month-to-month insights and better AI tips.",
    };
  }

  const today = new Date();
  const cutoff = new Date(today);
  cutoff.setDate(cutoff.getDate() - 32);
  const cutoffStr = cutoff.toISOString().slice(0, 10);

  const inWindow = rows.filter((r) => {
    const d = _ymd(r.record_date);
    return d && d >= cutoffStr;
  });
  const use = inWindow.length >= 2 ? inWindow : rows;

  const w0 = parseFloat(use[0].weight);
  const w1 = parseFloat(use[use.length - 1].weight);
  if (!Number.isFinite(w0) || !Number.isFinite(w1)) {
    return {
      tone: "neutral",
      headline: "We need a bit more data",
      body: "Make sure weight entries are valid numbers so we can measure your trend.",
    };
  }

  const delta = Math.round((w1 - w0) * 10) / 10;
  const spanDays = Math.max(
    1,
    _daysBetween(_ymd(use[0].record_date), _ymd(use[use.length - 1].record_date))
  );
  const abs = Math.abs(delta);

  if (goal === "lose_weight") {
    if (delta <= -0.6) {
      return {
        tone: "positive",
        headline: `You moved ~${abs} kg in the right direction 🔥`,
        body: "Nice work — keep protein up, steps steady, and your calorie target honest.",
      };
    }
    if (delta >= 0.6) {
      return {
        tone: "warn",
        headline: "Scale is trending up",
        body: "Review portions and activity; small tweaks usually fix a plateau.",
      };
    }
    if (abs < 0.25 && spanDays >= 21) {
      return {
        tone: "warn",
        headline: "Progress looks slow lately",
        body: "Try +10–15 min daily movement or a slightly tighter meal routine — stay patient.",
      };
    }
  } else if (goal === "gain_weight") {
    if (delta >= 0.5) {
      return {
        tone: "positive",
        headline: `Up ~${abs} kg — momentum matters`,
        body: "Keep hitting your calorie target with quality protein around training.",
      };
    }
    if (delta <= -0.5) {
      return {
        tone: "warn",
        headline: "Weight dipped — check intake",
        body: "Add a dense snack or meal; strength sessions help signal growth.",
      };
    }
  } else {
    if (abs < 0.35 && spanDays >= 21) {
      return {
        tone: "positive",
        headline: "You are holding steady",
        body: "Great for maintenance — keep habits consistent and enjoy the stability.",
      };
    }
  }

  return {
    tone: "neutral",
    headline: "You are building a trend",
    body: `About ${spanDays} days of data — keep logging to sharpen this coach tip.`,
  };
}

module.exports = { buildWeightInsight };