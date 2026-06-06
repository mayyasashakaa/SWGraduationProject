const subscriptionService = require("../services/subscriptionService");
const { normalizeApiRoleFromRoleName, sqlRoleNameSubquery } = require("../services/roleHelper");
const util = require("util");
const db = require("../config/db");

const dbQuery = util.promisify(db.query).bind(db);

/**
 * Blocks premium API routes unless user has active Pro (trial or paid) or staff role.
 */
async function requirePro(req, res, next) {
  try {
    const rows = await dbQuery(
      `SELECT u.*, ${sqlRoleNameSubquery("u")} AS _role_nm FROM users u WHERE u.user_id = ?`,
      [req.userId]
    );
    if (!rows || !rows[0]) {
      return res.status(404).json({ message: "User not found" });
    }
    const user = rows[0];
    const role = normalizeApiRoleFromRoleName(user._role_nm);
    const settings = await subscriptionService.getSettings();
    const sub = subscriptionService.resolveSubscription(user, settings);
    if (sub.isPro) {
      req.subscription = sub;
      return next();
    }
    return res.status(403).json({
      message: "Pro subscription required",
      code: "SUBSCRIPTION_REQUIRED",
      subscription: sub,
    });
  } catch (err) {
    console.error("requirePro:", err.message || err);
    return res.status(500).json({ message: "Server error" });
  }
}

module.exports = requirePro;