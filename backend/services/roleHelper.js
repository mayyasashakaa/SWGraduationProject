/**
 * DB: users.role_id → FK on a roles table.
 * Default table name is `role`; if your schema uses `roles` (common), set in .env:
 *   DB_ROLE_TABLE=roles
 * API / Flutter use role: "admin" | "coach" | "nutritionist" | "user".
 */

/** Sanitized table identifier (no backticks). */
function roleTableIdent() {
  const t = String(process.env.DB_ROLE_TABLE || "role").trim();
  if (!/^[a-zA-Z0-9_]+$/.test(t)) return "role";
  return t;
}

/** Backtick-wrapped table name for SQL. */
function roleTableSql() {
  return "`" + roleTableIdent() + "`";
}

/** role_name from DB → API role */
function normalizeApiRoleFromRoleName(name) {
  const n = String(name ?? "")
    .trim()
    .toLowerCase();
  if (
    n === "admin" ||
    n === "administrator" ||
    n === "super_admin" ||
    n === "superadmin"
  ) {
    return "admin";
  }
  if (n === "coach" || n === "trainer" || n === "personal_trainer") {
    return "coach";
  }
  if (
    n === "nutritionist" ||
    n === "dietitian" ||
    n === "nutrition" ||
    n === "dietician"
  ) {
    return "nutritionist";
  }
  return "user";
}

/** Subquery: lowercase role_name for users row, or NULL if no role / no match */
function sqlRoleNameSubquery(userTableAlias = "u") {
  return `(SELECT LOWER(TRIM(role_name)) FROM ${roleTableSql()} WHERE role_id = ${userTableAlias}.role_id LIMIT 1)`;
}

/** ADMIN_EMAIL from .env: trim, strip BOM/quotes, lowercase (empty if unset). */
function normalizedAdminEmailFromEnv() {
  let s = String(process.env.ADMIN_EMAIL ?? "").trim();
  s = s.replace(/^\uFEFF/, "");
  s = s.replace(/^['"]+|['"]+$/g, "");
  return s.trim().toLowerCase();
}

module.exports = {
  normalizeApiRoleFromRoleName,
  sqlRoleNameSubquery,
  normalizedAdminEmailFromEnv,
  roleTableIdent,
  roleTableSql,
};