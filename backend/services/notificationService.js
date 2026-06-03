const util = require("util");
const db = require("../config/db");
const { sqlRoleNameSubquery } = require("./roleHelper");

const dbQuery = util.promisify(db.query).bind(db);

const USER_NOTIFICATIONS_DDL = `
CREATE TABLE IF NOT EXISTS user_notifications (
  notification_id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  type VARCHAR(32) NOT NULL DEFAULT 'general',
  title VARCHAR(160) NOT NULL,
  body VARCHAR(500) NOT NULL,
  payload_json JSON NULL,
  read_at TIMESTAMP NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  KEY idx_user_notifications_user_created (user_id, created_at),
  FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
)`;

const NOTIFICATION_READ_MARKS_DDL = `
CREATE TABLE IF NOT EXISTS notification_read_marks (
  user_id INT NOT NULL,
  ref_key VARCHAR(64) NOT NULL,
  read_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (user_id, ref_key),
  FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
)`;

function ensureUserNotificationsTable(callback) {
  db.query(USER_NOTIFICATIONS_DDL, (e1) => {
    if (e1) {
      console.error("user_notifications table error:", e1.message);
      if (typeof callback === "function") callback(e1);
      return;
    }
    db.query(NOTIFICATION_READ_MARKS_DDL, (e2) => {
      if (e2) {
        console.error("notification_read_marks table error:", e2.message);
      } else {
        console.log("user_notifications tables ready ✅");
      }
      if (typeof callback === "function") callback(e2);
    });
  });
}

async function insertUserNotification(userId, { type, title, body, payload }) {
  const uid = Number(userId);
  if (!Number.isFinite(uid) || uid <= 0) return null;
  const t = String(type || "general").slice(0, 32);
  const ti = String(title || "Notification").slice(0, 160);
  const b = String(body || "").slice(0, 500);
  const payloadJson =
    payload != null ? JSON.stringify(payload) : null;
  const out = await dbQuery(
    `INSERT INTO user_notifications (user_id, type, title, body, payload_json)
     VALUES (?, ?, ?, ?, ?)`,
    [uid, t, ti, b, payloadJson]
  );
  return out?.insertId ?? null;
}

async function _getUserRole(userId) {
  const rows = await dbQuery(
    `SELECT ${sqlRoleNameSubquery("u")} AS _role_nm FROM users u WHERE u.user_id = ? LIMIT 1`,
    [userId]
  );
  return String(rows?.[0]?._role_nm || "user").toLowerCase();
}

async function _supportScope(userId, role) {
  if (role === "admin") return { where: "1=1", params: [] };
  if (role === "coach" || role === "nutritionist") {
    return { where: "st.target_role = ?", params: [role] };
  }
  return { where: "st.user_id = ?", params: [userId] };
}

function _mapRow(r) {
  let payload = null;
  if (r.payload_json) {
    try {
      payload =
        typeof r.payload_json === "string"
          ? JSON.parse(r.payload_json)
          : r.payload_json;
    } catch (_) {
      payload = null;
    }
  }
  return {
    id: String(r.notification_id),
    source: "app",
    type: r.type || "general",
    title: r.title,
    body: r.body,
    created_at: r.created_at,
    read: r.read_at != null,
    payload,
  };
}

async function listForUser(userId, { limit = 50 } = {}) {
  const me = Number(userId);
  const role = await _getUserRole(me);
  const lim = Math.min(Math.max(Number(limit) || 50, 1), 100);

  const appRows = await dbQuery(
    `SELECT notification_id, type, title, body, payload_json, read_at, created_at
     FROM user_notifications
     WHERE user_id = ?
     ORDER BY created_at DESC
     LIMIT ?`,
    [me, lim]
  );

  const scope = await _supportScope(me, role);
  // Params order must match SQL placeholders:
  // nrm.user_id = ? , sm.sender_user_id <> ? , (optional scope param...), LIMIT ?
  const supportParams = [me, me, ...scope.params, lim];
  const supportRows = await dbQuery(
    `SELECT sm.message_id, sm.thread_id, sm.sender_user_id, sm.sender_role,
            sm.body, sm.created_at, st.subject, st.target_role, st.user_id,
            u.name AS user_name,
            (nrm.ref_key IS NOT NULL) AS is_read
     FROM support_messages sm
     JOIN support_threads st ON st.thread_id = sm.thread_id
     JOIN users u ON u.user_id = st.user_id
     LEFT JOIN notification_read_marks nrm
       ON nrm.user_id = ? AND nrm.ref_key = CONCAT('support:', sm.message_id)
     WHERE sm.sender_user_id <> ? AND ${scope.where}
     ORDER BY sm.message_id DESC
     LIMIT ?`,
    supportParams
  );

  const supportItems = (supportRows || []).map((r) => ({
    id: `support-${r.message_id}`,
    source: "support",
    type: "support",
    title:
      role === "user"
        ? `New reply from ${String(r.sender_role || "support")}`
        : `Message from ${String(r.user_name || r.user_id)}`,
    body: String(r.body || "").slice(0, 500),
    created_at: r.created_at,
    read: Boolean(r.is_read),
    payload: {
      thread_id: Number(r.thread_id),
      message_id: Number(r.message_id),
      subject: r.subject,
    },
  }));

  const appItems = (appRows || []).map(_mapRow);
  const merged = [...appItems, ...supportItems].sort((a, b) => {
    const ta = new Date(a.created_at).getTime();
    const tb = new Date(b.created_at).getTime();
    return tb - ta;
  });

  const unreadCount = merged.filter((n) => !n.read).length;
  return {
    notifications: merged.slice(0, lim),
    unreadCount,
  };
}

async function markRead(userId, notificationId) {
  const me = Number(userId);
  const id = String(notificationId || "");

  if (id.startsWith("support-")) {
    const messageId = parseInt(id.replace("support-", ""), 10);
    if (!Number.isFinite(messageId)) return false;
    await dbQuery(
      `INSERT INTO notification_read_marks (user_id, ref_key)
       VALUES (?, ?)
       ON DUPLICATE KEY UPDATE read_at = CURRENT_TIMESTAMP`,
      [me, `support:${messageId}`]
    );
    return true;
  }

  const numId = parseInt(id, 10);
  if (!Number.isFinite(numId)) return false;
  const out = await dbQuery(
    `UPDATE user_notifications SET read_at = CURRENT_TIMESTAMP
     WHERE notification_id = ? AND user_id = ? AND read_at IS NULL`,
    [numId, me]
  );
  return (out?.affectedRows ?? 0) > 0;
}

async function markAllRead(userId) {
  const me = Number(userId);
  const { notifications } = await listForUser(me, { limit: 100 });
  await dbQuery(
    `UPDATE user_notifications SET read_at = CURRENT_TIMESTAMP
     WHERE user_id = ? AND read_at IS NULL`,
    [me]
  );
  for (const n of notifications) {
    if (n.id.startsWith("support-")) {
      const messageId = parseInt(n.id.replace("support-", ""), 10);
      if (Number.isFinite(messageId)) {
        await dbQuery(
          `INSERT INTO notification_read_marks (user_id, ref_key)
           VALUES (?, ?)
           ON DUPLICATE KEY UPDATE read_at = CURRENT_TIMESTAMP`,
          [me, `support:${messageId}`]
        );
      }
    }
  }
  return true;
}

module.exports = {
  ensureUserNotificationsTable,
  insertUserNotification,
  listForUser,
  markRead,
  markAllRead,
};
