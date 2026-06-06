// controllers/authController.js
const util = require("util");
const db = require("../config/db");
const bcrypt = require("bcryptjs");
const jwt = require("jsonwebtoken");
const nodemailer = require("nodemailer");
const {
  generateCoachReply,
  analyzeFoodImage,
  heuristicFallback,
  workoutTargetMinutesForGoal,
  calorieProgressForGoal,
  buildUserCalorieRecord,
  computeDailyCalorieTarget,
} = require("../services/aiCoachService");
const { insertUserNotification } = require("../services/notificationService");
const {
  normalizeApiRoleFromRoleName,
  sqlRoleNameSubquery,
  normalizedAdminEmailFromEnv,
  roleTableSql,
} = require("../services/roleHelper");
const { buildWeightInsight } = require("../services/insightsService");
const {
  reconcileDashboardVisit,
  addXp,
} = require("../services/gamificationService");
const { generateWorkoutForUser } = require("../services/workoutGeneratorService");
const subscriptionService = require("../services/subscriptionService");
const { bumpSingleChallenge } = require("../services/challengeProgressService");
const {
  fetchWeeklyPerformance,
  formatWeeklyBlock,
} = require("../services/coachWeeklyService");

const dbQuery = util.promisify(db.query).bind(db);

function createMailTransporter() {
  if (
    !process.env.SMTP_HOST ||
    !process.env.SMTP_PORT ||
    !process.env.SMTP_USER ||
    !process.env.SMTP_PASS
  ) {
    console.error("SMTP configuration is missing in .env");
    return null;
  }

  return nodemailer.createTransport({
    host: process.env.SMTP_HOST,
    port: Number(process.env.SMTP_PORT),
    secure: Number(process.env.SMTP_PORT) === 465,
    auth: {
      user: process.env.SMTP_USER,
      pass: process.env.SMTP_PASS,
    },
  });
}

// ================= PASSWORD VALIDATION =================
function isStrongPassword(password) {
  const regex =
    /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[@$!%*?&]).{8,}$/;
  return regex.test(password);
}

// ================= EMAIL VALIDATION =================
function isValidEmail(email) {
  const regex =
    /^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$/;
  return regex.test(email);
}

// ================= REGISTER =================
exports.register = async (req, res) => {
  try {
    let { name, email, password } = req.body;

    email = email.toLowerCase();

    // 🔎 Check email format
    if (!isValidEmail(email)) {
      return res.status(400).json({
        field: "email",
        message: "Please enter a valid email address",
      });
    }

    // 🔎 Check password strength
    if (!isStrongPassword(password)) {
      return res.status(400).json({
        field: "password",
        message:
          "Password must be 8+ chars, include uppercase, lowercase, number & symbol",
      });
    }

    // 🔎 Check duplicate email or username
    db.query(
      "SELECT * FROM users WHERE email = ? OR name = ?",
      [email, name],
      async (err, result) => {
        if (err) {
          console.error(err);
          return res.status(500).json({ message: "Database error" });
        }

        if (result.length > 0) {
          if (result[0].email === email) {
            return res.status(400).json({
              field: "email",
              message: "Email already exists",
            });
          }

          if (result[0].name === name) {
            return res.status(400).json({
              field: "name",
              message: "Username already exists",
            });
          }
        }

        const hashedPassword = await bcrypt.hash(password, 10);

        db.query(
          `INSERT INTO users (name, email, password, role_id) VALUES (?, ?, ?, (
             SELECT r.role_id FROM ${roleTableSql()} r WHERE LOWER(TRIM(r.role_name)) = 'user' ORDER BY r.role_id ASC LIMIT 1
           ))`,
          [name, email, hashedPassword],
          async (err, insertResult) => {
            if (err) {
              console.error(err);
              return res.status(500).json({
                message:
                  "Insert failed (check users.role_id FK and roles table has a 'user' row — set DB_ROLE_TABLE if needed, restart server)",
              });
            }

            const userId = insertResult?.insertId;
            let subscription = null;
            if (userId) {
              try {
                subscription = await subscriptionService.startTrialForUser(userId);
              } catch (trialErr) {
                console.warn("startTrialForUser:", trialErr.message || trialErr);
              }
            }

            res.status(201).json({
              message: "Registered successfully ✅",
              subscription,
            });
          }
        );
      }
    );
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Server error" });
  }
};

// ================= LOGIN =================
exports.login = (req, res) => {
  const { email, password } = req.body;

  // 🔎 تأكد من وجود secret
  if (!process.env.JWT_SECRET) {
    console.error("JWT_SECRET not set in .env");
    return res.status(500).json({ message: "Server configuration error" });
  }

  const loginEmail = String(email || "").trim().toLowerCase();

  db.query(
    `SELECT u.*, ${sqlRoleNameSubquery("u")} AS _role_nm FROM users u WHERE LOWER(TRIM(u.email)) = ?`,
    [loginEmail],
    async (err, result) => {
      if (err) {
        console.error(err);
        return res.status(500).json({ message: "Database error" });
      }

      if (result.length === 0) {
        return res
          .status(400)
          .json({ message: "User not found" });
      }

      const user = result[0];

      const isMatch = await bcrypt.compare(
        password,
        user.password
      );

      if (!isMatch) {
        return res
          .status(400)
          .json({ message: "Wrong password" });
      }

      const adminEnv = normalizedAdminEmailFromEnv();
      if (adminEnv && loginEmail === adminEnv) {
        try {
          await dbQuery(
            `UPDATE users SET role_id = (
               SELECT r.role_id FROM ${roleTableSql()} r WHERE LOWER(TRIM(r.role_name)) = 'admin' ORDER BY r.role_id ASC LIMIT 1
             ) WHERE user_id = ?`,
            [user.user_id]
          );
          const rr = await dbQuery(
            `SELECT ${sqlRoleNameSubquery("u")} AS _role_nm FROM users u WHERE u.user_id = ?`,
            [user.user_id]
          );
          if (rr && rr[0]) {
            user._role_nm = rr[0]._role_nm;
          }
        } catch (promoErr) {
          console.error("ADMIN_EMAIL promote on login:", promoErr.message || promoErr);
        }
      }

      const token = jwt.sign(
        { id: user.user_id, email: user.email },
        process.env.JWT_SECRET,  
        { expiresIn: "1d" }
      );

      const apiRole = normalizeApiRoleFromRoleName(user._role_nm);
      delete user._role_nm;

      let subscription = null;
      try {
        subscription = await subscriptionService.getMemberSubscription(user.user_id);
      } catch (subErr) {
        console.warn("ensureTrialForMember (login):", subErr.message || subErr);
      }

      res.status(200).json({
        message: "Login successful ✅",
        token,
        user: {
          id: user.user_id,
          name: user.name,
          email: user.email,
          age: user.age,
          height: user.height,
          weight: user.weight,
          gender: user.gender,
          goal: user.goal,
          role: apiRole,
          subscription,
        },
      });
    }
  );
};

// ================= REQUEST PASSWORD RESET (send code to email) =================
exports.requestPasswordReset = (req, res) => {
  let { email } = req.body;

  if (!email) {
    return res
      .status(400)
      .json({ message: "Please provide your email address" });
  }

  email = email.toLowerCase();

  if (!isValidEmail(email)) {
    return res
      .status(400)
      .json({ message: "Please enter a valid email address" });
  }

  if (!process.env.JWT_SECRET) {
    console.error("JWT_SECRET not set in .env");
    return res.status(500).json({ message: "Server configuration error" });
  }

  const transporter = createMailTransporter();
  if (!transporter) {
    return res
      .status(500)
      .json({ message: "Email service is not configured on the server" });
  }

  db.query(
    "SELECT * FROM users WHERE email = ?",
    [email],
    async (err, result) => {
      if (err) {
        console.error(err);
        return res.status(500).json({ message: "Database error" });
      }

      if (result.length === 0) {
        return res
          .status(404)
          .json({ message: "No account found with this email" });
      }

      const user = result[0];

      const code = Math.floor(100000 + Math.random() * 900000).toString();

      const resetToken = jwt.sign(
        {
          id: user.user_id,
          email: user.email,
          code,
        },
        process.env.JWT_SECRET,
        { expiresIn: "15m" }
      );

      const mailOptions = {
        from: process.env.SMTP_FROM || process.env.SMTP_USER,
        to: email,
        subject: "Finesse – Password reset code",
        text: `Your password reset code is: ${code}\n\nThis code will expire in 15 minutes.\nIf you did not request this, please ignore this email.`,
      };

      try {
        await transporter.sendMail(mailOptions);
        return res.status(200).json({
          message: "Password reset code has been sent to your email.",
          resetToken,
        });
      } catch (mailError) {
        console.error("Error sending reset email:", mailError);
        return res
          .status(500)
          .json({ message: "Failed to send reset email" });
      }
    }
  );
};

// ================= RESET PASSWORD (verify code + set new password) =================
exports.resetPassword = async (req, res) => {
  const { email, resetToken, code, newPassword } = req.body;

  if (!email || !resetToken || !code || !newPassword) {
    return res
      .status(400)
      .json({ message: "Email, code, new password and token are required" });
  }

  if (!isStrongPassword(newPassword)) {
    return res.status(400).json({
      field: "password",
      message:
        "Password must be 8+ chars, include uppercase, lowercase, number & symbol",
    });
  }

  if (!process.env.JWT_SECRET) {
    console.error("JWT_SECRET not set in .env");
    return res.status(500).json({ message: "Server configuration error" });
  }

  try {
    const payload = jwt.verify(resetToken, process.env.JWT_SECRET);

    if (
      payload.email.toLowerCase() !== email.toLowerCase() ||
      payload.code !== code
    ) {
      return res.status(400).json({ message: "Invalid code or token" });
    }

    const hashedPassword = await bcrypt.hash(newPassword, 10);

    db.query(
      "UPDATE users SET password = ? WHERE email = ?",
      [hashedPassword, email.toLowerCase()],
      (err) => {
        if (err) {
          console.error(err);
          return res.status(500).json({ message: "Database error" });
        }

        return res.status(200).json({
          message: "Password has been reset successfully. You can now log in.",
        });
      }
    );
  } catch (error) {
    console.error("Error verifying reset token:", error);
    return res
      .status(400)
      .json({ message: "Reset link expired or invalid. Please try again." });
  }
};
/////update user info (requires Bearer token — user_id from JWT)
exports.updateInfo = (req, res) => {
  const userId = req.userId;
  const { age, height, weight, gender, goal } = req.body;

  if (
    age == null ||
    height == null ||
    weight == null ||
    !gender ||
    !goal
  ) {
    return res.status(400).json({ message: "Missing profile fields" });
  }

  const rawPace = String(req.body.goal_pace || "moderate").toLowerCase();
  const goal_pace =
    rawPace === "slow" || rawPace === "fast" ? rawPace : "moderate";

  let goal_target_date = null;
  if (goal === "maintain") {
    goal_target_date = null;
  } else if (req.body.goal_target_date != null && req.body.goal_target_date !== "") {
    const ds = String(req.body.goal_target_date).trim().slice(0, 10);
    if (/^\d{4}-\d{2}-\d{2}$/.test(ds)) goal_target_date = ds;
  }

  let target_weight = null;
  if (goal === "maintain") {
    target_weight = null;
  } else if (req.body.target_weight != null && req.body.target_weight !== "") {
    const tw = parseFloat(req.body.target_weight, 10);
    if (Number.isFinite(tw) && tw >= 25 && tw <= 400) target_weight = tw;
  }

  let daily_steps_goal = 8000;
  if (req.body.daily_steps_goal != null && req.body.daily_steps_goal !== "") {
    const sg = parseInt(req.body.daily_steps_goal, 10);
    if (Number.isFinite(sg) && sg >= 2000 && sg <= 40000) daily_steps_goal = sg;
  }

  db.query(
    `UPDATE users SET age=?, height=?, weight=?, gender=?, goal=?,
     goal_pace=?, goal_target_date=?, target_weight=?, daily_steps_goal=?
     WHERE user_id=?`,
    [
      age,
      height,
      weight,
      gender,
      goal,
      goal_pace,
      goal_target_date,
      target_weight,
      daily_steps_goal,
      userId,
    ],
    (err) => {
      if (err) {
        console.error(err);
        if (String(err.message || "").includes("Unknown column")) {
          return res.status(503).json({
            message:
              "Database missing preference columns. Run backend/sql/user_preferences_steps.sql in MySQL.",
          });
        }
        return res.status(500).json({ message: "Database error" });
      }

      const profile = {
        age,
        height,
        weight,
        gender,
        goal,
        goal_pace,
        goal_target_date,
        target_weight,
      };
      const snap = buildUserCalorieRecord(profile);

      db.query(
        `INSERT INTO user_calories (user_id, bmr, tdee, daily_calories, protein, carbs, fats)
         VALUES (?, ?, ?, ?, ?, ?, ?)`,
        [
          userId,
          snap.bmr,
          snap.tdee,
          snap.daily_calories,
          snap.protein,
          snap.carbs,
          snap.fats,
        ],
        (insErr) => {
          if (insErr) {
            console.error(
              "user_calories insert (check table exists):",
              insErr.message
            );
          }
          return res.json({ message: "User info updated successfully" });
        }
      );
    }
  );
};

/** Log or replace step count for a calendar day (manual entry; device sync can be added later). */
exports.setDailySteps = (req, res) => {
  const userId = req.userId;
  const steps = parseInt(req.body.steps, 10);
  if (!Number.isFinite(steps) || steps < 0 || steps > 200000) {
    return res
      .status(400)
      .json({ message: "steps must be a number between 0 and 200000" });
  }
  const recordDate =
    typeof req.body.record_date === "string" &&
    /^\d{4}-\d{2}-\d{2}$/.test(req.body.record_date.trim())
      ? req.body.record_date.trim()
      : new Date().toISOString().split("T")[0];

  const sql = `INSERT INTO daily_steps (user_id, record_date, steps) VALUES (?, ?, ?)
    ON DUPLICATE KEY UPDATE steps = VALUES(steps)`;
  db.query(sql, [userId, recordDate, steps], (err) => {
    if (err) {
      console.error("setDailySteps:", err.message || err);
      if (String(err.message || "").includes("doesn't exist")) {
        return res.status(503).json({
          message:
            "daily_steps table missing. Restart server or run user_preferences_steps.sql.",
        });
      }
      return res.status(500).json({ message: "Database error" });
    }
    return res.status(200).json({ message: "Saved", record_date: recordDate, steps });
  });
};

exports.getStepsForDate = (req, res) => {
  const userId = req.userId;
  const d =
    typeof req.query.date === "string" &&
    /^\d{4}-\d{2}-\d{2}$/.test(req.query.date.trim())
      ? req.query.date.trim()
      : new Date().toISOString().split("T")[0];
  db.query(
    "SELECT steps FROM daily_steps WHERE user_id = ? AND record_date = ? LIMIT 1",
    [userId, d],
    (err, rows) => {
      if (err) {
        console.error(err);
        return res.status(500).json({ message: "Database error" });
      }
      const steps = rows && rows[0] ? Number(rows[0].steps) || 0 : 0;
      return res.status(200).json({ record_date: d, steps });
    }
  );
};

// ================= GET USER DATA =================
exports.getUserData = (req, res) => {
  const userId = req.userId; // موجود بعد verifyToken
  const sql = `SELECT u.*, ${sqlRoleNameSubquery("u")} AS _role_nm FROM users u WHERE u.user_id = ?`;
  db.query(sql, [userId], (err, result) => {
    if (err) return res.status(500).json({ message: "Database error" });
    if (result.length === 0) {
      return res.status(404).json({ message: "User not found" });
    }
    const user = result[0];
    db.query(
      `SELECT bmr, tdee, daily_calories, protein, carbs, fats, created_at
       FROM user_calories WHERE user_id = ? ORDER BY created_at DESC LIMIT 1`,
      [userId],
      (e2, ucRows) => {
        if (!e2 && ucRows && ucRows[0]) {
          user.latest_calories = ucRows[0];
        }
        delete user.password;
        user.role = normalizeApiRoleFromRoleName(user._role_nm);
        delete user._role_nm;
        delete user.user_role;
        subscriptionService
          .getMemberSubscription(userId)
          .then((subscription) => {
            user.subscription = subscription;
            res.status(200).json(user);
          })
          .catch((subErr) => {
            console.warn("getMemberSubscription (getUserData):", subErr.message || subErr);
            res.status(200).json(user);
          });
      }
    );
  });
};

// ================= PROFILE IMAGE (data URL stored in DB) =================
exports.updateProfileImage = (req, res) => {
  const userId = req.userId;
  let value = req.body.profile_image;
  if (value === undefined || value === null) {
    return res.status(400).json({ message: "profile_image is required" });
  }
  if (typeof value !== "string") {
    return res.status(400).json({ message: "profile_image must be a string" });
  }
  const trimmed = value.trim();
  if (trimmed === "") {
    return db.query(
      "UPDATE users SET profile_image = NULL WHERE user_id = ?",
      [userId],
      (err, result) => {
        if (err) {
          console.error("updateProfileImage clear:", err.message);
          return res.status(500).json({ message: "Database error" });
        }
        if (result.affectedRows === 0) {
          return res.status(404).json({ message: "User not found" });
        }
        return res.status(200).json({ message: "Profile image removed" });
      }
    );
  }
  if (trimmed.length > 2_000_000) {
    return res.status(400).json({ message: "Image too large" });
  }
  if (!trimmed.startsWith("data:image/")) {
    return res
      .status(400)
      .json({ message: "profile_image must be a data:image/...;base64,... URL" });
  }
  db.query(
    "UPDATE users SET profile_image = ? WHERE user_id = ?",
    [trimmed, userId],
    (err, result) => {
      if (err) {
        console.error("updateProfileImage:", err.message);
        return res.status(500).json({ message: "Database error" });
      }
      if (result.affectedRows === 0) {
        return res.status(404).json({ message: "User not found" });
      }
      return res.status(200).json({ message: "Profile image updated" });
    }
  );
};

// ================= GET USER MEALS =================
exports.getMealsToday = (req, res) => {
  const today = new Date().toISOString().split("T")[0];
  db.query(
    "SELECT goal FROM users WHERE user_id = ?",
    [req.userId],
    (e, gr) => {
      if (e) return res.status(500).json({ message: "Database error" });
      const goal = gr[0]?.goal ?? null;
      let sql = `
    SELECT m.*, fc.category_name
    FROM meal_plan_details mpd
    JOIN meal_plans mp ON mp.plan_id = mpd.plan_id
    JOIN meals m ON m.meal_id = mpd.meal_id
    LEFT JOIN food_categories fc ON fc.category_id = m.category_id
    WHERE mp.user_id = ? AND mp.plan_date = ?`;
      const params = [req.userId, today];
      if (goal) {
        sql += " AND (m.goal_type IS NULL OR m.goal_type = ?)";
        params.push(goal);
      }
      db.query(sql, params, (err, result) => {
        if (err) return res.status(500).json({ message: "Database error" });
        res.status(200).json(result);
      });
    }
  );
};

// ================= GET USER EXERCISES =================
exports.getExercisesToday = (req, res) => {
  const { weekStart, day } = req.query;
  if (!weekStart || day === undefined || day === "") {
    return res
      .status(400)
      .json({ message: "weekStart and day query params are required" });
  }
  db.query(
    "SELECT goal FROM users WHERE user_id = ?",
    [req.userId],
    (e, gr) => {
      if (e) return res.status(500).json({ message: "Database error" });
      const goal = gr[0]?.goal ?? null;
      let sql = `
    SELECT e.* FROM workout_plan_details wpd
    JOIN workout_plans wp ON wp.workout_plan_id = wpd.workout_plan_id
    JOIN exercises e ON e.exercise_id = wpd.exercise_id
    WHERE wp.user_id = ? AND wp.week_start = ? AND wpd.day = ?`;
      const params = [req.userId, weekStart, day];
      if (goal) {
        sql += " AND (e.goal_type IS NULL OR e.goal_type = ?)";
        params.push(goal);
      }
      db.query(sql, params, (err, result) => {
        if (err) return res.status(500).json({ message: "Database error" });
        res.status(200).json(result);
      });
    }
  );
};

// Get Progress (+ coach-style insight text)
exports.getProgress = async (req, res) => {
  try {
    const u = await dbQuery("SELECT goal FROM users WHERE user_id = ? LIMIT 1", [
      req.userId,
    ]);
    const goal = u[0]?.goal || null;
    const result = await dbQuery(
      "SELECT * FROM progress WHERE user_id = ? ORDER BY record_date ASC",
      [req.userId]
    );
    const rows = Array.isArray(result) ? result : [];
    const insight = buildWeightInsight(rows, goal);
    return res.status(200).json({ entries: rows, insight });
  } catch (e) {
    console.error("getProgress:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};

// Log or update weight for a calendar day (updates profile weight to match)
exports.logWeightEntry = (req, res) => {
  const userId = req.userId;
  const w = parseFloat(req.body.weight, 10);
  if (!Number.isFinite(w) || w < 25 || w > 400) {
    return res.status(400).json({ message: "Weight must be between 25 and 400 kg" });
  }
  let bodyFat = null;
  if (req.body.body_fat != null && req.body.body_fat !== "") {
    const bf = parseFloat(req.body.body_fat, 10);
    if (!Number.isFinite(bf) || bf < 3 || bf > 70) {
      return res.status(400).json({ message: "Body fat must be between 3 and 70%" });
    }
    bodyFat = bf;
  }
  const recordDate =
    typeof req.body.record_date === "string" &&
    /^\d{4}-\d{2}-\d{2}$/.test(req.body.record_date)
      ? req.body.record_date
      : new Date().toISOString().split("T")[0];

  const finish = (err) => {
    if (err) {
      console.error("logWeightEntry:", err.message || err);
      return res.status(500).json({ message: "Database error" });
    }
    db.query(
      "UPDATE users SET weight = ? WHERE user_id = ?",
      [w, userId],
      (uErr) => {
        if (uErr) console.error("users.weight sync:", uErr.message || uErr);
        return res.status(200).json({ message: "Logged", record_date: recordDate });
      }
    );
  };

  db.query(
    "SELECT progress_id FROM progress WHERE user_id = ? AND record_date = ? LIMIT 1",
    [userId, recordDate],
    (selErr, rows) => {
      if (selErr) {
        console.error(selErr);
        return res.status(500).json({ message: "Database error" });
      }
      if (rows && rows[0]) {
        db.query(
          "UPDATE progress SET weight = ?, body_fat = ? WHERE progress_id = ?",
          [w, bodyFat, rows[0].progress_id],
          finish
        );
      } else {
        db.query(
          "INSERT INTO progress (user_id, weight, body_fat, record_date) VALUES (?, ?, ?, ?)",
          [userId, w, bodyFat, recordDate],
          finish
        );
      }
    }
  );
};

exports.setWeightTarget = (req, res) => {
  const t = parseFloat(req.body.target_weight, 10);
  if (!Number.isFinite(t) || t < 25 || t > 400) {
    return res.status(400).json({ message: "Target must be between 25 and 400 kg" });
  }
  db.query(
    "UPDATE users SET target_weight = ? WHERE user_id = ?",
    [t, req.userId],
    (err) => {
      if (err) {
        console.error(err);
        if (String(err.message || "").includes("Unknown column")) {
          return res.status(503).json({
            message:
              "Database missing target_weight column. Run: ALTER TABLE users ADD COLUMN target_weight DECIMAL(6,2) NULL;",
          });
        }
        return res.status(500).json({ message: "Database error" });
      }
      return res.status(200).json({ message: "Updated" });
    }
  );
};

// Get Water Tracking Today
exports.getWaterToday = (req, res) => {
  const date = req.query.date;
  const sql = "SELECT SUM(amount_ml) as total_ml FROM water_tracking WHERE user_id = ? AND record_date = ?";
  db.query(sql, [req.userId, date], (err, result) => {
    if (err) return res.status(500).json({ message: "Database error" });
    res.status(200).json(result[0]);
  });
};
// إضافة سجل الماء
exports.addWater = (req, res) => {
  const { amount_ml } = req.body;
  const today = new Date().toISOString().split("T")[0];
  const sql = "INSERT INTO water_tracking (user_id, amount_ml, record_date) VALUES (?, ?, ?)";

  db.query(sql, [req.userId, amount_ml, today], (err) => {
    if (err) return res.status(500).json({ message: "Database error" });
    res.status(200).json({ message: "Water added successfully" });
  });
};

// ================= MEAL INTAKE (logged calories) =================
exports.logMealIntake = (req, res) => {
  const userId = req.userId;
  const { meal_id, calories, note } = req.body;
  const cal = parseInt(calories, 10);
  if (!Number.isFinite(cal) || cal < 1 || cal > 8000) {
    return res
      .status(400)
      .json({ message: "Calories must be between 1 and 8000" });
  }
  const today = new Date().toISOString().split("T")[0];
  const trimmedNote =
    typeof note === "string" && note.trim()
      ? note.trim().slice(0, 255)
      : null;

  if (meal_id != null && meal_id !== "") {
    const mid = parseInt(meal_id, 10);
    if (!Number.isFinite(mid)) {
      return res.status(400).json({ message: "Invalid meal_id" });
    }
    const sql = `INSERT INTO meal_intake (user_id, record_date, meal_id, calories, note)
      VALUES (?, ?, ?, ?, ?)
      ON DUPLICATE KEY UPDATE calories = VALUES(calories), note = VALUES(note)`;
    db.query(sql, [userId, today, mid, cal, trimmedNote], async (err) => {
      if (err) {
        console.error(err);
        return res.status(500).json({ message: "Database error" });
      }
      await addXp(dbQuery, userId, 12);
      return res.status(200).json({ message: "Logged" });
    });
  } else {
    const sql = `INSERT INTO meal_intake (user_id, record_date, meal_id, calories, note)
      VALUES (?, ?, NULL, ?, ?)`;
    db.query(sql, [userId, today, cal, trimmedNote], async (err) => {
      if (err) {
        console.error(err);
        return res.status(500).json({ message: "Database error" });
      }
      await addXp(dbQuery, userId, 12);
      return res.status(200).json({ message: "Logged" });
    });
  }
};

// ================= WORKOUT LOG (completed minutes toward daily goal) =================
exports.logWorkoutSession = (req, res) => {
  const userId = req.userId;
  const minutes = parseInt(req.body.minutes, 10);
  if (!Number.isFinite(minutes) || minutes < 1 || minutes > 240) {
    return res
      .status(400)
      .json({ message: "Minutes must be between 1 and 240" });
  }
  const today = new Date().toISOString().split("T")[0];
  const trimmedNote =
    typeof req.body.note === "string" && req.body.note.trim()
      ? req.body.note.trim().slice(0, 255)
      : null;

  db.query(
    "INSERT INTO workout_log (user_id, record_date, minutes, note) VALUES (?, ?, ?, ?)",
    [userId, today, minutes, trimmedNote],
    async (err) => {
      if (err) {
        console.error("workout_log insert:", err.message || err);
        return res.status(500).json({ message: "Database error" });
      }
      await addXp(dbQuery, userId, 25);
      return res.status(200).json({ message: "Logged" });
    }
  );
};

/** Goal-aware session from exercises table (beginner / lose / gain heuristics). */
exports.generateMyWorkout = async (req, res) => {
  try {
    const out = await generateWorkoutForUser(dbQuery, req.userId, {
      experience: req.body?.experience,
    });
    if (!out.exercises.length) {
      return res.status(404).json({
        message:
          "No exercises found in the catalog. Seed the exercises table first.",
      });
    }
    return res.status(200).json(out);
  } catch (e) {
    console.error("generateMyWorkout:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.deleteMealIntake = (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (!Number.isFinite(id)) {
    return res.status(400).json({ message: "Invalid id" });
  }
  db.query(
    "DELETE FROM meal_intake WHERE intake_id = ? AND user_id = ?",
    [id, req.userId],
    (err, result) => {
      if (err) {
        console.error(err);
        return res.status(500).json({ message: "Database error" });
      }
      if (result.affectedRows === 0) {
        return res.status(404).json({ message: "Entry not found" });
      }
      return res.status(200).json({ message: "Removed" });
    }
  );
};

function enrichDashboardPayload(dashboard) {
  const u = dashboard.user;
  const uc = dashboard.userCalories;
  const computed = buildUserCalorieRecord(u);
  const meals = dashboard.todayMeals || [];
  const plannedCaloriesToday = meals.reduce(
    (s, m) => s + (Number(m.calories) || 0),
    0
  );
  const intakeRows = Array.isArray(dashboard.mealIntakeLog)
    ? dashboard.mealIntakeLog
    : [];
  const consumed = intakeRows.reduce(
    (s, r) => s + (Number(r.calories) || 0),
    0
  );
  const dailyTarget =
    uc && uc.daily_calories != null
      ? Number(uc.daily_calories)
      : computed.daily_calories;
  const proteinTargetG =
    uc && uc.protein != null ? Number(uc.protein) : computed.protein;
  const carbsTargetG =
    uc && uc.carbs != null ? Number(uc.carbs) : computed.carbs;
  const fatsTargetG =
    uc && uc.fats != null ? Number(uc.fats) : computed.fats;
  const bmr =
    uc && uc.bmr != null ? Number(uc.bmr) : computed.bmr;
  const tdee =
    uc && uc.tdee != null ? Number(uc.tdee) : computed.tdee;
  dashboard.nutrition = {
    dailyTarget,
    consumedToday: consumed,
    plannedCaloriesToday,
    remainingCalories: Math.max(0, dailyTarget - consumed),
    calorieProgress: calorieProgressForGoal(consumed, dailyTarget, u?.goal),
    proteinTargetG,
    carbsTargetG,
    fatsTargetG,
    bmr,
    tdee,
  };
  dashboard.workoutGoalMinutes = workoutTargetMinutesForGoal(
    u?.goal,
    u?.goal_pace
  );
  const stepsGoal =
    u && Number(u.daily_steps_goal) > 0 ? Number(u.daily_steps_goal) : 8000;
  const stepsToday =
    dashboard.stepsToday != null && Number.isFinite(Number(dashboard.stepsToday))
      ? Math.max(0, Number(dashboard.stepsToday))
      : 0;
  dashboard.activity = {
    stepsToday,
    stepsGoal,
    progress: stepsGoal > 0 ? Math.min(1, stepsToday / stepsGoal) : 0,
  };
  const wm = Number(dashboard.water?.today_ml) || 0;
  const mlPerCup = 250;
  const goalCups = 8;
  dashboard.water.goal_ml = mlPerCup * goalCups;
  dashboard.water.goal_cups = goalCups;
  dashboard.water.ml_per_cup = mlPerCup;
  dashboard.water.cups_drunk = Math.min(goalCups, Math.floor(wm / mlPerCup));

  const workoutDone = Number(dashboard.workoutCompletedMinutes) || 0;
  const workoutGoal = Number(dashboard.workoutGoalMinutes) || 30;
  dashboard.workout = {
    completedMinutes: workoutDone,
    plannedSessionMinutes: Number(dashboard.todayWorkout?.totalMinutes) || 0,
    goalMinutes: workoutGoal,
    progress: workoutGoal > 0 ? Math.min(1, workoutDone / workoutGoal) : 0,
  };

  const prog = Array.isArray(dashboard.progress) ? [...dashboard.progress] : [];
  prog.sort((a, b) =>
    String(a.record_date || "").localeCompare(String(b.record_date || ""))
  );
  dashboard.progressInsight = buildWeightInsight(prog, u?.goal);
}

// AI Chat (Groq only, or heuristic fallback)
exports.sendAIMessage = async (req, res) => {
  const { message } = req.body;

  if (!message || typeof message !== "string" || !message.trim()) {
    return res.status(400).json({ message: "Message is required" });
  }

  const trimmed = message.trim();
  const today = new Date().toISOString().split("T")[0];

  try {
    const rows = await dbQuery(
      `SELECT name, age, height, weight, gender, goal, goal_pace, goal_target_date,
              target_weight, daily_steps_goal
       FROM users WHERE user_id = ?`,
      [req.userId]
    );
    const user = Array.isArray(rows) && rows[0] ? rows[0] : null;

    let stepsTodayVal = null;
    let stepsGoalVal = null;
    if (user) {
      stepsGoalVal =
        user.daily_steps_goal != null && Number(user.daily_steps_goal) > 0
          ? Number(user.daily_steps_goal)
          : 8000;
      try {
        const sd = await dbQuery(
          "SELECT steps FROM daily_steps WHERE user_id = ? AND record_date = ? LIMIT 1",
          [req.userId, today]
        );
        if (sd && sd[0]) stepsTodayVal = Number(sd[0].steps) || 0;
        else stepsTodayVal = 0;
      } catch (e) {
        console.error("daily_steps (AI):", e.message || e);
      }
    }
    let mealRows = [];
    let waterMl = 0;
    if (user) {
      const g = user.goal;
      const mealsSql = g
        ? `
        SELECT m.meal_id, m.name, m.calories, m.meal_type
        FROM meal_plan_details mpd
        JOIN meal_plans mp ON mp.plan_id = mpd.plan_id
        JOIN meals m ON m.meal_id = mpd.meal_id
        WHERE mp.user_id = ? AND mp.plan_date = ?
          AND (m.goal_type IS NULL OR m.goal_type = ?)
      `
        : `
        SELECT m.meal_id, m.name, m.calories, m.meal_type
        FROM meal_plan_details mpd
        JOIN meal_plans mp ON mp.plan_id = mpd.plan_id
        JOIN meals m ON m.meal_id = mpd.meal_id
        WHERE mp.user_id = ? AND mp.plan_date = ?
      `;
      const mealParams = g ? [req.userId, today, g] : [req.userId, today];
      const waterSql =
        "SELECT COALESCE(SUM(amount_ml), 0) AS total_ml FROM water_tracking WHERE user_id = ? AND record_date = ?";
      const [mRes, wRes] = await Promise.all([
        dbQuery(mealsSql, mealParams),
        dbQuery(waterSql, [req.userId, today]),
      ]);
      mealRows = Array.isArray(mRes) ? mRes : [];
      waterMl =
        wRes && wRes[0] ? Number(wRes[0].total_ml) || 0 : 0;
    }

    let loggedCaloriesToday = 0;
    try {
      const ir = await dbQuery(
        "SELECT COALESCE(SUM(calories),0) AS total FROM meal_intake WHERE user_id = ? AND record_date = ?",
        [req.userId, today]
      );
      if (ir && ir[0]) loggedCaloriesToday = Number(ir[0].total) || 0;
    } catch (e) {
      console.error("meal_intake sum:", e.message || e);
    }

    let mealCatalog = [];
    try {
      const g = user?.goal;
      const catSql = g
        ? `SELECT meal_id, name, calories, meal_type, goal_type FROM meals
           WHERE goal_type IS NULL OR goal_type = ?
           ORDER BY name ASC LIMIT 45`
        : `SELECT meal_id, name, calories, meal_type, goal_type FROM meals
           ORDER BY name ASC LIMIT 45`;
      const catParams = g ? [g] : [];
      const cRes = await dbQuery(catSql, catParams);
      mealCatalog = Array.isArray(cRes) ? cRes : [];
    } catch (e) {
      console.error("meal catalog (AI):", e.message || e);
    }

    // ── Weekly 7-day performance block for AI context ─────────────────────────
    let weeklyBlock = "";
    try {
      const calorieTarget = computeDailyCalorieTarget(user);
      const stepsGoalForWeekly =
        user?.daily_steps_goal != null && Number(user.daily_steps_goal) > 0
          ? Number(user.daily_steps_goal)
          : 8000;
      const weekly = await fetchWeeklyPerformance(dbQuery, req.userId, user, {
        calorieTarget,
        stepsGoal: stepsGoalForWeekly,
        workoutGoalMin: workoutTargetMinutesForGoal(user?.goal, user?.goal_pace),
      });
      weeklyBlock = formatWeeklyBlock(weekly);
    } catch (e) {
      console.error("weeklyPerformance (AI):", e.message || e);
    }

    let responseText;
    let source = "fallback";

    try {
      const out = await generateCoachReply({
        message: trimmed,
        user,
        mealRows,
        waterMl,
        loggedCaloriesToday,
        stepsToday: stepsTodayVal,
        stepsGoal: stepsGoalVal,
        mealCatalog,
        weeklyBlock,
      });
      responseText = out.text;
      source = out.source || "fallback";
    } catch (aiErr) {
      console.error("AI provider error:", aiErr.message || aiErr);
      responseText = heuristicFallback(trimmed);
      source = "error_fallback";
    }

    await dbQuery(
      "INSERT INTO ai_chat_history (user_id, message, response) VALUES (?, ?, ?)",
      [req.userId, trimmed, responseText]
    );

    return res.status(200).json({ response: responseText, source });
  } catch (err) {
    console.error(err);
    return res.status(500).json({ message: "Database error" });
  }
};

// ================= DASHBOARD (HOME) =================
exports.getDashboard = (req, res) => {
  const userId = req.userId;
  const today = new Date().toISOString().split("T")[0];

  db.query(
    `SELECT u.user_id, u.name, u.email, u.age, u.height, u.weight, u.gender, u.goal, u.profile_image,
            u.goal_pace, u.goal_target_date, u.target_weight, u.daily_steps_goal,
            ${sqlRoleNameSubquery("u")} AS _role_nm
     FROM users u WHERE u.user_id = ?`,
    [userId],
    (err, userResult) => {
      if (err) {
        console.error(err);
        return res.status(500).json({ message: "Database error" });
      }
      if (userResult.length === 0) {
        return res.status(404).json({ message: "User not found" });
      }

      const uRow = userResult[0];
      uRow.role = normalizeApiRoleFromRoleName(uRow._role_nm);
      delete uRow._role_nm;
      const dashboard = { user: uRow };
      const userGoal = uRow.goal;

      db.query(
        `SELECT id, bmr, tdee, daily_calories, protein, carbs, fats, created_at
         FROM user_calories WHERE user_id = ? ORDER BY created_at DESC LIMIT 1`,
        [userId],
        (ucErr, ucRows) => {
          if (!ucErr && ucRows && ucRows[0]) {
            dashboard.userCalories = ucRows[0];
          }

          let mealsSql = `
        SELECT m.meal_id, m.name, m.calories, m.meal_type, m.protein, m.carbs, m.fats, m.goal_type, fc.category_name
        FROM meal_plan_details mpd
        JOIN meal_plans mp ON mp.plan_id = mpd.plan_id
        JOIN meals m ON m.meal_id = mpd.meal_id
        LEFT JOIN food_categories fc ON fc.category_id = m.category_id
        WHERE mp.user_id = ? AND mp.plan_date = ?`;
          const mealParams = [userId, today];
          if (userGoal) {
            mealsSql +=
              " AND (m.goal_type IS NULL OR m.goal_type = ?)";
            mealParams.push(userGoal);
          }

          db.query(mealsSql, mealParams, (mealsErr, mealsResult) => {
            if (mealsErr) {
              console.error(mealsErr);
              return res.status(500).json({ message: "Database error" });
            }

            dashboard.todayMeals = mealsResult || [];

            db.query(
              `SELECT intake_id, meal_id, calories, COALESCE(note,'') AS note
               FROM meal_intake WHERE user_id = ? AND record_date = ? ORDER BY intake_id ASC`,
              [userId, today],
              (inErr, inRows) => {
                if (inErr) {
                  console.error("meal_intake:", inErr.message);
                  dashboard.mealIntakeLog = [];
                } else {
                  dashboard.mealIntakeLog = inRows || [];
                }

                const waterSql =
                  "SELECT COALESCE(SUM(amount_ml), 0) AS total_ml FROM water_tracking WHERE user_id = ? AND record_date = ?";

                db.query(waterSql, [userId, today], (waterErr, waterResult) => {
              if (waterErr) {
                console.error(waterErr);
                return res.status(500).json({ message: "Database error" });
              }

              dashboard.water = {
                today_ml: waterResult[0]?.total_ml || 0,
              };

              const workoutLogSql =
                "SELECT COALESCE(SUM(minutes), 0) AS total_min FROM workout_log WHERE user_id = ? AND record_date = ?";

              db.query(
                workoutLogSql,
                [userId, today],
                (wlErr, wlRows) => {
                  if (wlErr) {
                    console.error("workout_log:", wlErr.message);
                    dashboard.workoutCompletedMinutes = 0;
                  } else {
                    dashboard.workoutCompletedMinutes =
                      Number(wlRows[0]?.total_min) || 0;
                  }

              const progressSql =
                "SELECT weight, body_fat, record_date FROM progress WHERE user_id = ? ORDER BY record_date DESC LIMIT 90";

              db.query(
                progressSql,
                [userId],
                (progressErr, progressResult) => {
                  if (progressErr) {
                    console.error(progressErr);
                    return res
                      .status(500)
                      .json({ message: "Database error" });
                  }

                  dashboard.progress = progressResult || [];

                  const now = new Date();
                  const jsDay = now.getDay();
                  const monday = new Date(
                    now.getFullYear(),
                    now.getMonth(),
                    now.getDate() - (jsDay === 0 ? 6 : jsDay - 1)
                  );
                  const weekStartStr = [
                    monday.getFullYear(),
                    String(monday.getMonth() + 1).padStart(2, "0"),
                    String(monday.getDate()).padStart(2, "0"),
                  ].join("-");
                  const planDayMonFirst = jsDay === 0 ? 7 : jsDay;
                  const dayNames = [
                    "Sunday",
                    "Monday",
                    "Tuesday",
                    "Wednesday",
                    "Thursday",
                    "Friday",
                    "Saturday",
                  ];
                  const todayName = dayNames[jsDay];

                  let workoutSql = `
                SELECT e.* FROM workout_plan_details wpd
                JOIN workout_plans wp ON wp.workout_plan_id = wpd.workout_plan_id
                JOIN exercises e ON e.exercise_id = wpd.exercise_id
                WHERE wp.user_id = ? AND wp.week_start = ?
                  AND (wpd.day = ? OR wpd.day = ? OR wpd.day = ?)`;
                  const workoutParams = [
                    userId,
                    weekStartStr,
                    planDayMonFirst,
                    jsDay,
                    todayName,
                  ];
                  if (userGoal) {
                    workoutSql +=
                      " AND (e.goal_type IS NULL OR e.goal_type = ?)";
                    workoutParams.push(userGoal);
                  }

                  db.query(
                    workoutSql,
                    workoutParams,
                    (workoutErr, workoutRows) => {
                      if (workoutErr) {
                        console.error(
                          "Workout query (dashboard):",
                          workoutErr.message
                        );
                        dashboard.todayWorkout = {
                          exercises: [],
                          totalMinutes: 0,
                        };
                      } else {
                        const rows = workoutRows || [];
                        const exercises = rows.map((row) => {
                          const name =
                            row.name ||
                            row.exercise_name ||
                            row.title ||
                            "Exercise";
                          const minutes = Number(
                            row.duration_minutes || row.duration || 10
                          );
                          return {
                            name: String(name),
                            minutes,
                            exercise_id: row.exercise_id,
                            target_muscle:
                              row.target_muscle ||
                              row.muscle_group ||
                              null,
                            video_url:
                              row.video_url ||
                              row.video_link ||
                              row.demo_url ||
                              row.url ||
                              null,
                          };
                        });
                        const totalMinutes = exercises.reduce(
                          (s, e) => s + e.minutes,
                          0
                        );
                        dashboard.todayWorkout = {
                          exercises,
                          totalMinutes,
                        };
                      }

                      db.query(
                        "SELECT COALESCE(steps,0) AS steps FROM daily_steps WHERE user_id = ? AND record_date = ? LIMIT 1",
                        [userId, today],
                        (stErr, stRows) => {
                          if (stErr) {
                            console.error("daily_steps (dashboard):", stErr.message);
                            dashboard.stepsToday = 0;
                          } else {
                            dashboard.stepsToday =
                              stRows && stRows[0]
                                ? Number(stRows[0].steps) || 0
                                : 0;
                          }

                          const challengesSql = `
                SELECT c.challenge_id, c.title, c.description, c.duration_days,
                       uc.status, uc.progress_percentage
                FROM user_challenges uc
                JOIN challenges c ON c.challenge_id = uc.challenge_id
                WHERE uc.user_id = ? AND uc.status = 'active'
              `;

                          db.query(
                            challengesSql,
                            [userId],
                            async (chErr, chResult) => {
                              if (chErr) {
                                console.error(chErr);
                                return res
                                  .status(500)
                                  .json({ message: "Database error" });
                              }

                              dashboard.activeChallenges = chResult || [];
                              try {
                                dashboard.gamification =
                                  await reconcileDashboardVisit(
                                    dbQuery,
                                    userId
                                  );
                              } catch (ge) {
                                console.warn(
                                  "gamification (dashboard):",
                                  ge.message || ge
                                );
                                dashboard.gamification = {
                                  xpTotal: 0,
                                  level: 1,
                                  levelTitle: "Beginner",
                                  streakDays: 0,
                                  xpIntoLevel: 0,
                                  xpForNextLevel: 300,
                                  dailyXpEarned: 0,
                                };
                              }
const CHECKIN_INTERVAL_DAYS = 0;
const lastProgress = dashboard.progress && dashboard.progress[0];
const lastCheckinDate = lastProgress ? new Date(lastProgress.record_date) : null;
const daysSinceLast = lastCheckinDate
  ? Math.floor((new Date() - lastCheckinDate) / (1000 * 60 * 60 * 24))
  : 999;
dashboard.needsWeightCheckin = daysSinceLast >= CHECKIN_INTERVAL_DAYS;

const targetWeight = Number(uRow.target_weight);
const currentWeight = lastProgress ? Number(lastProgress.weight) : Number(uRow.weight);
const userGoalForCheck = uRow.goal;
dashboard.goalReached =
  targetWeight > 0 &&
  ((userGoalForCheck === "lose_weight" && currentWeight <= targetWeight) ||
   (userGoalForCheck === "gain_weight" && currentWeight >= targetWeight));
                              enrichDashboardPayload(dashboard);
                              try {
                                dashboard.subscription =
                                  await subscriptionService.getMemberSubscription(
                                    userId
                                  );
                              } catch (subErr) {
                                console.warn(
                                  "getMemberSubscription (dashboard):",
                                  subErr.message || subErr
                                );
                              }
                              return res.status(200).json(dashboard);
                            }
                          );
                        }
                      );
                    });
                }
              );
                });
              });
          });
        });
      }
      );
    }
  );
};

// --- Weekly workout plan (workout_plans + workout_plan_details + exercises) ---

function mondayOfWeekContaining(d = new Date()) {
  const date = new Date(d);
  const jsDay = date.getDay();
  const monday = new Date(date);
  monday.setDate(date.getDate() - (jsDay === 0 ? 6 : jsDay - 1));
  monday.setHours(0, 0, 0, 0);
  return monday;
}

function formatYmd(date) {
  return [
    date.getFullYear(),
    String(date.getMonth() + 1).padStart(2, "0"),
    String(date.getDate()).padStart(2, "0"),
  ].join("-");
}

function parseDayMeta(dayVal) {
  const monNames = [
    "Monday",
    "Tuesday",
    "Wednesday",
    "Thursday",
    "Friday",
    "Saturday",
    "Sunday",
  ];
  if (dayVal === null || dayVal === undefined) {
    return { sort: 99, label: "Day", raw: dayVal };
  }
  const s = String(dayVal).trim();
  const n = parseInt(s, 10);
  if (!Number.isNaN(n) && s === String(n)) {
    if (n >= 1 && n <= 7) {
      return { sort: n, label: monNames[n - 1], raw: dayVal };
    }
    if (n >= 0 && n <= 6) {
      const k = n === 0 ? 7 : n;
      return { sort: k, label: monNames[k - 1], raw: dayVal };
    }
  }
  const lower = s.toLowerCase();
  const idx = monNames.findIndex((x) => x.toLowerCase() === lower);
  if (idx >= 0) {
    return { sort: idx + 1, label: monNames[idx], raw: dayVal };
  }
  return { sort: 50, label: s || "Workout", raw: dayVal };
}

exports.getWeeklyWorkoutPlan = (req, res) => {
  let weekStart = req.query.weekStart;
  if (!weekStart || !/^\d{4}-\d{2}-\d{2}$/.test(weekStart)) {
    weekStart = formatYmd(mondayOfWeekContaining());
  }
  const userId = req.userId;
  db.query("SELECT goal FROM users WHERE user_id = ?", [userId], (e, gr) => {
    if (e) return res.status(500).json({ message: "Database error" });
    const userGoal = gr[0]?.goal ?? null;
    // Only wpd.day is required from workout_plan_details; sets/reps come from exercises.
    let sql = `
    SELECT wpd.day AS plan_day, e.*
    FROM workout_plans wp
    INNER JOIN workout_plan_details wpd ON wpd.workout_plan_id = wp.workout_plan_id
    INNER JOIN exercises e ON e.exercise_id = wpd.exercise_id
    WHERE wp.user_id = ? AND wp.week_start = ?`;
    const params = [userId, weekStart];
    if (userGoal) {
      sql += " AND (e.goal_type IS NULL OR e.goal_type = ?)";
      params.push(userGoal);
    }
    sql += " ORDER BY plan_day";
    db.query(sql, params, (err, rows) => {
      if (err) {
        console.error("getWeeklyWorkoutPlan:", err.message || err);
        return res.status(500).json({ message: "Database error" });
      }
      const list = rows || [];
      const byDay = new Map();
      for (const row of list) {
        const { sort, label, raw } = parseDayMeta(row.plan_day);
        const mapKey = `${sort}|${String(raw)}`;
        if (!byDay.has(mapKey)) {
          byDay.set(mapKey, {
            sort,
            dayLabel: label,
            dayRaw: raw,
            exercises: [],
          });
        }
        const bucket = byDay.get(mapKey);
        const name =
          row.name || row.exercise_name || row.title || "Exercise";
        const muscle =
          row.target_muscle || row.muscle_group || row.body_part || null;
        const exSets =
          row.sets != null && row.sets !== "" ? Number(row.sets) : null;
        const exReps =
          row.reps != null && row.reps !== "" ? Number(row.reps) : null;
        const video =
          row.video_url ||
          row.video_link ||
          row.demo_url ||
          row.url ||
          null;
        bucket.exercises.push({
          exercise_id: row.exercise_id,
          name: String(name),
          target_muscle: muscle ? String(muscle) : null,
          difficulty:
            row.difficulty != null ? String(row.difficulty) : null,
          sets: exSets,
          reps: exReps,
          duration_minutes: Number(
            row.duration_minutes || row.duration || 10
          ),
          video_url: video ? String(video) : null,
          goal_type: row.goal_type,
        });
      }
      const days = Array.from(byDay.values()).sort((a, b) => a.sort - b.sort);
      for (const d of days) {
        const muscles = [
          ...new Set(
            d.exercises.map((ex) => ex.target_muscle).filter(Boolean)
          ),
        ];
        d.focus =
          muscles.length === 1
            ? muscles[0]
            : muscles.length > 1
              ? muscles.slice(0, 2).join(" · ")
              : d.dayLabel;
      }
      return res.status(200).json({ weekStart, days });
    });
  });
};

exports.getExerciseById = (req, res) => {
  const id = parseInt(req.params.id, 10);
  if (!Number.isFinite(id)) {
    return res.status(400).json({ message: "Invalid exercise id" });
  }
  db.query(
    "SELECT goal FROM users WHERE user_id = ?",
    [req.userId],
    (e, gr) => {
      if (e) return res.status(500).json({ message: "Database error" });
      const userGoal = gr[0]?.goal ?? null;
      let sql = "SELECT * FROM exercises WHERE exercise_id = ?";
      const params = [id];
      if (userGoal) {
        sql += " AND (goal_type IS NULL OR goal_type = ?)";
        params.push(userGoal);
      }
      db.query(sql, params, (err, rows) => {
        if (err) {
          console.error(err);
          return res.status(500).json({ message: "Database error" });
        }
        if (!rows || !rows[0]) {
          return res.status(404).json({ message: "Exercise not found" });
        }
        const row = rows[0];
        const name =
          row.name || row.exercise_name || row.title || "Exercise";
        const muscle =
          row.target_muscle ||
          row.muscle_group ||
          row.body_part ||
          null;
        const video =
          row.video_url ||
          row.video_link ||
          row.demo_url ||
          row.url ||
          null;
        return res.status(200).json({
          exercise_id: row.exercise_id,
          name: String(name),
          target_muscle: muscle ? String(muscle) : null,
          difficulty:
            row.difficulty != null ? String(row.difficulty) : null,
          sets: row.sets != null ? Number(row.sets) : null,
          reps: row.reps != null ? Number(row.reps) : null,
          duration_minutes: Number(
            row.duration_minutes || row.duration || 10
          ),
          video_url: video ? String(video) : null,
          description:
            row.description != null ? String(row.description) : null,
          equipment:
            row.equipment != null ? String(row.equipment) : null,
          goal_type: row.goal_type,
        });
      });
    }
  );
};

exports.getChallengesData = (req, res) => {
  const userId = req.userId;
  db.query(
    "SELECT challenge_id, title, description, duration_days FROM challenges ORDER BY challenge_id ASC",
    [],
    (err, allCh) => {
      if (err) {
        console.error(err);
        return res.status(500).json({ message: "Database error" });
      }
      db.query(
        `SELECT c.challenge_id, c.title, c.description, c.duration_days,
                uc.status, uc.progress_percentage
         FROM user_challenges uc
         JOIN challenges c ON c.challenge_id = uc.challenge_id
         WHERE uc.user_id = ?
         ORDER BY (uc.status = 'active') DESC, c.challenge_id ASC`,
        [userId],
        (e2, mine) => {
          if (e2) {
            console.error(e2);
            return res.status(500).json({ message: "Database error" });
          }
          const normalizedMine = (mine || []).map((r) => ({
            ...r,
            challenge_id: Number(r.challenge_id),
            progress_percentage: Number(r.progress_percentage) || 0,
          }));
          return res.status(200).json({
            all: allCh || [],
            mine: normalizedMine,
          });
        }
      );
    }
  );
};

exports.joinChallenge = (req, res) => {
  const challengeId = parseInt(req.body.challenge_id, 10);
  if (!Number.isFinite(challengeId)) {
    return res.status(400).json({ message: "Invalid challenge_id" });
  }
  const userId = req.userId;
  db.query(
    "SELECT challenge_id FROM challenges WHERE challenge_id = ?",
    [challengeId],
    (chkErr, chk) => {
      if (chkErr) {
        console.error(chkErr);
        return res.status(500).json({ message: "Database error" });
      }
      if (!chk || !chk[0]) {
        return res.status(404).json({ message: "Challenge not found" });
      }
      db.query(
        "SELECT 1 AS ok FROM user_challenges WHERE user_id = ? AND challenge_id = ? LIMIT 1",
        [userId, challengeId],
        (selErr, existing) => {
          if (selErr) {
            console.error(selErr);
            return res.status(500).json({ message: "Database error" });
          }
          if (existing && existing[0]) {
            db.query(
              `UPDATE user_challenges SET status = 'active',
               progress_percentage = COALESCE(progress_percentage, 0)
               WHERE user_id = ? AND challenge_id = ?`,
              [userId, challengeId],
              (upErr) => {
                if (upErr) {
                  console.error(upErr);
                  return res.status(500).json({ message: "Database error" });
                }
                return res.status(200).json({ message: "Joined" });
              }
            );
            return;
          }
          db.query(
            `INSERT INTO user_challenges (user_id, challenge_id, status, progress_percentage)
             VALUES (?, ?, 'active', 0)`,
            [userId, challengeId],
            (insErr) => {
              if (insErr) {
                console.error(insErr);
                return res.status(500).json({ message: "Database error" });
              }
              return res.status(200).json({ message: "Joined" });
            }
          );
        }
      );
    }
  );
};

exports.leaveChallenge = (req, res) => {
  const challengeId = parseInt(req.body.challenge_id, 10);
  if (!Number.isFinite(challengeId)) {
    return res.status(400).json({ message: "Invalid challenge_id" });
  }
  const userId = req.userId;
  db.query(
    "DELETE FROM user_challenges WHERE user_id = ? AND challenge_id = ?",
    [userId, challengeId],
    (err, result) => {
      if (err) {
        console.error("leaveChallenge:", err.message || err);
        return res.status(500).json({ message: "Database error" });
      }
      if (!result.affectedRows) {
        return res.status(404).json({ message: "Challenge membership not found" });
      }
      return res.status(200).json({ message: "Left challenge" });
    }
  );
};

exports.checkInChallenge = async (req, res) => {
  const challengeId = parseInt(req.body.challenge_id, 10);
  if (!Number.isFinite(challengeId)) {
    return res.status(400).json({ message: "Invalid challenge_id" });
  }
  try {
    const row = await bumpSingleChallenge(
      dbQuery,
      Number(req.userId),
      challengeId,
      15
    );
    if (!row) {
      return res.status(404).json({ message: "Active challenge not found" });
    }
    return res.status(200).json({
      message: "Check-in recorded",
      progress_percentage: row.progress_percentage,
      status: row.status,
    });
  } catch (err) {
    console.error("checkInChallenge:", err.message || err);
    return res.status(500).json({ message: "Database error" });
  }
};

// ================= GOOGLE LOGIN =================
exports.googleLogin = async (req, res) => {
  const { firebaseToken, email, name } = req.body;

  if (!firebaseToken || !email) {
    return res.status(400).json({ message: "Missing required fields" });
  }

  try {
    db.query(
      "SELECT * FROM users WHERE email = ?",
      [email.toLowerCase()],
      async (err, result) => {
        if (err) return res.status(500).json({ message: "Database error" });

        let userId;

        if (result.length === 0) {
          const insertResult = await new Promise((resolve, reject) => {
            db.query(
              `INSERT INTO users (name, email, password, role_id) VALUES (?, ?, ?, (
                SELECT r.role_id FROM ${roleTableSql()} r WHERE LOWER(TRIM(r.role_name)) = 'user' LIMIT 1
              ))`,
              [name || email.split("@")[0], email.toLowerCase(), "google-oauth"],
              (e, r) => e ? reject(e) : resolve(r)
            );
          });
          userId = insertResult.insertId;
          try {
            await subscriptionService.startTrialForUser(userId);
          } catch (trialErr) {
            console.warn("startTrialForUser (google):", trialErr.message || trialErr);
          }
        } else {
          userId = result[0].user_id;
          try {
            await subscriptionService.getMemberSubscription(userId);
          } catch (trialErr) {
            console.warn("ensureTrialForMember (google):", trialErr.message || trialErr);
          }
        }

        const token = jwt.sign(
          { id: userId, email: email.toLowerCase() },
          process.env.JWT_SECRET,
          { expiresIn: "1d" }
        );

        let subscription = null;
        try {
          const data = await subscriptionService.buildSubscriptionResponse(userId);
          subscription = data?.subscription ?? null;
        } catch (_) {
          /* ignore */
        }

        return res.status(200).json({
          message: "Login successful",
          token,
          subscription,
        });
      }
    );
  } catch (error) {
    console.error(error);
    return res.status(500).json({ message: "Server error" });
  }
};

/** GET /api/auth/ai-coach/weekly-insight — 7-day summary for UI */
exports.getAiCoachWeeklyInsight = async (req, res) => {
  try {
    const rows = await dbQuery(
      `SELECT name, age, height, weight, gender, goal, goal_pace, goal_target_date,
              target_weight, daily_steps_goal
       FROM users WHERE user_id = ?`,
      [req.userId]
    );
    const user = rows?.[0] || null;
    const stepsGoal =
      user?.daily_steps_goal != null && Number(user.daily_steps_goal) > 0
        ? Number(user.daily_steps_goal)
        : 8000;
    const calorieTarget = computeDailyCalorieTarget(user);
    const weekly = await fetchWeeklyPerformance(dbQuery, req.userId, user, {
      calorieTarget,
      stepsGoal,
      workoutGoalMin: workoutTargetMinutesForGoal(user?.goal, user?.goal_pace),
    });
    return res.status(200).json(weekly);
  } catch (e) {
    console.error("getAiCoachWeeklyInsight:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};


exports.analyzeFood = async (req, res) => {
  try {
    const raw = req.body?.image;
    if (!raw || typeof raw !== "string") {
      return res.status(400).json({ message: "image (base64) is required" });
    }
    const base64 = raw.includes(",") ? raw.split(",").pop() : raw;
    if (base64.length < 100) {
      return res.status(400).json({ message: "Image data is too small" });
    }
    const data = await analyzeFoodImage(base64);
    return res.status(200).json({
      meal_name: data.meal_name || "Meal",
      calories: data.calories,
    });
  } catch (e) {
    console.error("analyzeFood:", e.message || e);
    if (e.code === "NO_GROQ_KEY") {
      return res.status(503).json({
        message:
          "Food scan needs GROQ_API_KEY in backend/.env (https://console.groq.com)",
      });
    }
    if (String(e.message || "").includes("not food")) {
      return res.status(422).json({ message: e.message });
    }
    return res.status(500).json({
      message: e.message || "Could not analyze food image",
    });
  }
};

exports.getAiChatHistory = async (req, res) => {
  try {
    const limit = Math.min(
      200,
      Math.max(1, parseInt(req.query.limit, 10) || 100)
    );
    let rows;
    try {
      rows = await dbQuery(
        `SELECT chat_id, message, response, created_at
         FROM ai_chat_history
         WHERE user_id = ?
         ORDER BY chat_id ASC
         LIMIT ?`,
        [req.userId, limit]
      );
    } catch (colErr) {
      rows = await dbQuery(
        `SELECT message, response FROM ai_chat_history
         WHERE user_id = ? LIMIT ?`,
        [req.userId, limit]
      );
    }
    return res.status(200).json({ messages: rows || [] });
  } catch (e) {
    console.error("getAiChatHistory:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.clearAiChatHistory = async (req, res) => {
  try {
    await dbQuery("DELETE FROM ai_chat_history WHERE user_id = ?", [
      req.userId,
    ]);
    return res.status(200).json({ message: "Chat cleared" });
  } catch (e) {
    console.error("clearAiChatHistory:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.updateName = async (req, res) => {
  try {
    const { name } = req.body;
    if (!name || name.trim() === '') {
      return res.status(400).json({ error: 'Name is required' });
    }
await dbQuery('UPDATE users SET name = ? WHERE user_id = ?', [name.trim(), req.userId]);
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ error: 'Server error' });
  }
};