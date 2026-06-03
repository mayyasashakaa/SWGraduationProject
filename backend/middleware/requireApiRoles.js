const db = require("../config/db");
const {
  normalizeApiRoleFromRoleName,
  sqlRoleNameSubquery,
} = require("../services/roleHelper");

/**
 * After verifyToken: allow only if the user's API role is in `allowed` (e.g. ['admin','coach']).
 */
function requireApiRoles(allowed) {
  const set = new Set(
    (allowed || []).map((x) => String(x ?? "").trim().toLowerCase())
  );
  return function requireApiRolesMw(req, res, next) {
    const userId = req.userId;
    if (!userId) {
      return res.status(401).json({ message: "Unauthorized" });
    }
    const q = `SELECT ${sqlRoleNameSubquery("u")} AS _role_nm FROM users u WHERE u.user_id = ? LIMIT 1`;
    db.query(q, [userId], (err, rows) => {
      if (err) {
        console.error("requireApiRoles:", err.message);
        return res.status(500).json({ message: "Database error" });
      }
      if (!rows || !rows[0]) {
        return res.status(404).json({ message: "User not found" });
      }
      const apiRole = normalizeApiRoleFromRoleName(rows[0]._role_nm);
      if (!set.has(apiRole)) {
        return res.status(403).json({ message: "Insufficient permissions" });
      }
      req.apiRole = apiRole;
      next();
    });
  };
}

module.exports = requireApiRoles;