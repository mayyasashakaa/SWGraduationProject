/**
 * Finesse AI Coach — nutrition & fitness specialist (or general mode).
 * Provider: **Groq only** — GROQ_API_KEY, optional GROQ_MODEL (OpenAI-compatible chat API).
 * AI_MODE=specialized | general   (default specialized)
 *
 * When mealRows + waterMl are passed from the Finesse backend, answers align with
 * the same dashboard data the user sees in the app.
 */

function normalizeGoalPace(p) {
  const s = String(p || "").toLowerCase().trim();
  if (s === "slow" || s === "fast") return s;
  return "moderate";
}

/**
 * If user set target weight + target date, derive daily calories from ~7700 kcal/kg.
 * Returns null when timeline should not override pace presets.
 */
function caloriesFromGoalTimeline(user, tdee) {
  const tw = parseFloat(user.target_weight);
  const w = parseFloat(user.weight);
  const endStr = user.goal_target_date;
  if (!endStr || typeof endStr !== "string") return null;
  if (!Number.isFinite(tw) || !Number.isFinite(w)) return null;
  const goal = user.goal;
  if (goal !== "lose_weight" && goal !== "gain_weight") return null;
  const deltaKg = goal === "lose_weight" ? w - tw : tw - w;
  if (deltaKg < 0.5) return null;
  const end = new Date(`${String(endStr).slice(0, 10)}T23:59:59Z`);
  if (Number.isNaN(end.getTime())) return null;
  const now = new Date();
  const days = Math.ceil((end - now) / 86400000);
  if (days < 21) return null;
  const dailyShift = (deltaKg * 7700) / days;
  const maxDeficit = 1000;
  const maxSurplus = 600;
  if (goal === "lose_weight") {
    const deficit = Math.min(maxDeficit, Math.max(250, dailyShift));
    return Math.round(Math.max(1200, tdee - deficit));
  }
  const surplus = Math.min(maxSurplus, Math.max(150, dailyShift));
  return Math.round(tdee + surplus);
}

/** Pace presets when no valid timeline: slow / moderate / fast. */
function deficitOrSurplusFromPace(goal, pace) {
  const p = normalizeGoalPace(pace);
  if (goal === "lose_weight") {
    if (p === "slow") return 350;
    if (p === "fast") return 750;
    return 500;
  }
  if (goal === "gain_weight") {
    if (p === "slow") return -200;
    if (p === "fast") return -500;
    return -300;
  }
  return 0;
}

/** Same formula as dashboard — exported for authController enrichment. */
function computeDailyCalorieTarget(user) {
  if (!user) return 2000;
  const w = parseFloat(user.weight) || 70;
  const h = parseFloat(user.height) || 170;
  const age = parseInt(user.age, 10) || 30;
  const isMale = user.gender === "male";
  const bmr = isMale
    ? 10 * w + 6.25 * h - 5 * age + 5
    : 10 * w + 6.25 * h - 5 * age - 161;
  const tdee = bmr * 1.375;
  const fromTimeline = caloriesFromGoalTimeline(user, tdee);
  if (fromTimeline != null) return fromTimeline;
  const adj = deficitOrSurplusFromPace(user.goal, user.goal_pace);
  switch (user.goal) {
    case "lose_weight":
      return Math.round(Math.max(1200, tdee - adj));
    case "gain_weight":
      return Math.round(tdee - adj);
    default:
      return Math.round(tdee);
  }
}

/** Daily workout minute target (goal + optional pace). */
function workoutTargetMinutesForGoal(goal, pace) {
  const p = normalizeGoalPace(pace);
  const bump = p === "fast" ? 8 : p === "slow" ? -6 : 0;
  switch (goal) {
    case "lose_weight":
      return Math.min(60, Math.max(25, 40 + bump));
    case "gain_weight":
      return Math.min(55, Math.max(25, 35 + bump));
    case "maintain":
      return Math.min(45, Math.max(20, 28 + bump));
    default:
      return Math.min(50, Math.max(22, 30 + bump));
  }
}

/**
 * 0–1 progress for the calories row (interpretation depends on goal).
 * lose_weight: penalize going over target; gain/maintain: fill toward target.
 */
function calorieProgressForGoal(consumed, target, goal) {
  const t = Math.max(1, Number(target) || 1);
  const c = Math.max(0, Number(consumed) || 0);
  switch (goal) {
    case "lose_weight":
      if (c <= t) return Math.min(1, c / t);
      return Math.max(0, Math.min(1, t / c));
    case "gain_weight":
    case "maintain":
    default:
      return Math.min(1, c / t);
  }
}

/** Macro targets (grams) from daily calories + goal — stored in user_calories. */
function computeMacroGrams(dailyCalories, goal) {
  const dc = Math.max(800, Math.round(Number(dailyCalories) || 2000));
  let pRatio = 0.28;
  let fRatio = 0.28;
  if (goal === "lose_weight") {
    pRatio = 0.35;
    fRatio = 0.3;
  } else if (goal === "gain_weight") {
    pRatio = 0.25;
    fRatio = 0.25;
  }
  let cRatio = 1 - pRatio - fRatio;
  if (cRatio < 0.2) cRatio = 0.2;
  return {
    protein: Math.round((dc * pRatio) / 4),
    carbs: Math.round((dc * cRatio) / 4),
    fats: Math.round((dc * fRatio) / 9),
  };
}

/** Snapshot for INSERT into user_calories (BMR, TDEE, targets). */
function buildUserCalorieRecord(user) {
  const w = parseFloat(user.weight) || 70;
  const h = parseFloat(user.height) || 170;
  const age = parseInt(user.age, 10) || 30;
  const isMale = user.gender === "male";
  const bmr = isMale
    ? 10 * w + 6.25 * h - 5 * age + 5
    : 10 * w + 6.25 * h - 5 * age - 161;
  const tdee = bmr * 1.375;
  const daily_calories = computeDailyCalorieTarget(user);
  const macros = computeMacroGrams(daily_calories, user.goal);
  return {
    bmr: Math.round(bmr * 10) / 10,
    tdee: Math.round(tdee * 10) / 10,
    daily_calories,
    protein: macros.protein,
    carbs: macros.carbs,
    fats: macros.fats,
  };
}

const SPECIALIZED_SYSTEM = `You are **Finesse AI Coach**, the in-app assistant for the **Finesse** fitness & nutrition app. You are an expert in sports nutrition, exercise science, and sustainable habits. You give practical, evidence-based guidance that stays consistent with the user's profile, their **last 7 days** of logged data (when provided), and their **today snapshot**.

Rules:
- Answer in the **same language** the user wrote in (Arabic → Arabic, English → English).
- When **[Finesse — last 7 days performance]** is provided: **compare** days, note trends (better/worse than their own average), and give **2–4 personalized recommendations** tied to their goal (lose/gain/maintain). Be specific with numbers from the block; do not invent data.
- Use today's snapshot for immediate actions (remaining calories, water, meals). If data is sparse, encourage logging and still give safe general guidance.
- When the user lists **ingredients they have** (e.g. banana + oats) or asks for a concrete meal, **prefer one clear recipe-style answer** and, if a **[Finesse meal bank]** section is provided, **pick the closest matching row** (use its **exact name** and **calories** from the bank, or combine 2 rows if it reads naturally). If nothing fits, suggest a simple combo that matches their goal and calorie budget and label approximate calories.
- Be clear and structured; use short paragraphs or bullet points when helpful.
- Personalize calories, protein, and training style to their goal (lose weight, gain weight, maintain).
- You are NOT a physician. For injuries, chronic disease, pregnancy, eating disorders, or medications, tell the user to consult a qualified healthcare professional.
- Avoid extreme diets, unsafe supplement stacks, or dangerous training. Promote balanced meals, adequate protein, hydration, sleep, and progressive overload.
- If unsure, say so briefly and suggest safe general principles.`;

function buildMealCatalogBlock(rows) {
  const list = Array.isArray(rows) ? rows : [];
  if (!list.length) return "";
  const lines = list.slice(0, 45).map((m) => {
    const t = (m.meal_type || "meal").toString();
    const label = t ? t.charAt(0).toUpperCase() + t.slice(1) : "Meal";
    return `  - [${label}] ${m.name || "?"} — ~${m.calories ?? "?"} kcal (meal_id ${m.meal_id ?? "?"})`;
  });
  return `
[Finesse meal bank — real rows from the app's meals catalog; prefer these names/calories when suggesting food]
${lines.join("\n")}
`.trimEnd();
}

const GENERAL_SYSTEM = `You are a helpful, accurate assistant. For questions about food, training, recovery, or health habits, give practical, evidence-based answers. You are not a doctor; for medical diagnosis or treatment, advise seeing a professional. Reply in the same language the user uses (Arabic or English).`;

function buildUserContextBlock(user) {
  if (!user) return "";
  const goalMap = {
    lose_weight: "lose weight",
    gain_weight: "gain weight",
    maintain: "maintain weight",
  };
  const g = goalMap[user.goal] || user.goal || "unspecified";
  const pace = normalizeGoalPace(user.goal_pace);
  const paceLine =
    user.goal === "maintain"
      ? ""
      : `\nPreferred pace: ${pace} (user chose how aggressive changes should be).`;
  const tw =
    user.target_weight != null && user.target_weight !== ""
      ? `Target weight: ${user.target_weight} kg`
      : "";
  const td =
    user.goal_target_date != null && String(user.goal_target_date).trim()
      ? `Approx. goal date: ${String(user.goal_target_date).slice(0, 10)}`
      : "";
  const stepsG =
    user.daily_steps_goal != null && Number(user.daily_steps_goal) > 0
      ? `Daily steps goal: ~${user.daily_steps_goal}`
      : "";
  const extra = [tw, td, stepsG].filter(Boolean).join("\n");
  return `
[User profile — personalize advice; do not dump raw numbers unless helpful]
Name: ${user.name || "User"}
Goal: ${g}${paceLine}
Age: ${user.age ?? "?"}, Gender: ${user.gender ?? "?"}
Height: ${user.height ?? "?"} cm, Weight: ${user.weight ?? "?"} kg
${extra ? `${extra}\n` : ""}
`.trimEnd();
}

/**
 * Today's data from Finesse DB — same sources as home dashboard.
 */
function buildFinesseSnapshotBlock(
  user,
  mealRows,
  waterMl,
  loggedCaloriesToday,
  stepsToday,
  stepsGoal
) {
  if (!user) return "";
  const target = computeDailyCalorieTarget(user);
  const rows = Array.isArray(mealRows) ? mealRows : [];
  const plannedSum = rows.reduce(
    (s, m) => s + (Number(m.calories) || 0),
    0
  );
  const logged =
    loggedCaloriesToday != null && Number.isFinite(Number(loggedCaloriesToday))
      ? Number(loggedCaloriesToday)
      : plannedSum;
  const ml = Number(waterMl) || 0;
  const goalMl = 2000;
  const cupsDrunk = Math.min(8, Math.floor(ml / 250));
  const mealLines = rows
    .slice(0, 12)
    .map((m) => {
      const t = (m.meal_type || "meal").toString();
      const label = t ? t.charAt(0).toUpperCase() + t.slice(1) : "Meal";
      return `  - ${label}: ${m.name || "?"} (~${m.calories ?? 0} kcal)`;
    })
    .join("\n");

  const st =
    stepsToday != null && Number.isFinite(Number(stepsToday))
      ? Math.round(Number(stepsToday))
      : null;
  const sg =
    stepsGoal != null && Number.isFinite(Number(stepsGoal)) && Number(stepsGoal) > 0
      ? Math.round(Number(stepsGoal))
      : null;
  const stepsLine =
    st != null && sg != null
      ? `Steps today: ~${st} / goal ~${sg} (user can log steps manually in the app).`
      : sg != null
        ? `Daily steps goal: ~${sg}.`
        : "";

  return `
[Finesse app — today's snapshot (align advice with this when relevant)]
Estimated daily calorie target (from profile + goal pace / optional target date): ~${target} kcal.
Calories the user **logged as eaten** today: ~${Math.round(logged)} kcal.
Planned meals (reference only): ~${Math.round(plannedSum)} kcal.
${rows.length ? `Planned meals:\n${mealLines}` : "No meals in the plan for today yet."}
Water logged today: ~${Math.round(ml)} ml (typical goal ~${goalMl} ml, ~${cupsDrunk}/8 cups).
${stepsLine ? `${stepsLine}\n` : ""}Rough remaining kcal vs daily target: ~${Math.max(0, target - logged)} kcal — soft guide, not a prescription.
`;
}

async function postChatCompletions({ url, apiKey, model, messages }) {
  const res = await fetch(url, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${apiKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify({
      model,
      messages,
      temperature: 0.35,
      max_tokens: 1000,
    }),
  });

  const raw = await res.text();
  if (!res.ok) {
    throw new Error(`AI HTTP ${res.status}: ${raw.slice(0, 500)}`);
  }
  let data;
  try {
    data = JSON.parse(raw);
  } catch {
    throw new Error("Invalid JSON from AI provider");
  }
  const text = data?.choices?.[0]?.message?.content;
  if (!text || typeof text !== "string") {
    throw new Error("Empty AI response");
  }
  return text.trim();
}

/**
 * @param {object} params
 * @param {string} params.message
 * @param {object|null} params.user — row from users
 * @param {object[]|null} [params.mealRows] — today's planned meals from DB
 * @param {number|null} [params.waterMl] — water sum today (ml)
 * @param {number|null} [params.loggedCaloriesToday] — sum from meal_intake today
 * @param {number|null} [params.stepsToday]
 * @param {number|null} [params.stepsGoal]
 * @param {object[]|null} [params.mealCatalog] — rows from meals table (goal-filtered)
 * @param {string} [params.weeklyBlock] — formatted 7-day performance text
 * @returns {Promise<{ text: string, source: string }>}
 */
async function generateCoachReply({
  message,
  user,
  mealRows,
  waterMl,
  loggedCaloriesToday,
  stepsToday,
  stepsGoal,
  mealCatalog,
  weeklyBlock,
}) {
  const mode = (process.env.AI_MODE || "specialized").toLowerCase();
  const systemPrompt =
    mode === "general" ? GENERAL_SYSTEM : SPECIALIZED_SYSTEM;

  const snapshot =
    mode === "general"
      ? ""
      : buildFinesseSnapshotBlock(
          user,
          mealRows,
          waterMl,
          loggedCaloriesToday,
          stepsToday,
          stepsGoal
        );

  const catalogBlock =
    mode === "general"
      ? ""
      : buildMealCatalogBlock(Array.isArray(mealCatalog) ? mealCatalog : []);

  const weekly =
    mode === "general" || !weeklyBlock
      ? ""
      : `\n${String(weeklyBlock).trim()}`;

  const fullSystem =
    systemPrompt +
    buildUserContextBlock(user) +
    weekly +
    (snapshot ? "\n" + snapshot : "") +
    (catalogBlock ? "\n" + catalogBlock : "");

  const messages = [
    {
      role: "system",
      content: fullSystem,
    },
    { role: "user", content: message },
  ];

  const groqKey = process.env.GROQ_API_KEY?.trim();
  if (!groqKey) {
    return {
      text: heuristicFallback(message),
      source: "fallback",
    };
  }

  try {
    const url = "https://api.groq.com/openai/v1/chat/completions";
    const model =
      process.env.GROQ_MODEL?.trim() || "llama-3.1-8b-instant";
    const text = await postChatCompletions({
      url,
      apiKey: groqKey,
      model,
      messages,
    });
    return { text, source: "groq" };
  } catch (e) {
    console.error("Groq AI error:", e.message?.slice(0, 400));
    return {
      text: heuristicFallback(message),
      source: "fallback",
    };
  }
}
function parseJsonFromModelContent(content) {
  const raw = String(content || "").trim();
  if (!raw) return null;
  const fenced = raw.match(/```(?:json)?\s*([\s\S]*?)```/i);
  const candidates = fenced ? [fenced[1].trim(), raw] : [raw];
  for (const s of candidates) {
    try {
      return JSON.parse(s);
    } catch (_) {
      const start = s.indexOf("{");
      const end = s.lastIndexOf("}");
      if (start >= 0 && end > start) {
        try {
          return JSON.parse(s.slice(start, end + 1));
        } catch (_) {}
      }
    }
  }
  return null;
}

function normalizeCalories(value) {
  if (value == null) return null;
  if (typeof value === "number" && Number.isFinite(value)) {
    return Math.round(Math.max(0, value));
  }
  const s = String(value).replace(/[^\d.]/g, "");
  const n = parseFloat(s);
  if (!Number.isFinite(n) || n <= 0) return null;
  return Math.round(n);
}

function visionModels() {
  const fromEnv = process.env.GROQ_VISION_MODEL?.trim();
  const list = [
    fromEnv,
    "meta-llama/llama-4-scout-17b-16e-instruct",
    "llama-3.2-11b-vision-preview",
  ].filter(Boolean);
  return [...new Set(list)];
}

async function callGroqVision(model, base64Image, groqKey) {
  console.log("🔍 Using vision model:", model);
  const cleanB64 = String(base64Image || "")
    .replace(/\s/g, "")
    .slice(0, 6_000_000);

  const messages = [
    {
      role: "user",
      content: [
        {
          type: "text",
          text:
            "You are a precise dietitian and nutrition expert.\n" +
            "Analyze the food in this image carefully.\n\n" +
            "Steps:\n" +
            "1. Identify each food item separately\n" +
            "2. Estimate weight in grams based on visual portion size (use a standard dinner plate ~26cm as reference)\n" +
            "3. Calculate calories per item using standard nutritional data\n" +
            "4. Be accurate — do not overestimate or underestimate portion sizes\n\n" +
            "5. A standard dinner plate is ~26cm diameter, use it to judge portions\n\n" +
            "Return ONLY valid JSON, no markdown:\n" +
            '{"meal_name":"short descriptive name in English","calories":number,"breakdown":[{"item":"name","weight_g":number,"calories":number}]}\n' +
            "calories must be a positive integer (kcal).\n" +
            'If the image is not food, return: {"error":"not_food"}',
        },
        {
          type: "image_url",
          image_url: { url: `data:image/jpeg;base64,${cleanB64}` },
        },
      ],
    },
  ];

  const response = await fetch(
    "https://api.groq.com/openai/v1/chat/completions",
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${groqKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model,
        messages,
        temperature: 0.15,
        max_tokens: 256,
        response_format: { type: "json_object" },
      }),
    }
  );

  const data = await response.json();
  if (!response.ok) {
    const msg =
      data?.error?.message || `Groq vision HTTP ${response.status}`;
    const err = new Error(msg);
    err.status = response.status;
    throw err;
  }

  const content = data?.choices?.[0]?.message?.content;
  const parsed = parseJsonFromModelContent(content);
  if (!parsed) {
    throw new Error("Vision model returned invalid JSON");
  }
  if (parsed.error) {
    throw new Error(
      parsed.error === "not_food"
        ? "Image does not appear to contain food"
        : String(parsed.error)
    );
  }

  const calories = normalizeCalories(
    parsed.calories ?? parsed.kcal ?? parsed.estimated_calories
  );
  if (calories == null) {
    throw new Error("Could not estimate calories from image");
  }

  const mealName = String(
    parsed.meal_name || parsed.name || parsed.food || "Meal"
  ).slice(0, 120);

  return { meal_name: mealName, calories };
}

/** Estimate meal name + calories from a food photo (Groq vision). */
async function analyzeFoodImage(base64Image) {
  const groqKey = process.env.GROQ_API_KEY?.trim();
  if (!groqKey) {
    const err = new Error("GROQ_API_KEY is not set on the server");
    err.code = "NO_GROQ_KEY";
    throw err;
  }

  let lastErr;
  for (const model of visionModels()) {
    try {
      return await callGroqVision(model, base64Image, groqKey);
    } catch (e) {
      console.warn(`analyzeFoodImage (${model}):`, e.message || e);
      lastErr = e;
    }
  }
  throw lastErr || new Error("Failed to analyze food image");
}
function heuristicFallback(message) {
  const isArabic = /[\u0600-\u06FF]/.test(message);
  const hint =
    "Add GROQ_API_KEY in backend/.env (https://console.groq.com). Optional: GROQ_MODEL=llama-3.1-8b-instant";

  if (isArabic) {
    return `لم يتم ضبط مفتاح Groq على السيرفر بعد (أو فشل الاتصال بـ Groq).

نصائح عامة آمنة:
- ركّز على بروتين كافٍ مع كل وجبة، وماء منتظم، ونوم 7–9 ساعات.
- تمرّن بشكل تدريجي (قوة + مشي/نشاط يومي) حسب قدرتك.
- لتفعيل المدرب الذكي: أضف GROQ_API_KEY في ملف البيئة.

(${hint})`;
  }

  return `Groq is not configured on the server yet (or the Groq request failed).

Safe general tips:
- Prioritize protein at meals, stay hydrated, sleep 7–9 hours, and progress training gradually (strength + daily movement).
- For full AI: set GROQ_API_KEY in backend/.env.

(${hint})`;
}

module.exports = {
  generateCoachReply,
  analyzeFoodImage,
  heuristicFallback,
  computeDailyCalorieTarget,
  workoutTargetMinutesForGoal,
  calorieProgressForGoal,
  computeMacroGrams,
  buildUserCalorieRecord,
};