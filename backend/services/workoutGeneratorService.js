const { workoutTargetMinutesForGoal } = require("./aiCoachService");

function _name(row) {
  return String(
    row.name || row.exercise_name || row.title || "Exercise"
  ).trim();
}

function _minutes(row) {
  const explicit = Number(
    row.duration_minutes ??
      row.duration ??
      row.duration_mins ??
      row.estimated_minutes ??
      row.time_minutes ??
      NaN
  );
  if (Number.isFinite(explicit) && explicit > 0) {
    return Math.min(45, Math.max(3, explicit));
  }
  // Schema like yours: calories_burn + exercise_type, no duration column.
  const kcal = Number(row.calories_burn);
  if (Number.isFinite(kcal) && kcal > 0) {
    const est = Math.round(kcal / 8);
    return Math.min(40, Math.max(5, est));
  }
  const t = String(row.exercise_type || "").toLowerCase();
  if (t === "cardio") return 15;
  if (t === "strength") return 12;
  if (t === "flexibility") return 10;
  return 10;
}

function _difficultyRank(row) {
  const d = String(row.difficulty || "").toLowerCase();
  if (d === "beginner") return 0;
  if (d === "intermediate") return 1;
  if (d === "advanced") return 2;
  return 1;
}

function _isCardioRow(row, name) {
  const t = String(row.exercise_type || "").toLowerCase();
  return t === "cardio" || _cardioish(name);
}

function _isStrengthRow(row, name) {
  const t = String(row.exercise_type || "").toLowerCase();
  return t === "strength" || _strengthish(name);
}

function _shuffle(arr) {
  const a = [...arr];
  for (let i = a.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [a[i], a[j]] = [a[j], a[i]];
  }
  return a;
}

function _cardioish(name) {
  const n = name.toLowerCase();
  return /walk|jog|run|cycle|jump|cardio|burpee|mountain|bike|step|hiit|rope|row|swim|dance|aerobic|skip|skipping|treadmill|elliptical|sprint|jogging|walking/.test(
    n
  );
}

function _strengthish(name) {
  const n = name.toLowerCase();
  return /squat|dead|bench|press|row|curl|pull|lunge|dip|chin|lift|press|fly|shrug|raise|extension|hammer|tricep|bicep|leg press|hip thrust|glute|core plank|plank|carry|farmers|kettle|kb|dumbbell|barbell|machine|strength/.test(
    n
  );
}

/**
 * Pick exercises from DB pool toward ~goalMinutes.
 * @param {object[]} pool
 * @param {string|null} goal
 * @param {string} experience beginner | intermediate | advanced
 */
function pickWorkout(pool, goal, experience, goalMinutes) {
  let list = (pool || []).map((r) => ({
    ...r,
    _name: _name(r),
    _min: _minutes(r),
  }));

  if (goal === "lose_weight") {
    const cardio = list.filter((r) => _isCardioRow(r, r._name));
    if (cardio.length >= 3) list = cardio;
  } else if (goal === "gain_weight") {
    const s = list.filter((r) => _isStrengthRow(r, r._name));
    if (s.length >= 3) list = s;
  }

  if (experience === "beginner") {
    list.sort((a, b) => {
      const dr = _difficultyRank(a) - _difficultyRank(b);
      if (dr !== 0) return dr;
      return a._min - b._min;
    });
  } else {
    list = _shuffle(list);
  }

  const cap = experience === "beginner" ? 4 : experience === "advanced" ? 7 : 5;
  const picked = [];
  let total = 0;
  const target = Math.max(20, Math.min(55, goalMinutes || 30));

  for (const r of list) {
    if (picked.length >= cap) break;
    if (experience === "beginner" && r._min > 22 && picked.length >= 2) continue;
    picked.push(r);
    total += r._min;
    if (total >= target - 4 && picked.length >= 3) break;
  }

  if (picked.length === 0) return { exercises: [], totalMinutes: 0, tag: "empty" };

  return {
    exercises: picked.map((row) => ({
      exercise_id: row.exercise_id,
      name: row._name,
      minutes: row._min,
      target_muscle: row.target_muscle || row.muscle_group || null,
      video_url: row.video_url || null,
    })),
    totalMinutes: picked.reduce((s, r) => s + r._min, 0),
    tag: `${goal || "general"}_${experience}`,
  };
}

/**
 * @param {function} dbQuery promisified query
 * @param {number} userId
 * @param {object} opts { experience?: string }
 */
async function generateWorkoutForUser(dbQuery, userId, opts) {
  const experience = String(opts?.experience || "intermediate")
    .toLowerCase()
    .trim();
  const exp =
    experience === "beginner" || experience === "advanced"
      ? experience
      : "intermediate";

  const uRows = await dbQuery(
    "SELECT goal, goal_pace FROM users WHERE user_id = ? LIMIT 1",
    [userId]
  );
  const goal = uRows[0]?.goal || null;
  const pace = uRows[0]?.goal_pace || "moderate";
  const goalMins = workoutTargetMinutesForGoal(goal, pace);

  // Use SELECT * so we don't reference columns some DBs never had (e.g. duration_minutes).
  let sql = `SELECT * FROM exercises WHERE 1=1`;
  const params = [];
  if (goal) {
    sql += " AND (goal_type IS NULL OR goal_type = ?)";
    params.push(goal);
  }
  sql += " ORDER BY RAND() LIMIT 80";

  let pool;
  try {
    pool = await dbQuery(sql, params);
  } catch (e) {
    // Older schemas may lack goal_type; still return a random pool.
    if (goal && /Unknown column ['`]?goal_type/i.test(String(e.message || e))) {
      pool = await dbQuery(
        "SELECT * FROM exercises ORDER BY RAND() LIMIT 80",
        []
      );
    } else {
      throw e;
    }
  }
  if (!pool || pool.length < 3) {
    pool = await dbQuery("SELECT * FROM exercises ORDER BY RAND() LIMIT 80", []);
  }

  let out = pickWorkout(pool, goal, exp, goalMins);
  if (!out.exercises.length && pool?.length) {
    out = pickWorkout(pool, null, exp, goalMins);
  }

  return {
    ...out,
    goal,
    experience: exp,
    targetMinutes: goalMins,
  };
}

module.exports = { generateWorkoutForUser, pickWorkout };