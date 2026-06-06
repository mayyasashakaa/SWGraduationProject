function formatLocalYMD(dateObj) {
  if (!(dateObj instanceof Date) || isNaN(dateObj)) return "";
  const year = dateObj.getFullYear();
  const month = String(dateObj.getMonth() + 1).padStart(2, "0");
  const day = String(dateObj.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

function ymdOffset(daysFromToday) {
  const d = new Date();
  d.setDate(d.getDate() + daysFromToday);
  return formatLocalYMD(d);
}

function lastNDays(n) {
  const out = [];
  for (let i = n - 1; i >= 0; i--) {
    out.push(ymdOffset(-i));
  }
  return out;
}

function avg(nums) {
  const list = nums.filter((x) => Number.isFinite(x));
  if (!list.length) return null;
  return Math.round(list.reduce((a, b) => a + b, 0) / list.length);
}

function sum(nums) {
  return nums.filter((x) => Number.isFinite(x)).reduce((a, b) => a + b, 0);
}

function mapByDate(rows, dateKey, valueKey) {
  const m = new Map();
  for (const r of rows || []) {
    const val = r[dateKey];
    const d = val instanceof Date ? formatLocalYMD(val) : String(val || "").slice(0, 10);
    if (!d) continue;
    m.set(d, Number(r[valueKey]) || 0);
  }
  return m;
}

function buildRuleRecommendations(ctx) {
  const recs = [];
  const { user, today, aggregates, goals } = ctx;

  if (aggregates.daysWithStepData === 0) {
    recs.push(
      "No step data in the last 7 days — sync Apple Health / Google Health or log steps in the app."
    );
  } else if (aggregates.stepsGoalHitDays < 3) {
    recs.push(
      `Steps goal met only ${aggregates.stepsGoalHitDays}/7 days — add short walks (e.g. +15 min after meals).`
    );
  } else if (aggregates.stepsGoalHitDays >= 5) {
    recs.push("Strong step consistency this week — keep the same daily movement habit.");
  }

  if (aggregates.daysWithCalorieLogs === 0) {
    recs.push(
      "No meals logged this week — log meals or use meal photo scan so calorie advice matches reality."
    );
  } else if (aggregates.daysWithCalorieLogs < 4) {
    recs.push(
      `Calorie logging on ${aggregates.daysWithCalorieLogs}/7 days — more consistent tracking improves recommendations.`
    );
  } else if (
    user?.goal === "lose_weight" &&
    aggregates.avgCaloriesLogged != null &&
    aggregates.avgCaloriesLogged > goals.calorieTarget + 150
  ) {
    recs.push(
      `Average logged intake (~${aggregates.avgCaloriesLogged} kcal) is above your target (~${goals.calorieTarget}) — review portions or snacks.`
    );
  } else if (
    user?.goal === "gain_weight" &&
    aggregates.avgCaloriesLogged != null &&
    aggregates.avgCaloriesLogged < goals.calorieTarget - 200
  ) {
    recs.push(
      `Average intake (~${aggregates.avgCaloriesLogged} kcal) is below gain target (~${goals.calorieTarget}) — add a protein-rich snack or meal.`
    );
  }

  if (aggregates.avgWaterMl != null && aggregates.avgWaterMl < goals.waterGoalMl * 0.6) {
    recs.push("Hydration is low vs goal — aim for one extra glass of water mid-day.");
  } else if (aggregates.avgWaterMl != null && aggregates.avgWaterMl >= goals.waterGoalMl * 0.9) {
    recs.push("Hydration looks solid this week.");
  }

  if (aggregates.workoutDays < 2) {
    recs.push("Few workouts logged — schedule 2–3 short sessions next week (even 20 min counts).");
  } else if (aggregates.workoutDays >= 4) {
    recs.push("Good workout frequency — prioritize recovery and protein on training days.");
  }

  if (aggregates.weightDeltaKg != null) {
    const d = aggregates.weightDeltaKg;
    if (user?.goal === "lose_weight" && d <= -0.3) {
      recs.push(`Weight trend down ~${Math.abs(d)} kg over the period — stay consistent.`);
    } else if (user?.goal === "lose_weight" && d >= 0.4) {
      recs.push("Weight crept up this week — tighten portions or increase daily steps.");
    } else if (user?.goal === "gain_weight" && d >= 0.3) {
      recs.push(`Weight up ~${d} kg — on track for gain goal if intentional.`);
    }
  }

  if (ctx.gamification?.streakDays >= 3) {
    recs.push(`Active streak: ${ctx.gamification.streakDays} days — protect it with one small win today.`);
  }

  return recs.slice(0, 6);
}

/**
 * Load last 7 calendar days of activity for AI Coach context.
 */
async function fetchWeeklyPerformance(dbQuery, userId, user, goalsIn = {}) {
  const days = lastNDays(7);
  const start = days[0];
  const end = days[days.length - 1];
  const today = end;
  const uid = Number(userId);

  const calorieTarget = Number(goalsIn.calorieTarget) || 2000;
  const stepsGoal =
    goalsIn.stepsGoal != null && Number(goalsIn.stepsGoal) > 0
      ? Number(goalsIn.stepsGoal)
      : user?.daily_steps_goal != null && Number(user.daily_steps_goal) > 0
        ? Number(user.daily_steps_goal)
        : 8000;
  const waterGoalMl = Number(goalsIn.waterGoalMl) || 2500;
  const workoutGoalMin = Number(goalsIn.workoutGoalMin) || 30;

  const [
    stepRows,
    waterRows,
    calRows,
    workoutRows,
    weightRows,
    gamRows,
  ] = await Promise.all([
    dbQuery(
      `SELECT record_date, COALESCE(steps, 0) AS steps
       FROM daily_steps WHERE user_id = ? AND record_date BETWEEN ? AND ?`,
      [uid, start, end]
    ).catch(() => []),
    dbQuery(
      `SELECT record_date, COALESCE(SUM(amount_ml), 0) AS ml
       FROM water_tracking WHERE user_id = ? AND record_date BETWEEN ? AND ?
       GROUP BY record_date`,
      [uid, start, end]
    ).catch(() => []),
    dbQuery(
      `SELECT record_date, COALESCE(SUM(calories), 0) AS calories
       FROM meal_intake WHERE user_id = ? AND record_date BETWEEN ? AND ?
       GROUP BY record_date`,
      [uid, start, end]
    ).catch(() => []),
    dbQuery(
      `SELECT record_date, COALESCE(SUM(minutes), 0) AS minutes
       FROM workout_log WHERE user_id = ? AND record_date BETWEEN ? AND ?
       GROUP BY record_date`,
      [uid, start, end]
    ).catch(() => []),
    dbQuery(
      `SELECT record_date, weight FROM progress
       WHERE user_id = ? AND record_date BETWEEN ? AND ?
       ORDER BY record_date ASC`,
      [uid, start, end]
    ).catch(() => []),
    dbQuery(
      `SELECT xp_total, streak_days FROM user_gamification WHERE user_id = ? LIMIT 1`,
      [uid]
    ).catch(() => []),
  ]);

  const stepsMap = mapByDate(stepRows, "record_date", "steps");
  const waterMap = mapByDate(waterRows, "record_date", "ml");
  const calMap = mapByDate(calRows, "record_date", "calories");
  const workoutMap = mapByDate(workoutRows, "record_date", "minutes");

  const daily = days.map((date) => {
    const steps = stepsMap.has(date) ? stepsMap.get(date) : null;
    const waterMl = waterMap.has(date) ? waterMap.get(date) : 0;
    const calories = calMap.has(date) ? calMap.get(date) : 0;
    const workoutMin = workoutMap.has(date) ? workoutMap.get(date) : 0;
    return {
      date,
      isToday: date === today,
      steps,
      stepsGoal,
      stepsMet: steps != null && steps >= stepsGoal,
      waterMl,
      caloriesLogged: calories,
      workoutMin,
      calorieTarget,
    };
  });

  const stepsLogged = daily.map((d) => d.steps).filter((s) => s != null);
  const calsLogged = daily.map((d) => d.caloriesLogged).filter((c) => c > 0);
  const waters = daily.map((d) => d.waterMl);
  const workouts = daily.map((d) => d.workoutMin);

  const weights = (weightRows || [])
    .map((r) => ({
      date: r.record_date instanceof Date ? formatLocalYMD(r.record_date) : String(r.record_date).slice(0, 10),
      weight: parseFloat(r.weight),
    }))
    .filter((r) => Number.isFinite(r.weight));

  let weightDeltaKg = null;
  if (weights.length >= 2) {
    weightDeltaKg =
      Math.round((weights[weights.length - 1].weight - weights[0].weight) * 10) /
      10;
  }

  const todayRow = daily.find((d) => d.isToday) || daily[daily.length - 1];
  const avgSteps = avg(stepsLogged);
  const avgCal = calsLogged.length ? avg(calsLogged) : null;
  const avgWater = avg(waters);

  const aggregates = {
    avgSteps,
    avgCaloriesLogged: avgCal,
    avgWaterMl: avgWater,
    avgWorkoutMin: avg(workouts),
    totalWorkoutMin: sum(workouts),
    workoutDays: workouts.filter((m) => m >= 10).length,
    stepsGoalHitDays: daily.filter((d) => d.stepsMet).length,
    daysWithStepData: stepsLogged.length,
    daysWithCalorieLogs: calsLogged.length,
    weightDeltaKg,
    todayVsAvgSteps:
      todayRow.steps != null && avgSteps != null
        ? todayRow.steps - avgSteps
        : null,
    todayVsAvgCalories:
      todayRow.caloriesLogged > 0 && avgCal != null
        ? todayRow.caloriesLogged - avgCal
        : null,
  };

  const gamification =
    gamRows && gamRows[0]
      ? {
          xpTotal: Number(gamRows[0].xp_total) || 0,
          streakDays: Number(gamRows[0].streak_days) || 0,
        }
      : { xpTotal: 0, streakDays: 0 };

  const goals = {
    calorieTarget,
    stepsGoal,
    waterGoalMl,
    workoutGoalMin,
  };

  const recommendations = buildRuleRecommendations({
    user,
    today,
    daily,
    aggregates,
    goals,
    gamification,
  });

  return {
    period: { start, end, days: 7 },
    goals,
    daily,
    aggregates,
    gamification,
    recommendations,
    weightEntries: weights,
  };
}

function formatWeeklyBlock(weekly) {
  if (!weekly) return "";
  const { period, goals, daily, aggregates, gamification, recommendations } =
    weekly;

  const dayLines = daily
    .map((d) => {
      const tag = d.isToday ? " (today)" : "";
      const st =
        d.steps != null ? `${d.steps}/${goals.stepsGoal}` : "no data";
      return (
        `  ${d.date}${tag}: steps ${st}, ` +
        `calories logged ${d.caloriesLogged} (target ~${goals.calorieTarget}), ` +
        `water ${d.waterMl}ml, workout ${d.workoutMin}min`
      );
    })
    .join("\n");

  const cmp = [];
  if (aggregates.avgSteps != null) {
    cmp.push(`7-day avg steps: ~${aggregates.avgSteps} (goal ${goals.stepsGoal})`);
    cmp.push(`Days steps goal met: ${aggregates.stepsGoalHitDays}/7`);
  }
  if (aggregates.avgCaloriesLogged != null) {
    cmp.push(
      `7-day avg calories logged: ~${aggregates.avgCaloriesLogged} (target ~${goals.calorieTarget})`
    );
    cmp.push(`Days with meal logs: ${aggregates.daysWithCalorieLogs}/7`);
  }
  if (aggregates.avgWaterMl != null) {
    cmp.push(
      `7-day avg water: ~${aggregates.avgWaterMl}ml (goal ~${goals.waterGoalMl}ml)`
    );
  }
  cmp.push(
    `Workout days (≥10 min): ${aggregates.workoutDays}/7, total ~${aggregates.totalWorkoutMin} min`
  );
  if (aggregates.weightDeltaKg != null) {
    cmp.push(`Weight change (first→last log in period): ${aggregates.weightDeltaKg} kg`);
  }
  if (aggregates.todayVsAvgSteps != null) {
    const sign = aggregates.todayVsAvgSteps >= 0 ? "+" : "";
    cmp.push(`Today vs 7-day avg steps: ${sign}${aggregates.todayVsAvgSteps}`);
  }
  if (gamification.streakDays > 0) {
    cmp.push(`Current streak: ${gamification.streakDays} days, XP ${gamification.xpTotal}`);
  }

  const recLines = (recommendations || [])
    .map((r, i) => `  ${i + 1}. ${r}`)
    .join("\n");

  return `
[Finesse — last 7 days performance (${period.start} → ${period.end})]
Use this data to **compare** habits, spot trends, and give **personalized** next steps. Mention specific numbers when useful.

Daily breakdown:
${dayLines}

Week summary & comparisons:
${cmp.join("\n")}

Pre-computed coaching angles (expand with empathy; do not repeat verbatim as a numbered list unless user asks):
${recLines || "  (limited data — encourage logging steps, meals, and water)"}

When the user asks general questions, still tie advice to their 7-day pattern when relevant.
`.trimEnd();
}

module.exports = {
  fetchWeeklyPerformance,
  formatWeeklyBlock,
  lastNDays,
};