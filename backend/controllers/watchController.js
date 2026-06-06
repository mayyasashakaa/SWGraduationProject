const util = require("util");
const db = require("../config/db");
const { generateCoachReply, computeDailyCalorieTarget, computeMacroGrams } = require("../services/aiCoachService");
const { levelFromXp } = require("../services/gamificationService");

const dbQuery = util.promisify(db.query).bind(db);

exports.getDashboard = async (req, res) => {
  try {
    const userId = Number(req.userId);
    const today = new Date().toISOString().split("T")[0];

    const users = await dbQuery(
      `SELECT name, age, height, weight, gender, goal, goal_pace, goal_target_date, target_weight, daily_steps_goal FROM users WHERE user_id = ? LIMIT 1`,
      [userId]
    );
    const user = users?.[0];
    if (!user) {
      return res.status(404).json({ message: "User not found" });
    }

    let stepsToday = 0;
    let stepsGoal =
      user.daily_steps_goal != null && Number(user.daily_steps_goal) > 0
        ? Number(user.daily_steps_goal)
        : 8000;
    try {
      const sd = await dbQuery(
        "SELECT steps FROM daily_steps WHERE user_id = ? AND record_date = ? LIMIT 1",
        [userId, today]
      );
      if (sd?.[0]) stepsToday = Number(sd[0].steps) || 0;
    } catch (_) { /* table optional */ }

    let waterMl = 0;
    try {
      const w = await dbQuery(
        "SELECT COALESCE(SUM(amount_ml), 0) AS total_ml FROM water_tracking WHERE user_id = ? AND record_date = ?",
        [userId, today]
      );
      waterMl = w?.[0] ? Number(w[0].total_ml) || 0 : 0;
    } catch (_) { /* ignore */ }

    let loggedCaloriesToday = 0;
    try {
      const ir = await dbQuery(
        "SELECT COALESCE(SUM(calories), 0) AS total FROM meal_intake WHERE user_id = ? AND record_date = ?",
        [userId, today]
      );
      loggedCaloriesToday = ir?.[0] ? Number(ir[0].total) || 0 : 0;
    } catch (_) { /* ignore */ }

    let xpTotal = 0;
    try {
      const g = await dbQuery(
        "SELECT streak_days, xp_total FROM user_gamification WHERE user_id = ? LIMIT 1",
        [userId]
      );
      if (g?.[0]) {
        streakDays = Number(g[0].streak_days) || 0;
        xpTotal = Number(g[0].xp_total) || 0;
      }
    } catch (_) { /* ignore */ }

    const firstName = (user.name || "User").toString().split(" ")[0];
    const waterGoal = 2000;
    
    // Calculated values
    let caloriesGoal = 2000;
    let macros = { protein: 85, carbs: 160, fats: 48 };
    
    try {
      caloriesGoal = computeDailyCalorieTarget(user);
      macros = computeMacroGrams(caloriesGoal, user.goal);
    } catch (_) {}
    
    const gamification = levelFromXp(xpTotal);

    // Approximate step badges
    const stepsCal = Math.round(stepsToday * 0.04); // roughly 40 kcal per 1000 steps
    const stepsKm = (stepsToday * 0.000762).toFixed(1); // average stride 76 cm
    const stepsMin = Math.round(stepsToday * 0.01); // roughly 10 mins per 1000 steps

    return res.status(200).json({
      stepsToday,
      stepsGoal,
      waterMl,
      waterGoal,
      loggedCaloriesToday,
      caloriesGoal,
      streakDays,
      userName: firstName,
      macros: {
        protein: macros.protein,
        carbs: macros.carbs,
        fats: macros.fats
      },
      gamification: {
        level: gamification.level,
        xpTotal: gamification.xpTotal
      },
      stepsBadges: {
        cal: stepsCal,
        km: stepsKm,
        min: stepsMin
      }
    });
  } catch (e) {
    console.error("watch getDashboard:", e.message || e);
    return res.status(500).json({ message: "Server error" });
  }
};

exports.getCoachTip = async (req, res) => {
  try {
    const userId = Number(req.userId);
    const rows = await dbQuery(
      "SELECT name, goal FROM users WHERE user_id = ? LIMIT 1",
      [userId]
    );
    const user = rows?.[0] || { name: "User" };
    try {
      const out = await generateCoachReply({
        message:
          "Give one short motivational fitness tip for today in max 15 words.",
        user,
        mealRows: [],
        waterMl: 0,
        loggedCaloriesToday: 0,
        stepsToday: 0,
        stepsGoal: 8000,
        mealCatalog: [],
      });
      return res.status(200).json({ text: out.text || "Keep going — you got this!" });
    } catch (_) {
      const tips = [
        "Stay hydrated — your body will thank you.",
        "Small steps today build big results.",
        "Log a meal to stay on track.",
        "A short walk counts — keep moving.",
      ];
      return res.status(200).json({
        text: tips[Math.floor(Math.random() * tips.length)],
      });
    }
  } catch (e) {
    console.error("watch getCoachTip:", e.message || e);
    return res.status(200).json({ text: "Keep it up — you're doing great today." });
  }
};