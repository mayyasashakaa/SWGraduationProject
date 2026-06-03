const crypto = require("crypto");

const DEFAULT_JITSI_HOST = "https://meet.jit.si";

function jitsiBaseUrl() {
  const raw = String(process.env.JITSI_BASE_URL || DEFAULT_JITSI_HOST).trim();
  return raw.replace(/\/+$/, "");
}

function roomNameForThread(threadId) {
  const secret = process.env.JWT_SECRET || "finesse";
  const hash = crypto
    .createHash("sha256")
    .update(`${secret}:support-thread:${threadId}`)
    .digest("hex")
    .slice(0, 16);
  return `finesse-support-${threadId}-${hash}`;
}

/**
 * Instant video room (Jitsi) — no API keys required.
 */
function createSupportVideoCall({ threadId, subject }) {
  const room = roomNameForThread(threadId);
  const base = jitsiBaseUrl();
  const joinUrl = `${base}/${room}`;
  const label = subject
    ? String(subject).trim().slice(0, 80)
    : `Support #${threadId}`;

  return {
    meetingId: room,
    joinUrl,
    password: "",
    topic: `Finesse — ${label}`,
  };
}

module.exports = {
  createSupportVideoCall,
  jitsiBaseUrl,
};