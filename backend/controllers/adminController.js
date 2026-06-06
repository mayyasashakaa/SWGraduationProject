const util = require("util");
const db = require("../config/db");
const {
  normalizeApiRoleFromRoleName,
  sqlRoleNameSubquery,
  roleTableIdent,
  roleTableSql,
} = require("../services/roleHelper");

const dbQuery = util.promisify(db.query).bind(db);
const subscriptionService = require("../services/subscriptionService");

/** Safe identifiers only — used for COUNT(*) overview. */
const COUNTABLE_TABLES = [
  "users",
  "role",
  "meals",
  "exercises",
  "challenges",
  "meal_plans",
  "workout_plans",
  "meal_plan_details",
  "workout_plan_details",
  "meal_intake",
  "workout_log",
  "water_tracking",
  "daily_steps",
  "progress",
  "user_challenges",
  "user_calories",
  "food_categories",
  "ai_chat_history",
  "support_threads",
  "support_messages",
];

function sanitizeUserRow(row) {
  if (!row) return null;
  const u = { ...row };
  delete u.password;
  if (u.profile_image != null && String(u.profile_image).length > 400) {
    u.has_profile_image = true;
    delete u.profile_image;
  }
  const rn = u._role_nm != null ? u._role_nm : u.user_role;
  delete u._role_nm;
  delete u.user_role;
  u.role = normalizeApiRoleFromRoleName(rn);
  return u;
}

// ================= STATS =================
exports.getStats = async (req, res) => {
  try {
    const tableCounts = {};
    for (const t of COUNTABLE_TABLES) {
      try {
        const physical = t === "role" ? roleTableIdent() : t;
        const r = await dbQuery(`SELECT COUNT(*) AS c FROM \`${physical}\``);
        tableCounts[t] = Number(r[0]?.c) || 0;
      } catch (e) {
        tableCounts[t] = null;
      }
    }

    const rUsers = await dbQuery("SELECT COUNT(*) AS c FROM users");
    const rAdmins = await dbQuery(
      `SELECT COUNT(*) AS c FROM users u
       WHERE EXISTS (
         SELECT 1 FROM ${roleTableSql()} r
         WHERE r.role_id = u.role_id
         AND LOWER(TRIM(r.role_name)) IN ('admin','administrator','superadmin','super_admin')
       )`
    );
    const users = Number(rUsers[0]?.c) || 0;
    const admins = Number(rAdmins[0]?.c) || 0;
    let meal7 = 0;
    let steps7 = 0;
    try {
      const m = await dbQuery(
        `SELECT COUNT(*) AS c FROM meal_intake
         WHERE record_date >= DATE_SUB(CURDATE(), INTERVAL 7 DAY)`
      );
      meal7 = Number(m[0]?.c) || 0;
    } catch (_) {
      /* ignore */
    }
    try {
      const s = await dbQuery(
        `SELECT COUNT(*) AS c FROM daily_steps
         WHERE record_date >= DATE_SUB(CURDATE(), INTERVAL 7 DAY)`
      );
      steps7 = Number(s[0]?.c) || 0;
    } catch (_) {
      /* ignore */
    }

    let proStats = { trialActive: 0, paidActive: 0, expired: 0 };
    try {
      proStats = await subscriptionService.getProStats();
    } catch (_) {
      /* ignore if columns missing */
    }

    return res.status(200).json({
      users,
      admins,
      mealIntakeRowsLast7Days: meal7,
      dailyStepsRowsLast7Days: steps7,
      tableCounts,
      subscription: {
        trialActive: proStats.trialActive,
        paidActive: proStats.paidActive,
        expired: proStats.expired,
      },
    });
  } catch (err) {
    console.error("admin getStats:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};

// ================= USERS =================
exports.listUsers = async (req, res) => {
  const limit = Math.min(Math.max(parseInt(req.query.limit, 10) || 50, 1), 100);
  const offset = Math.max(parseInt(req.query.offset, 10) || 0, 0);
  try {
    const rows = await dbQuery(
      `SELECT u.user_id, u.name, u.email, u.age, u.gender, u.goal,
              u.subscription_tier, u.trial_started_at, u.trial_ends_at,
              u.pro_expires_at, u.subscription_source,
              ${sqlRoleNameSubquery("u")} AS _role_nm
       FROM users u ORDER BY u.user_id DESC LIMIT ? OFFSET ?`,
      [limit, offset]
    );
    const settings = await subscriptionService.getSettings();
    const users = (rows || []).map((r) => {
      const sub = subscriptionService.resolveSubscription(r, settings);
      return {
        user_id: r.user_id,
        name: r.name,
        email: r.email,
        age: r.age,
        gender: r.gender,
        goal: r.goal,
        role: normalizeApiRoleFromRoleName(r._role_nm),
        isPro: sub.isPro,
        subscriptionReason: sub.reason,
      };
    });
    return res.status(200).json({ users, limit, offset });
  } catch (err) {
    console.error("admin listUsers:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.getUserById = async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (!id) return res.status(400).json({ message: "Invalid user id" });
  try {
    const rows = await dbQuery(
      `SELECT u.*, ${sqlRoleNameSubquery("u")} AS _role_nm FROM users u WHERE u.user_id = ?`,
      [id]
    );
    if (!rows || !rows[0]) {
      return res.status(404).json({ message: "User not found" });
    }
    const user = sanitizeUserRow(rows[0]);
    let subscription = null;
    try {
      const subData = await subscriptionService.buildSubscriptionResponse(id);
      subscription = subData?.subscription ?? null;
    } catch (_) {
      /* ignore */
    }
    const summary = {};
    const countFor = async (table, whereCol = "user_id") => {
      try {
        const r = await dbQuery(
          `SELECT COUNT(*) AS c FROM \`${table}\` WHERE ${whereCol} = ?`,
          [id]
        );
        summary[table] = Number(r[0]?.c) || 0;
      } catch (_) {
        summary[table] = null;
      }
    };
    await countFor("meal_intake");
    await countFor("workout_log");
    await countFor("water_tracking");
    await countFor("daily_steps");
    await countFor("progress");
    await countFor("user_calories");
    await countFor("user_challenges");
    await countFor("meal_plans");
    await countFor("workout_plans");
    try {
      const r = await dbQuery(
        "SELECT COUNT(*) AS c FROM ai_chat_history WHERE user_id = ?",
        [id]
      );
      summary.ai_chat_history = Number(r[0]?.c) || 0;
    } catch (_) {
      summary.ai_chat_history = null;
    }
    return res.status(200).json({ user, summary, subscription });
  } catch (err) {
    console.error("admin getUserById:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.patchUser = async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (!id) return res.status(400).json({ message: "Invalid user id" });
  const b = { ...req.body };
  const allowed = [
    "name",
    "email",
    "age",
    "height",
    "weight",
    "gender",
    "goal",
    "target_weight",
    "goal_pace",
    "daily_steps_goal",
    "goal_target_date",
  ];
  if (b.email !== undefined) {
    const em = String(b.email).trim().toLowerCase();
    const dup = await dbQuery(
      "SELECT user_id FROM users WHERE LOWER(TRIM(email)) = ? AND user_id != ?",
      [em, id]
    );
    if (dup && dup[0]) {
      return res.status(400).json({ message: "Email already in use" });
    }
    b.email = em;
  }
  const sets = [];
  const vals = [];
  for (const k of allowed) {
    if (b[k] !== undefined) {
      sets.push(`${k} = ?`);
      let v = b[k];
      if (k === "goal_target_date" && (v === "" || v === null)) v = null;
      vals.push(v);
    }
  }
  if (!sets.length) {
    return res.status(400).json({ message: "No allowed fields to update" });
  }
  vals.push(id);
  try {
    const result = await dbQuery(
      `UPDATE users SET ${sets.join(", ")} WHERE user_id = ?`,
      vals
    );
    if (!result.affectedRows) {
      return res.status(404).json({ message: "User not found" });
    }
    const rows = await dbQuery(
      `SELECT u.*, ${sqlRoleNameSubquery("u")} AS _role_nm FROM users u WHERE u.user_id = ?`,
      [id]
    );
    return res.status(200).json({ message: "User updated", user: sanitizeUserRow(rows[0]) });
  } catch (err) {
    console.error("admin patchUser:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.deleteUser = async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (!id) return res.status(400).json({ message: "Invalid user id" });
  if (id === req.userId) {
    return res.status(400).json({ message: "Cannot delete your own account" });
  }
  try {
    const result = await dbQuery("DELETE FROM users WHERE user_id = ?", [id]);
    if (!result.affectedRows) {
      return res.status(404).json({ message: "User not found" });
    }
    return res.status(200).json({ message: "User deleted", user_id: id });
  } catch (err) {
    console.error("admin deleteUser:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.setUserRole = async (req, res) => {
  const id = parseInt(req.params.id, 10);
  const role = String(req.body?.role || "")
    .trim()
    .toLowerCase();
  const allowedRoles = new Set(["admin", "user", "coach", "nutritionist"]);
  if (!id || !allowedRoles.has(role)) {
    return res.status(400).json({
      message:
        "Invalid user id or role (use admin, user, coach, or nutritionist)",
    });
  }
  if (id === req.userId && role !== "admin") {
    return res.status(400).json({
      message: "You cannot demote your own account from admin here",
    });
  }
  try {
    const ridRows = await dbQuery(
      `SELECT role_id FROM ${roleTableSql()} WHERE LOWER(TRIM(role_name)) = ? ORDER BY role_id ASC LIMIT 1`,
      [role]
    );
    const newRoleId = ridRows && ridRows[0] ? ridRows[0].role_id : null;
    if (newRoleId == null) {
      return res.status(500).json({
        message:
          "Role row missing in DB — ensure roles table (see DB_ROLE_TABLE) has user, admin, coach, nutritionist",
      });
    }
    const result = await dbQuery(
      "UPDATE users SET role_id = ? WHERE user_id = ?",
      [newRoleId, id]
    );
    if (!result.affectedRows) {
      return res.status(404).json({ message: "User not found" });
    }
    return res.status(200).json({ message: "Role updated", user_id: id, role });
  } catch (err) {
    console.error("admin setUserRole:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};

/** Clear tracking / logs for a user (does not delete catalog or meal/workout plan templates). */
exports.resetUserData = async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (!id) return res.status(400).json({ message: "Invalid user id" });
  const all = Boolean(req.body?.all);
  const scopes = Array.isArray(req.body?.scopes) ? req.body.scopes : [];
  const map = {
    meal_intake: "DELETE FROM meal_intake WHERE user_id = ?",
    workout_log: "DELETE FROM workout_log WHERE user_id = ?",
    water_tracking: "DELETE FROM water_tracking WHERE user_id = ?",
    daily_steps: "DELETE FROM daily_steps WHERE user_id = ?",
    progress: "DELETE FROM progress WHERE user_id = ?",
    user_calories: "DELETE FROM user_calories WHERE user_id = ?",
    user_challenges: "DELETE FROM user_challenges WHERE user_id = ?",
    ai_chat_history: "DELETE FROM ai_chat_history WHERE user_id = ?",
    meal_plans: "DELETE FROM meal_plans WHERE user_id = ?",
    workout_plans: "DELETE FROM workout_plans WHERE user_id = ?",
  };
  const toRun = all
    ? Object.keys(map)
    : scopes.filter((s) => map[s]);
  if (!toRun.length) {
    return res.status(400).json({
      message: "Provide body.all: true or scopes: array of keys",
      allowed: Object.keys(map),
    });
  }
  const deleted = {};
  try {
    for (const key of toRun) {
      try {
        const r = await dbQuery(map[key], [id]);
        deleted[key] = r.affectedRows ?? 0;
      } catch (e) {
        deleted[key] = `error: ${e.message || e}`;
      }
    }
    return res.status(200).json({ message: "Reset run", user_id: id, deleted });
  } catch (err) {
    console.error("admin resetUserData:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};

// ================= MEALS (catalog) =================
exports.listMeals = async (req, res) => {
  const limit = Math.min(Math.max(parseInt(req.query.limit, 10) || 80, 1), 200);
  const offset = Math.max(parseInt(req.query.offset, 10) || 0, 0);
  try {
    const rows = await dbQuery(
      "SELECT * FROM meals ORDER BY meal_id DESC LIMIT ? OFFSET ?",
      [limit, offset]
    );
    return res.status(200).json({ meals: rows || [], limit, offset });
  } catch (err) {
    console.error("admin listMeals:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.createMeal = async (req, res) => {
  const b = req.body || {};
  if (!b.name || b.calories === undefined) {
    return res.status(400).json({ message: "name and calories are required" });
  }
  try {
    const result = await dbQuery(
      `INSERT INTO meals (name, calories, meal_type, protein, carbs, fats, goal_type, category_id)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        String(b.name).trim(),
        Number(b.calories) || 0,
        (b.meal_type && String(b.meal_type)) || "breakfast",
        Number(b.protein) || 0,
        Number(b.carbs) || 0,
        Number(b.fats) || 0,
        b.goal_type || null,
        b.category_id != null ? Number(b.category_id) : null,
      ]
    );
    const rows = await dbQuery("SELECT * FROM meals WHERE meal_id = ?", [
      result.insertId,
    ]);
    return res.status(201).json({ meal: rows[0] });
  } catch (err) {
    console.error("admin createMeal:", err.message || err);
    return res.status(500).json({ message: err.sqlMessage || "Database error" });
  }
};

exports.patchMeal = async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (!id) return res.status(400).json({ message: "Invalid meal id" });
  const b = req.body || {};
  const allowed = [
    "name",
    "calories",
    "meal_type",
    "protein",
    "carbs",
    "fats",
    "goal_type",
    "category_id",
  ];
  const sets = [];
  const vals = [];
  for (const k of allowed) {
    if (b[k] !== undefined) {
      sets.push(`${k} = ?`);
      vals.push(b[k]);
    }
  }
  if (!sets.length) {
    return res.status(400).json({ message: "No fields to update" });
  }
  vals.push(id);
  try {
    await dbQuery(`UPDATE meals SET ${sets.join(", ")} WHERE meal_id = ?`, vals);
    const rows = await dbQuery("SELECT * FROM meals WHERE meal_id = ?", [id]);
    if (!rows[0]) return res.status(404).json({ message: "Meal not found" });
    return res.status(200).json({ meal: rows[0] });
  } catch (err) {
    console.error("admin patchMeal:", err.message || err);
    return res.status(500).json({ message: err.sqlMessage || "Database error" });
  }
};

exports.deleteMeal = async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (!id) return res.status(400).json({ message: "Invalid meal id" });
  try {
    const result = await dbQuery("DELETE FROM meals WHERE meal_id = ?", [id]);
    if (!result.affectedRows) {
      return res.status(404).json({ message: "Meal not found" });
    }
    return res.status(200).json({ message: "Meal deleted", meal_id: id });
  } catch (err) {
    console.error("admin deleteMeal:", err.message || err);
    return res.status(500).json({ message: err.sqlMessage || "Database error" });
  }
};

// ================= EXERCISES =================
exports.listExercises = async (req, res) => {
  const limit = Math.min(Math.max(parseInt(req.query.limit, 10) || 80, 1), 200);
  const offset = Math.max(parseInt(req.query.offset, 10) || 0, 0);
  try {
    const rows = await dbQuery(
      "SELECT * FROM exercises ORDER BY exercise_id DESC LIMIT ? OFFSET ?",
      [limit, offset]
    );
    return res.status(200).json({ exercises: rows || [], limit, offset });
  } catch (err) {
    console.error("admin listExercises:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.createExercise = async (req, res) => {
  const b = req.body || {};
  if (!b.name) {
    return res.status(400).json({ message: "name is required" });
  }
  try {
    const result = await dbQuery(
      `INSERT INTO exercises (name, target_muscle, difficulty, sets, reps, duration_minutes, video_url, description, equipment, goal_type)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        String(b.name).trim(),
        b.target_muscle || null,
        b.difficulty || null,
        b.sets != null ? Number(b.sets) : null,
        b.reps != null ? Number(b.reps) : null,
        Number(b.duration_minutes) || 10,
        b.video_url || null,
        b.description || null,
        b.equipment || null,
        b.goal_type || null,
      ]
    );
    const rows = await dbQuery("SELECT * FROM exercises WHERE exercise_id = ?", [
      result.insertId,
    ]);
    return res.status(201).json({ exercise: rows[0] });
  } catch (err) {
    console.error("admin createExercise:", err.message || err);
    return res.status(500).json({ message: err.sqlMessage || "Database error" });
  }
};

exports.patchExercise = async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (!id) return res.status(400).json({ message: "Invalid exercise id" });
  const b = req.body || {};
  const allowed = [
    "name",
    "target_muscle",
    "difficulty",
    "sets",
    "reps",
    "duration_minutes",
    "video_url",
    "description",
    "equipment",
    "goal_type",
  ];
  const sets = [];
  const vals = [];
  for (const k of allowed) {
    if (b[k] !== undefined) {
      sets.push(`${k} = ?`);
      vals.push(b[k]);
    }
  }
  if (!sets.length) {
    return res.status(400).json({ message: "No fields to update" });
  }
  vals.push(id);
  try {
    await dbQuery(
      `UPDATE exercises SET ${sets.join(", ")} WHERE exercise_id = ?`,
      vals
    );
    const rows = await dbQuery("SELECT * FROM exercises WHERE exercise_id = ?", [
      id,
    ]);
    if (!rows[0]) return res.status(404).json({ message: "Exercise not found" });
    return res.status(200).json({ exercise: rows[0] });
  } catch (err) {
    console.error("admin patchExercise:", err.message || err);
    return res.status(500).json({ message: err.sqlMessage || "Database error" });
  }
};

exports.deleteExercise = async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (!id) return res.status(400).json({ message: "Invalid exercise id" });
  try {
    const result = await dbQuery("DELETE FROM exercises WHERE exercise_id = ?", [
      id,
    ]);
    if (!result.affectedRows) {
      return res.status(404).json({ message: "Exercise not found" });
    }
    return res.status(200).json({ message: "Exercise deleted", exercise_id: id });
  } catch (err) {
    console.error("admin deleteExercise:", err.message || err);
    return res.status(500).json({ message: err.sqlMessage || "Database error" });
  }
};

// ================= CHALLENGES =================
exports.listChallenges = async (req, res) => {
  try {
    const rows = await dbQuery(
      "SELECT * FROM challenges ORDER BY challenge_id ASC"
    );
    return res.status(200).json({ challenges: rows || [] });
  } catch (err) {
    console.error("admin listChallenges:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.createChallenge = async (req, res) => {
  const b = req.body || {};
  if (!b.title) return res.status(400).json({ message: "title is required" });
  try {
    const result = await dbQuery(
      "INSERT INTO challenges (title, description, duration_days) VALUES (?, ?, ?)",
      [
        String(b.title).trim(),
        b.description || null,
        Number(b.duration_days) || 30,
      ]
    );
    const rows = await dbQuery("SELECT * FROM challenges WHERE challenge_id = ?", [
      result.insertId,
    ]);
    return res.status(201).json({ challenge: rows[0] });
  } catch (err) {
    console.error("admin createChallenge:", err.message || err);
    return res.status(500).json({ message: err.sqlMessage || "Database error" });
  }
};

exports.patchChallenge = async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (!id) return res.status(400).json({ message: "Invalid challenge id" });
  const b = req.body || {};
  const allowed = ["title", "description", "duration_days"];
  const sets = [];
  const vals = [];
  for (const k of allowed) {
    if (b[k] !== undefined) {
      sets.push(`${k} = ?`);
      vals.push(b[k]);
    }
  }
  if (!sets.length) {
    return res.status(400).json({ message: "No fields to update" });
  }
  vals.push(id);
  try {
    await dbQuery(
      `UPDATE challenges SET ${sets.join(", ")} WHERE challenge_id = ?`,
      vals
    );
    const rows = await dbQuery("SELECT * FROM challenges WHERE challenge_id = ?", [
      id,
    ]);
    if (!rows[0]) return res.status(404).json({ message: "Challenge not found" });
    return res.status(200).json({ challenge: rows[0] });
  } catch (err) {
    console.error("admin patchChallenge:", err.message || err);
    return res.status(500).json({ message: err.sqlMessage || "Database error" });
  }
};

exports.deleteChallenge = async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (!id) return res.status(400).json({ message: "Invalid challenge id" });
  try {
    const result = await dbQuery("DELETE FROM challenges WHERE challenge_id = ?", [
      id,
    ]);
    if (!result.affectedRows) {
      return res.status(404).json({ message: "Challenge not found" });
    }
    return res.status(200).json({ message: "Challenge deleted", challenge_id: id });
  } catch (err) {
    console.error("admin deleteChallenge:", err.message || err);
    return res.status(500).json({ message: err.sqlMessage || "Database error" });
  }
};

// ================= FOOD CATEGORIES =================
exports.listFoodCategories = async (req, res) => {
  try {
    const rows = await dbQuery(
      "SELECT * FROM food_categories ORDER BY category_id ASC"
    );
    return res.status(200).json({ categories: rows || [] });
  } catch (err) {
    console.error("admin listFoodCategories:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.createFoodCategory = async (req, res) => {
  const name = (req.body?.category_name || req.body?.name || "").trim();
  if (!name) return res.status(400).json({ message: "category_name is required" });
  try {
    const result = await dbQuery(
      "INSERT INTO food_categories (category_name) VALUES (?)",
      [name]
    );
    const rows = await dbQuery(
      "SELECT * FROM food_categories WHERE category_id = ?",
      [result.insertId]
    );
    return res.status(201).json({ category: rows[0] });
  } catch (err) {
    console.error("admin createFoodCategory:", err.message || err);
    return res.status(500).json({ message: err.sqlMessage || "Database error" });
  }
};

exports.patchFoodCategory = async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (!id) return res.status(400).json({ message: "Invalid category id" });
  const name = (req.body?.category_name || req.body?.name || "").trim();
  if (!name) return res.status(400).json({ message: "category_name is required" });
  try {
    await dbQuery(
      "UPDATE food_categories SET category_name = ? WHERE category_id = ?",
      [name, id]
    );
    const rows = await dbQuery(
      "SELECT * FROM food_categories WHERE category_id = ?",
      [id]
    );
    if (!rows[0]) return res.status(404).json({ message: "Category not found" });
    return res.status(200).json({ category: rows[0] });
  } catch (err) {
    console.error("admin patchFoodCategory:", err.message || err);
    return res.status(500).json({ message: err.sqlMessage || "Database error" });
  }
};

exports.deleteFoodCategory = async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (!id) return res.status(400).json({ message: "Invalid category id" });
  try {
    const result = await dbQuery(
      "DELETE FROM food_categories WHERE category_id = ?",
      [id]
    );
    if (!result.affectedRows) {
      return res.status(404).json({ message: "Category not found" });
    }
    return res.status(200).json({ message: "Category deleted", category_id: id });
  } catch (err) {
    console.error("admin deleteFoodCategory:", err.message || err);
    return res.status(500).json({ message: err.sqlMessage || "Database error" });
  }
};

// ================= USER ↔ CHALLENGE =================
exports.listUserChallenges = async (req, res) => {
  const userId = req.query.user_id ? parseInt(req.query.user_id, 10) : null;
  try {
    let sql = `SELECT uc.user_id, uc.challenge_id, uc.status, uc.progress_percentage,
      c.title, c.description, c.duration_days
      FROM user_challenges uc
      JOIN challenges c ON c.challenge_id = uc.challenge_id`;
    const params = [];
    if (userId) {
      sql += " WHERE uc.user_id = ?";
      params.push(userId);
    }
    sql += " ORDER BY uc.user_id ASC, c.challenge_id ASC";
    const rows = await dbQuery(sql, params);
    return res.status(200).json({ assignments: rows || [] });
  } catch (err) {
    console.error("admin listUserChallenges:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.assignUserChallenge = async (req, res) => {
  const userId = parseInt(req.body?.user_id, 10);
  const challengeId = parseInt(req.body?.challenge_id, 10);
  if (!userId || !challengeId) {
    return res.status(400).json({ message: "user_id and challenge_id required" });
  }
  try {
    await dbQuery(
      `INSERT INTO user_challenges (user_id, challenge_id, status, progress_percentage)
       VALUES (?, ?, 'active', 0)
       ON DUPLICATE KEY UPDATE status = 'active'`,
      [userId, challengeId]
    );
    return res.status(200).json({ message: "Assigned", user_id: userId, challenge_id: challengeId });
  } catch (err) {
    console.error("admin assignUserChallenge:", err.message || err);
    return res.status(500).json({ message: err.sqlMessage || "Database error" });
  }
};

exports.getSubscriptionSettings = async (req, res) => {
  try {
    const settings = await subscriptionService.getSettings();
    const stats = await subscriptionService.getProStats();
    return res.status(200).json({ settings, stats });
  } catch (err) {
    console.error("getSubscriptionSettings:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.patchSubscriptionSettings = async (req, res) => {
  try {
    const result = await subscriptionService.updateSettings(req.body || {});
    const stats = await subscriptionService.getProStats();
    return res.status(200).json({
      message: "Subscription settings updated",
      settings: result.settings,
      updated: result.updated,
      stats,
    });
  } catch (err) {
    console.error("patchSubscriptionSettings:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.patchUserSubscription = async (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (!id) return res.status(400).json({ message: "Invalid user id" });
  const b = req.body || {};
  try {
    if (b.revoke === true) {
      const data = await subscriptionService.revokePro(id);
      return res.status(200).json({
        message: "Pro access revoked",
        subscription: data?.subscription,
      });
    }
    if (b.extend_trial_days != null) {
      const days = parseInt(b.extend_trial_days, 10);
      const data = await subscriptionService.extendTrialDays(id, days);
      return res.status(200).json({
        message: `Trial extended by ${days} day(s)`,
        subscription: data?.subscription,
      });
    }
    if (b.grant_pro_days != null) {
      const days = Math.max(1, parseInt(b.grant_pro_days, 10) || 30);
      const until = new Date();
      until.setDate(until.getDate() + days);
      const data = await subscriptionService.grantProUntil(id, until, "admin");
      return res.status(200).json({
        message: `Pro granted for ${days} day(s)`,
        subscription: data?.subscription,
      });
    }
    if (b.grant_pro_until) {
      const until = new Date(b.grant_pro_until);
      if (Number.isNaN(until.getTime())) {
        return res.status(400).json({ message: "Invalid grant_pro_until date" });
      }
      const data = await subscriptionService.grantProUntil(id, until, "admin");
      return res.status(200).json({
        message: "Pro granted until date",
        subscription: data?.subscription,
      });
    }
    if (b.start_trial === true) {
      const data = await subscriptionService.startTrialForUser(id, { force: true });
      return res.status(200).json({
        message: "Trial started",
        subscription: data,
      });
    }
    return res.status(400).json({
      message:
        "Provide revoke, extend_trial_days, grant_pro_days, grant_pro_until, or start_trial",
    });
  } catch (err) {
    console.error("patchUserSubscription:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.removeUserChallenge = async (req, res) => {
  const userId = parseInt(req.params.userId, 10);
  const challengeId = parseInt(req.params.challengeId, 10);
  if (!userId || !challengeId) {
    return res.status(400).json({ message: "Invalid ids" });
  }
  try {
    await dbQuery(
      "DELETE FROM user_challenges WHERE user_id = ? AND challenge_id = ?",
      [userId, challengeId]
    );
    return res.status(200).json({ message: "Removed", user_id: userId, challenge_id: challengeId });
  } catch (err) {
    console.error("admin removeUserChallenge:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};