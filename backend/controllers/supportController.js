const util = require("util");
const db = require("../config/db");
const { sqlRoleNameSubquery } = require("../services/roleHelper");
const { createSupportVideoCall } = require("../services/videoCallService");
const { insertUserNotification } = require("../services/notificationService");

const dbQuery = util.promisify(db.query).bind(db);

const ALLOWED_TARGETS = new Set(["coach", "nutritionist", "admin"]);
const ALLOWED_STATUSES = new Set(["open", "closed"]);

function _targetRole(v) {
  const s = String(v || "")
    .trim()
    .toLowerCase();
  return ALLOWED_TARGETS.has(s) ? s : null;
}

function _threadStatus(v) {
  const s = String(v || "")
    .trim()
    .toLowerCase();
  return ALLOWED_STATUSES.has(s) ? s : null;
}

function _cleanMessage(v) {
  const s = String(v ?? "").trim();
  if (!s) return null;
  return s.slice(0, 3000);
}

async function _getUserRole(userId) {
  const rows = await dbQuery(
    `SELECT ${sqlRoleNameSubquery("u")} AS _role_nm FROM users u WHERE u.user_id = ? LIMIT 1`,
    [userId]
  );
  return String(rows?.[0]?._role_nm || "user").toLowerCase();
}

async function _loadThread(threadId) {
  const rows = await dbQuery(
    `SELECT t.*, u.name AS user_name, u.email AS user_email
     FROM support_threads t
     JOIN users u ON u.user_id = t.user_id
     WHERE t.thread_id = ? LIMIT 1`,
    [threadId]
  );
  return rows?.[0] || null;
}

async function _assertUserThreadAccess(userId, threadId) {
  const thread = await _loadThread(threadId);
  if (!thread || Number(thread.user_id) !== Number(userId)) return null;
  return thread;
}

async function _assertStaffThreadAccess(userId, staffRole, threadId) {
  const thread = await _loadThread(threadId);
  if (!thread) return null;
  if (staffRole === "admin") return thread;
  if (thread.target_role !== staffRole) return null;
  return thread;
}

function _threadSelectExtra() {
  return `t.thread_id, t.user_id, t.target_role, t.subject, t.status, t.created_at, t.updated_at,
          u.name AS user_name, u.email AS user_email,
          (SELECT body FROM support_messages sm WHERE sm.thread_id = t.thread_id ORDER BY sm.message_id DESC LIMIT 1) AS last_message`;
}

exports.createUserThread = async (req, res) => {
  try {
    const targetRole = _targetRole(req.body?.target_role);
    const subject = String(req.body?.subject || "").trim().slice(0, 160);
    const body = _cleanMessage(req.body?.message);
    if (!targetRole || !body) {
      return res
        .status(400)
        .json({ message: "target_role and message are required" });
    }

    const out = await dbQuery(
      `INSERT INTO support_threads (user_id, target_role, subject, status)
       VALUES (?, ?, ?, 'open')`,
      [req.userId, targetRole, subject || null]
    );
    const threadId = out.insertId;
    const userRole = await _getUserRole(req.userId);
    await dbQuery(
      `INSERT INTO support_messages (thread_id, sender_user_id, sender_role, body)
       VALUES (?, ?, ?, ?)`,
      [threadId, req.userId, userRole, body]
    );

    const row = await _loadThread(threadId);
    return res.status(201).json({ thread: row });
  } catch (e) {
    console.error("createUserThread:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.listUserThreads = async (req, res) => {
  try {
    const status = _threadStatus(req.query?.status);
    const params = [req.userId];
    let sql = `SELECT ${_threadSelectExtra()}
               FROM support_threads t
               JOIN users u ON u.user_id = t.user_id
               WHERE t.user_id = ?`;
    if (status) {
      sql += " AND t.status = ?";
      params.push(status);
    }
    sql += " ORDER BY t.updated_at DESC, t.thread_id DESC LIMIT 100";
    const rows = await dbQuery(sql, params);
    return res.status(200).json({ threads: rows || [] });
  } catch (e) {
    console.error("listUserThreads:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.listUserThreadMessages = async (req, res) => {
  try {
    const threadId = parseInt(req.params.id, 10);
    if (!Number.isFinite(threadId)) {
      return res.status(400).json({ message: "Invalid thread id" });
    }
    const thread = await _assertUserThreadAccess(req.userId, threadId);
    if (!thread) return res.status(404).json({ message: "Thread not found" });
    const rows = await dbQuery(
      `SELECT message_id, thread_id, sender_user_id, sender_role, body, created_at
       FROM support_messages
       WHERE thread_id = ?
       ORDER BY message_id ASC`,
      [threadId]
    );
    return res.status(200).json({ thread, messages: rows || [] });
  } catch (e) {
    console.error("listUserThreadMessages:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.sendUserThreadMessage = async (req, res) => {
  try {
    const threadId = parseInt(req.params.id, 10);
    if (!Number.isFinite(threadId)) {
      return res.status(400).json({ message: "Invalid thread id" });
    }
    const thread = await _assertUserThreadAccess(req.userId, threadId);
    if (!thread) return res.status(404).json({ message: "Thread not found" });
    const body = _cleanMessage(req.body?.message);
    if (!body) return res.status(400).json({ message: "message is required" });
    const userRole = await _getUserRole(req.userId);
    await dbQuery(
      `INSERT INTO support_messages (thread_id, sender_user_id, sender_role, body)
       VALUES (?, ?, ?, ?)`,
      [threadId, req.userId, userRole, body]
    );
    await dbQuery(
      "UPDATE support_threads SET status = 'open', updated_at = CURRENT_TIMESTAMP WHERE thread_id = ?",
      [threadId]
    );
    return res.status(200).json({ message: "Sent" });
  } catch (e) {
    console.error("sendUserThreadMessage:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.listStaffThreads = async (req, res) => {
  try {
    const apiRole = String(req.apiRole || "").toLowerCase();
    const target = _targetRole(req.query?.target_role);
    const status = _threadStatus(req.query?.status);
    const onlyMine = req.query?.mine === "1";
    const params = [];
    let sql = `SELECT ${_threadSelectExtra()}
               FROM support_threads t
               JOIN users u ON u.user_id = t.user_id
               WHERE 1=1`;
    if (apiRole !== "admin") {
      sql += " AND t.target_role = ?";
      params.push(apiRole);
    } else if (target) {
      sql += " AND t.target_role = ?";
      params.push(target);
    }
    if (status) {
      sql += " AND t.status = ?";
      params.push(status);
    }
    if (onlyMine) {
      sql += ` AND EXISTS (
        SELECT 1 FROM support_messages sm
        WHERE sm.thread_id = t.thread_id
          AND sm.sender_user_id = ?
      )`;
      params.push(req.userId);
    }
    sql += " ORDER BY t.updated_at DESC, t.thread_id DESC LIMIT 200";
    const rows = await dbQuery(sql, params);
    return res.status(200).json({ threads: rows || [] });
  } catch (e) {
    console.error("listStaffThreads:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.listStaffThreadMessages = async (req, res) => {
  try {
    const threadId = parseInt(req.params.id, 10);
    if (!Number.isFinite(threadId)) {
      return res.status(400).json({ message: "Invalid thread id" });
    }
    const apiRole = String(req.apiRole || "").toLowerCase();
    const thread = await _assertStaffThreadAccess(req.userId, apiRole, threadId);
    if (!thread) return res.status(404).json({ message: "Thread not found" });
    const rows = await dbQuery(
      `SELECT message_id, thread_id, sender_user_id, sender_role, body, created_at
       FROM support_messages
       WHERE thread_id = ?
       ORDER BY message_id ASC`,
      [threadId]
    );
    return res.status(200).json({ thread, messages: rows || [] });
  } catch (e) {
    console.error("listStaffThreadMessages:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.sendStaffThreadMessage = async (req, res) => {
  try {
    const threadId = parseInt(req.params.id, 10);
    if (!Number.isFinite(threadId)) {
      return res.status(400).json({ message: "Invalid thread id" });
    }
    const apiRole = String(req.apiRole || "").toLowerCase();
    const thread = await _assertStaffThreadAccess(req.userId, apiRole, threadId);
    if (!thread) return res.status(404).json({ message: "Thread not found" });
    const body = _cleanMessage(req.body?.message);
    if (!body) return res.status(400).json({ message: "message is required" });
    const ins = await dbQuery(
      `INSERT INTO support_messages (thread_id, sender_user_id, sender_role, body)
       VALUES (?, ?, ?, ?)`,
      [threadId, req.userId, apiRole, body]
    );
    await dbQuery(
      "UPDATE support_threads SET status = 'open', updated_at = CURRENT_TIMESTAMP WHERE thread_id = ?",
      [threadId]
    );
    try {
      await insertUserNotification(thread.user_id, {
        type: "support",
        title: `New reply from ${apiRole}`,
        body: body.slice(0, 500),
        payload: {
          thread_id: threadId,
          message_id: ins?.insertId,
        },
      });
    } catch (_) {}
    return res.status(200).json({ message: "Sent" });
  } catch (e) {
    console.error("sendStaffThreadMessage:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.setThreadStatus = async (req, res) => {
  try {
    const threadId = parseInt(req.params.id, 10);
    if (!Number.isFinite(threadId)) {
      return res.status(400).json({ message: "Invalid thread id" });
    }
    const apiRole = String(req.apiRole || "").toLowerCase();
    const thread = await _assertStaffThreadAccess(req.userId, apiRole, threadId);
    if (!thread) return res.status(404).json({ message: "Thread not found" });
    const status = _threadStatus(req.body?.status);
    if (!status) {
      return res.status(400).json({ message: "status must be open or closed" });
    }
    await dbQuery(
      "UPDATE support_threads SET status = ?, updated_at = CURRENT_TIMESTAMP WHERE thread_id = ?",
      [status, threadId]
    );
    return res.status(200).json({ message: "Status updated", status });
  } catch (e) {
    console.error("setThreadStatus:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};

const VIDEO_CALL_REUSE_MS = 4 * 60 * 60 * 1000;

function _formatVideoCallChatMessage(meeting) {
  return [
    "📹 Video call",
    `Join: ${meeting.joinUrl}`,
    "Tap the link or use the video button to join.",
  ].join("\n");
}

function _videoCallFromThreadRow(thread) {
  if (!thread?.active_zoom_join_url) return null;
  const created = thread.active_zoom_created_at
    ? new Date(thread.active_zoom_created_at).getTime()
    : 0;
  if (!created || Date.now() - created > VIDEO_CALL_REUSE_MS) return null;
  return {
    meetingId: thread.active_zoom_meeting_id,
    joinUrl: thread.active_zoom_join_url,
    password: "",
    reused: true,
  };
}

async function _createVideoCallForThread(req, res, loadThreadFn) {
  try {
    const threadId = parseInt(req.params.id, 10);
    if (!Number.isFinite(threadId)) {
      return res.status(400).json({ message: "Invalid thread id" });
    }

    const thread = await loadThreadFn(req, threadId);
    if (!thread) return res.status(404).json({ message: "Thread not found" });
    if (String(thread.status).toLowerCase() === "closed") {
      return res.status(400).json({ message: "Conversation is closed" });
    }

    const forceNew = req.body?.force === true || req.query?.new === "1";
    const existing = !forceNew ? _videoCallFromThreadRow(thread) : null;
    if (existing) {
      return res.status(200).json({ meeting: existing, reused: true });
    }

    const subject = thread.subject
      ? String(thread.subject).trim()
      : `Ticket #${threadId}`;
    const meeting = createSupportVideoCall({ threadId, subject });

    await dbQuery(
      `UPDATE support_threads SET
         active_zoom_meeting_id = ?,
         active_zoom_join_url = ?,
         active_zoom_password = NULL,
         active_zoom_host_start_url = NULL,
         active_zoom_created_at = CURRENT_TIMESTAMP,
         status = 'open',
         updated_at = CURRENT_TIMESTAMP
       WHERE thread_id = ?`,
      [meeting.meetingId, meeting.joinUrl, threadId]
    );

    const senderRole = await _getUserRole(req.userId);
    const body = _formatVideoCallChatMessage(meeting);
    await dbQuery(
      `INSERT INTO support_messages (thread_id, sender_user_id, sender_role, body)
       VALUES (?, ?, ?, ?)`,
      [threadId, req.userId, senderRole, body]
    );

    return res.status(201).json({
      meeting: {
        meetingId: meeting.meetingId,
        joinUrl: meeting.joinUrl,
        topic: meeting.topic,
      },
      reused: false,
    });
  } catch (e) {
    console.error("createVideoCallForThread:", e.message || e);
    return res.status(500).json({
      message: e.message || "Could not start video call",
    });
  }
}

exports.createUserThreadVideoCall = (req, res) =>
  _createVideoCallForThread(req, res, async (r, threadId) =>
    _assertUserThreadAccess(r.userId, threadId)
  );

exports.createStaffThreadVideoCall = (req, res) =>
  _createVideoCallForThread(req, res, async (r, threadId) => {
    const apiRole = String(r.apiRole || "").toLowerCase();
    return _assertStaffThreadAccess(r.userId, apiRole, threadId);
  });

/** @deprecated use createUserThreadVideoCall */
exports.createUserThreadZoomMeeting = exports.createUserThreadVideoCall;
/** @deprecated use createStaffThreadVideoCall */
exports.createStaffThreadZoomMeeting = exports.createStaffThreadVideoCall;

exports.getMySupportNotifications = async (req, res) => {
  try {
    const sinceIdRaw = parseInt(req.query?.since_message_id, 10);
    const sinceId = Number.isFinite(sinceIdRaw) && sinceIdRaw > 0 ? sinceIdRaw : 0;
    const me = Number(req.userId);
    const role = await _getUserRole(me);

    let whereScope = "";
    const params = [sinceId, me];
    if (role === "admin") {
      whereScope = "1=1";
    } else if (role === "coach" || role === "nutritionist") {
      whereScope = "st.target_role = ?";
      params.push(role);
    } else {
      whereScope = "st.user_id = ?";
      params.push(me);
    }

    const latestRows = await dbQuery(
      `SELECT COALESCE(MAX(sm.message_id), 0) AS latestMessageId
       FROM support_messages sm
       JOIN support_threads st ON st.thread_id = sm.thread_id
       WHERE ${whereScope}`,
      params.slice(2)
    );
    const latestMessageId = Number(latestRows?.[0]?.latestMessageId) || 0;

    const rows = await dbQuery(
      `SELECT sm.message_id, sm.thread_id, sm.sender_user_id, sm.sender_role, sm.body, sm.created_at,
              st.subject, st.target_role, st.user_id, u.name AS user_name
       FROM support_messages sm
       JOIN support_threads st ON st.thread_id = sm.thread_id
       JOIN users u ON u.user_id = st.user_id
       WHERE sm.message_id > ? AND sm.sender_user_id <> ? AND ${whereScope}
       ORDER BY sm.message_id ASC
       LIMIT 30`,
      params
    );

    const notifications = (rows || []).map((r) => ({
      message_id: Number(r.message_id),
      thread_id: Number(r.thread_id),
      title:
        role === "user"
          ? `New reply from ${String(r.sender_role || "support")}`
          : `User ${String(r.user_name || r.user_id)} sent a message`,
      body: String(r.body || "").slice(0, 140),
      created_at: r.created_at,
    }));

    return res.status(200).json({
      viewer_user_id: me,
      viewer_role: role,
      latestMessageId,
      notifications,
    });
  } catch (e) {
    console.error("getMySupportNotifications:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};