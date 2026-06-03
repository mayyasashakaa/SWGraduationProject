const {
  listForUser,
  markRead,
  markAllRead,
} = require("../services/notificationService");

exports.getNotifications = async (req, res) => {
  try {
    const limit = parseInt(req.query?.limit, 10);
    const out = await listForUser(req.userId, {
      limit: Number.isFinite(limit) ? limit : 50,
    });
    return res.status(200).json(out);
  } catch (e) {
    console.error("getNotifications:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.markNotificationRead = async (req, res) => {
  try {
    const id = req.params.id;
    if (!id) {
      return res.status(400).json({ message: "Notification id required" });
    }
    await markRead(req.userId, id);
    return res.status(200).json({ message: "OK" });
  } catch (e) {
    console.error("markNotificationRead:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};

exports.markAllNotificationsRead = async (req, res) => {
  try {
    await markAllRead(req.userId);
    return res.status(200).json({ message: "OK" });
  } catch (e) {
    console.error("markAllNotificationsRead:", e.message || e);
    return res.status(500).json({ message: "Database error" });
  }
};
