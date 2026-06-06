const ACTIVITY_DELTAS = {
  workout: 12,
  meal: 8,
  water: 10,
  steps: 10,
  manual: 15,
};

function challengeMatchesActivity(title, description, activityType) {
  const blob = `${title || ""} ${description || ""}`.toLowerCase();
  switch (activityType) {
    case "workout":
      return /workout|fitness|exercise|train|movement|30 day|gym/.test(blob);
    case "meal":
      return /meal|nutrition|calorie|eat|food|diet/.test(blob);
    case "water":
      return /water|hydrat|drink/.test(blob);
    case "steps":
      return /step|walk|move|10k|8000/.test(blob);
    case "manual":
      return true;
    default:
      return true;
  }
}

async function bumpChallengeProgress(dbQuery, userId, activityType) {
  const delta = ACTIVITY_DELTAS[activityType] || 10;
  const rows = await dbQuery(
    `SELECT uc.challenge_id, uc.progress_percentage, c.title, c.description
     FROM user_challenges uc
     JOIN challenges c ON c.challenge_id = uc.challenge_id
     WHERE uc.user_id = ? AND uc.status = 'active'`,
    [userId]
  );
  const updates = [];
  for (const row of rows || []) {
    if (
      activityType !== "manual" &&
      !challengeMatchesActivity(row.title, row.description, activityType)
    ) {
      continue;
    }
    const next = Math.min(
      100,
      (Number(row.progress_percentage) || 0) + delta
    );
    const status = next >= 100 ? "completed" : "active";
    await dbQuery(
      `UPDATE user_challenges
       SET progress_percentage = ?, status = ?
       WHERE user_id = ? AND challenge_id = ? AND status = 'active'`,
      [next, status, userId, row.challenge_id]
    );
    updates.push({
      challenge_id: row.challenge_id,
      progress_percentage: next,
      status,
    });
  }
  return updates;
}

async function bumpSingleChallenge(dbQuery, userId, challengeId, delta = 15) {
  const rows = await dbQuery(
    `SELECT progress_percentage, status FROM user_challenges
     WHERE user_id = ? AND challenge_id = ? LIMIT 1`,
    [userId, challengeId]
  );
  if (!rows?.[0] || rows[0].status === "cancelled") return null;
  const current = Number(rows[0].progress_percentage) || 0;
  if (rows[0].status === "completed" || current >= 100) {
    return { progress_percentage: 100, status: "completed" };
  }
  const next = Math.min(100, current + delta);
  const status = next >= 100 ? "completed" : "active";
  await dbQuery(
    `UPDATE user_challenges SET progress_percentage = ?, status = ?
     WHERE user_id = ? AND challenge_id = ? AND status = 'active'`,
    [next, status, userId, challengeId]
  );
  return { progress_percentage: next, status };
}

module.exports = {
  bumpChallengeProgress,
  bumpSingleChallenge,
};