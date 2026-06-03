const express = require("express");
const util = require("util");
const router = express.Router();
const verifyToken = require("../middleware/verifyToken");
const { generateCoachReply } = require("../services/aiCoachService");
const db = require("../config/db");

const dbQuery = util.promisify(db.query).bind(db);

function todayIso() {
  return new Date().toISOString().split("T")[0];
}

// GET /api/watch/dashboard
router.get("/watch/dashboard", verifyToken, async (req, res) => {
  try {
    const userId = req.userId;
    const today = todayIso();

    const [userRows] = await dbQuery(
      `SELECT name, daily_steps_goal FROM users WHERE user_id = ? LIMIT 1`,
      [userId]
    );
    const user = userRows[0] || {};

    const [stepsRows] = await dbQuery(
      `SELECT COALESCE(steps, 0) AS steps FROM daily_steps
       WHERE user_id = ? AND record_date = ? LIMIT 1`,
      [userId, today]
    );

    const [waterRows] = await dbQuery(
      `SELECT COALESCE(SUM(amount_ml), 0) AS total_ml FROM water_tracking
       WHERE user_id = ? AND record_date = ?`,
      [userId, today]
    );

    const [calorieRows] = await dbQuery(
      `SELECT COALESCE(SUM(calories), 0) AS total FROM meal_intake
       WHERE user_id = ? AND record_date = ?`,
      [userId, today]
    );

    const [calorieGoalRows] = await dbQuery(
      `SELECT daily_calories FROM user_calories
       WHERE user_id = ? ORDER BY created_at DESC LIMIT 1`,
      [userId]
    );

    let streakDays = 0;
    try {
      const { reconcileDashboardVisit } = require("../services/gamificationService");
      const g = await reconcileDashboardVisit(dbQuery, userId);
      streakDays = g?.streakDays ?? 0;
    } catch (_) {
      streakDays = 0;
    }

    const stepsGoal =
      user.daily_steps_goal != null && Number(user.daily_steps_goal) > 0
        ? Number(user.daily_steps_goal)
        : 8000;

    const firstName =
      (user.name && String(user.name).trim().split(/\s+/)[0]) || "User";

    res.json({
      stepsToday: Number(stepsRows[0]?.steps) || 0,
      stepsGoal,
      waterMl: Number(waterRows[0]?.total_ml) || 0,
      waterGoal: 2500,
      loggedCaloriesToday: Number(calorieRows[0]?.total) || 0,
      caloriesGoal: Number(calorieGoalRows[0]?.daily_calories) || 2000,
      streakDays,
      userName: firstName,
    });
  } catch (err) {
    console.error("watch/dashboard:", err);
    res.status(500).json({ error: err.message });
  }
});

// GET /api/watch/coach-tip
router.get("/watch/coach-tip", verifyToken, async (req, res) => {
  try {
    const [userRows] = await dbQuery(
      `SELECT user_id, name, age, height, weight, gender, goal FROM users WHERE user_id = ? LIMIT 1`,
      [req.userId]
    );
    const user = userRows[0] || { user_id: req.userId, name: "User" };

    const out = await generateCoachReply({
      message:
        "Give one short motivational fitness tip for today in at most 15 words.",
      user,
    });

    res.json({ text: out.text });
  } catch (err) {
    console.error("watch/coach-tip:", err);
    const tips = [
      "Stay hydrated! Drink a glass of water now.",
      "You're doing great — keep moving forward!",
      "Small steps every day lead to big results.",
      "Log your meals to stay on track today.",
    ];
    res.json({ text: tips[Math.floor(Math.random() * tips.length)] });
  }
});

module.exports = router;
