const db = require("../config/db");
const {
  normalizeApiRoleFromRoleName,
  sqlRoleNameSubquery,
} = require("../services/roleHelper");

/** After verifyToken: admin if joined role_name maps to admin. */
module.exports = function requireAdmin(req, res, next) {
  const userId = req.userId;
  if (!userId) {
    return res.status(401).json({ message: "Unauthorized" });
  }
  const q = `SELECT ${sqlRoleNameSubquery("u")} AS _role_nm FROM users u WHERE u.user_id = ? LIMIT 1`;
  db.query(q, [userId], (err, rows) => {
    if (err) {
      console.error("requireAdmin:", err.message);
      return res.status(500).json({ message: "Database error" });
    }
    if (!rows || !rows[0]) {
      return res.status(404).json({ message: "User not found" });
    }
    const role = normalizeApiRoleFromRoleName(rows[0]._role_nm);
    if (role !== "admin") {
      return res.status(403).json({ message: "Admin access required" });
    }
    next();
  });
};