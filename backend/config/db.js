const mysql = require("mysql2");
const {
  normalizedAdminEmailFromEnv,
  roleTableSql,
} = require("../services/roleHelper");

const db = mysql.createConnection({
  host: process.env.DB_HOST,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,
});

db.connect((err) => {
  if (err) {
    console.error("Database connection failed:", err);
    return;
  }
  console.log("MySQL Connected ✅");
});

/** Run after connect; server should wait on this before listen. */
const MEAL_INTAKE_DDL = `
CREATE TABLE IF NOT EXISTS meal_intake (
  intake_id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  record_date DATE NOT NULL,
  meal_id INT NULL,
  calories INT NOT NULL,
  note VARCHAR(255) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  FOREIGN KEY (meal_id) REFERENCES meals(meal_id) ON DELETE SET NULL,
  UNIQUE KEY uq_user_date_planned_meal (user_id, record_date, meal_id)
)`;

function ensureMealIntakeTable(callback) {
  db.query(MEAL_INTAKE_DDL, (e2) => {
    if (e2) {
      console.error("Could not ensure meal_intake table:", e2.message);
      console.error(
        "→ Run backend/sql/meal_intake_only.sql in MySQL if this persists."
      );
    } else {
      console.log("meal_intake table ready ✅");
    }
    if (typeof callback === "function") callback(e2);
  });
}

const DAILY_STEPS_DDL = `
CREATE TABLE IF NOT EXISTS daily_steps (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  record_date DATE NOT NULL,
  steps INT UNSIGNED NOT NULL DEFAULT 0,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_daily_steps_user_date (user_id, record_date),
  FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
)`;

function ensureDailyStepsTable(callback) {
  db.query(DAILY_STEPS_DDL, (e2) => {
    if (e2) {
      console.error("Could not ensure daily_steps table:", e2.message);
      console.error(
        "→ Run backend/sql/user_preferences_steps.sql in MySQL if this persists."
      );
    } else {
      console.log("daily_steps table ready ✅");
    }
    if (typeof callback === "function") callback(e2);
  });
}

function isDuplicateColumnError(err) {
  if (!err) return false;
  const msg = String(err.message || err.sqlMessage || "");
  return (
    err.code === "ER_DUP_FIELDNAME" ||
    err.errno === 1060 ||
    msg.includes("Duplicate column name")
  );
}

/** Adds goal pace / steps prefs / profile_image columns if missing (safe re-run). */
function ensureUserPreferenceColumns(callback) {
  const statements = [
    "ALTER TABLE users ADD COLUMN goal_pace VARCHAR(16) NOT NULL DEFAULT 'moderate'",
    "ALTER TABLE users ADD COLUMN goal_target_date DATE NULL",
    "ALTER TABLE users ADD COLUMN daily_steps_goal INT UNSIGNED NOT NULL DEFAULT 8000",
    "ALTER TABLE users ADD COLUMN target_weight DECIMAL(6,2) NULL",
    "ALTER TABLE users ADD COLUMN profile_image MEDIUMTEXT NULL",
  ];
  let index = 0;
  function runNext() {
    if (index >= statements.length) {
      console.log("users preference columns ready ✅");
      if (typeof callback === "function") callback();
      return;
    }
    const sql = statements[index];
    index += 1;
    db.query(sql, (err) => {
      if (err && !isDuplicateColumnError(err)) {
        console.error("ensureUserPreferenceColumns:", err.message);
        console.error(
          "→ Run backend/sql/user_preferences_steps.sql in MySQL if this persists."
        );
      }
      runNext();
    });
  }
  runNext();
}

function roleTableDdl() {
  const t = roleTableSql();
  return `
CREATE TABLE IF NOT EXISTS ${t} (
  role_id INT AUTO_INCREMENT PRIMARY KEY,
  role_name VARCHAR(50) NOT NULL
)`;
}

/**
 * Creates `role` if missing, seeds user/admin rows, backfills users.role_id, promotes ADMIN_EMAIL.
 */
function ensureRoleBootstrap(callback) {
  const RT = roleTableSql();
  db.query(roleTableDdl(), [], (e0) => {
    if (e0) {
      console.error("ensureRoleBootstrap (CREATE TABLE roles):", e0.message);
      if (typeof callback === "function") callback();
      return;
    }
    console.log(
      `${RT} table ready ✅ (set DB_ROLE_TABLE in .env if your FK uses another name, e.g. roles)`
    );

    const seeds = [
      `INSERT INTO ${RT} (role_name) SELECT 'user' WHERE NOT EXISTS (SELECT 1 FROM ${RT} WHERE LOWER(TRIM(role_name)) = 'user' LIMIT 1)`,
      `INSERT INTO ${RT} (role_name) SELECT 'admin' WHERE NOT EXISTS (SELECT 1 FROM ${RT} WHERE LOWER(TRIM(role_name)) = 'admin' LIMIT 1)`,
      `INSERT INTO ${RT} (role_name) SELECT 'coach' WHERE NOT EXISTS (SELECT 1 FROM ${RT} WHERE LOWER(TRIM(role_name)) = 'coach' LIMIT 1)`,
      `INSERT INTO ${RT} (role_name) SELECT 'nutritionist' WHERE NOT EXISTS (SELECT 1 FROM ${RT} WHERE LOWER(TRIM(role_name)) = 'nutritionist' LIMIT 1)`,
    ];
    let i = 0;
    function runSeeds() {
      if (i >= seeds.length) {
        return backfillRoles();
      }
      db.query(seeds[i], [], (e) => {
        if (e) {
          console.error("ensureRoleBootstrap (seed):", e.message);
          if (typeof callback === "function") callback();
          return;
        }
        i += 1;
        runSeeds();
      });
    }

    function backfillRoles() {
      db.query(
        `UPDATE users SET role_id = (
           SELECT r.role_id FROM ${RT} r WHERE LOWER(TRIM(r.role_name)) = 'user' ORDER BY r.role_id ASC LIMIT 1
         ) WHERE role_id IS NULL`,
        [],
        (e1) => {
          if (e1) {
            console.error("ensureRoleBootstrap backfill user role_id:", e1.message);
          }
          const adminEmail = normalizedAdminEmailFromEnv();
          if (!adminEmail) {
            console.log("role seeds + users.role_id bootstrap ✅");
            if (typeof callback === "function") callback();
            return;
          }
          db.query(
            `UPDATE users SET role_id = (
               SELECT r.role_id FROM ${RT} r WHERE LOWER(TRIM(r.role_name)) = 'admin' ORDER BY r.role_id ASC LIMIT 1
             ) WHERE LOWER(TRIM(email)) = ?`,
            [adminEmail],
            (e2, result) => {
              if (e2) {
                console.error("ADMIN_EMAIL promote (role_id):", e2.message);
              } else if (result && result.affectedRows > 0) {
                console.log(`ADMIN_EMAIL → admin role_id (${adminEmail}) ✅`);
              } else {
                console.log(
                  `ADMIN_EMAIL (${adminEmail}) — no user row updated (register first or check email).`
                );
              }
              console.log("role seeds + users.role_id bootstrap ✅");
              if (typeof callback === "function") callback();
            }
          );
        }
      );
    }

    runSeeds();
  });
}

const SUPPORT_THREADS_DDL = `
CREATE TABLE IF NOT EXISTS support_threads (
  thread_id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  target_role ENUM('coach','nutritionist','admin') NOT NULL,
  subject VARCHAR(160) NULL,
  status ENUM('open','closed') NOT NULL DEFAULT 'open',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  KEY idx_support_threads_user (user_id),
  KEY idx_support_threads_target_status (target_role, status),
  KEY idx_support_threads_updated (updated_at)
)`;

const SUPPORT_MESSAGES_DDL = `
CREATE TABLE IF NOT EXISTS support_messages (
  message_id INT AUTO_INCREMENT PRIMARY KEY,
  thread_id INT NOT NULL,
  sender_user_id INT NOT NULL,
  sender_role VARCHAR(50) NOT NULL,
  body TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (thread_id) REFERENCES support_threads(thread_id) ON DELETE CASCADE,
  FOREIGN KEY (sender_user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  KEY idx_support_messages_thread (thread_id, message_id)
)`;

function ensureSupportZoomColumns(callback) {
  const alters = [
    "ALTER TABLE support_threads ADD COLUMN active_zoom_meeting_id VARCHAR(64) NULL",
    "ALTER TABLE support_threads ADD COLUMN active_zoom_join_url VARCHAR(512) NULL",
    "ALTER TABLE support_threads ADD COLUMN active_zoom_password VARCHAR(64) NULL",
    "ALTER TABLE support_threads ADD COLUMN active_zoom_host_start_url VARCHAR(512) NULL",
    "ALTER TABLE support_threads ADD COLUMN active_zoom_created_at TIMESTAMP NULL",
  ];
  let i = 0;
  const next = () => {
    if (i >= alters.length) {
      if (typeof callback === "function") callback();
      return;
    }
    db.query(alters[i], (err) => {
      if (err && err.code !== "ER_DUP_FIELDNAME") {
        console.error("ensureSupportZoomColumns:", err.message);
      }
      i += 1;
      next();
    });
  };
  next();
}

const APP_SETTINGS_DDL = `
CREATE TABLE IF NOT EXISTS app_settings (
  setting_key VARCHAR(64) PRIMARY KEY,
  setting_value TEXT NOT NULL,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
)`;

function ensureAppSettingsTable(callback) {
  db.query(APP_SETTINGS_DDL, (err) => {
    if (err) {
      console.error("Could not ensure app_settings table:", err.message);
    } else {
      console.log("app_settings table ready ✅");
    }
    if (typeof callback === "function") callback(err);
  });
}

function ensureSubscriptionColumns(callback) {
  const statements = [
    "ALTER TABLE users ADD COLUMN subscription_tier VARCHAR(16) NOT NULL DEFAULT 'free'",
    "ALTER TABLE users ADD COLUMN trial_started_at DATETIME NULL",
    "ALTER TABLE users ADD COLUMN trial_ends_at DATETIME NULL",
    "ALTER TABLE users ADD COLUMN pro_expires_at DATETIME NULL",
    "ALTER TABLE users ADD COLUMN subscription_source VARCHAR(32) NULL",
    "ALTER TABLE users ADD COLUMN stripe_customer_id VARCHAR(128) NULL",
  ];
  let index = 0;
  function runNext() {
    if (index >= statements.length) {
      console.log("users subscription columns ready ✅");
      if (typeof callback === "function") callback();
      return;
    }
    const sql = statements[index];
    index += 1;
    db.query(sql, (err) => {
      if (err && !isDuplicateColumnError(err)) {
        console.error("ensureSubscriptionColumns:", err.message);
        console.error(
          "→ Run backend/sql/subscription.sql in MySQL if this persists."
        );
      }
      runNext();
    });
  }
  runNext();
}

const COMMUNITY_POSTS_DDL = `
CREATE TABLE IF NOT EXISTS community_posts (
  post_id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  content TEXT NULL,
  image_url MEDIUMTEXT NULL,
  post_type VARCHAR(32) NOT NULL DEFAULT 'general',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  INDEX idx_community_posts_created (created_at)
)`;

const COMMUNITY_LIKES_DDL = `
CREATE TABLE IF NOT EXISTS community_likes (
  like_id INT AUTO_INCREMENT PRIMARY KEY,
  post_id INT NOT NULL,
  user_id INT NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_community_like (post_id, user_id),
  FOREIGN KEY (post_id) REFERENCES community_posts(post_id) ON DELETE CASCADE,
  FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
)`;

const COMMUNITY_COMMENTS_DDL = `
CREATE TABLE IF NOT EXISTS community_comments (
  comment_id INT AUTO_INCREMENT PRIMARY KEY,
  post_id INT NOT NULL,
  user_id INT NOT NULL,
  content TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (post_id) REFERENCES community_posts(post_id) ON DELETE CASCADE,
  FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
)`;

const USER_FOLLOWS_DDL = `
CREATE TABLE IF NOT EXISTS user_follows (
  follow_id INT AUTO_INCREMENT PRIMARY KEY,
  follower_id INT NOT NULL,
  following_id INT NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_user_follow (follower_id, following_id),
  FOREIGN KEY (follower_id) REFERENCES users(user_id) ON DELETE CASCADE,
  FOREIGN KEY (following_id) REFERENCES users(user_id) ON DELETE CASCADE
)`;

const USER_GAMIFICATION_DDL = `
CREATE TABLE IF NOT EXISTS user_gamification (
  user_id INT PRIMARY KEY,
  xp_total INT NOT NULL DEFAULT 0,
  streak_days INT NOT NULL DEFAULT 0,
  last_active_date DATE NULL,
  last_daily_xp_date DATE NULL,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
)`;

function ensureCommunityTables(callback) {
  const steps = [
    { sql: USER_GAMIFICATION_DDL, label: "user_gamification" },
    { sql: COMMUNITY_POSTS_DDL, label: "community_posts" },
    { sql: COMMUNITY_LIKES_DDL, label: "community_likes" },
    { sql: COMMUNITY_COMMENTS_DDL, label: "community_comments" },
    { sql: USER_FOLLOWS_DDL, label: "user_follows" },
  ];
  let i = 0;
  function next(err) {
    if (err) {
      if (typeof callback === "function") callback(err);
      return;
    }
    if (i >= steps.length) {
      console.log("community tables ready ✅");
      if (typeof callback === "function") callback();
      return;
    }
    const step = steps[i];
    i += 1;
    db.query(step.sql, (e) => {
      if (e) {
        console.error(`Could not ensure ${step.label}:`, e.message);
        console.error("→ Run backend/sql/community.sql in MySQL if this persists.");
        next(e);
        return;
      }
      next(null);
    });
  }
  next(null);
}

function ensureSupportTables(callback) {
  db.query(SUPPORT_THREADS_DDL, (e1) => {
    if (e1) {
      console.error("Could not ensure support_threads table:", e1.message);
      if (typeof callback === "function") callback(e1);
      return;
    }
    db.query(SUPPORT_MESSAGES_DDL, (e2) => {
      if (e2) {
        console.error("Could not ensure support_messages table:", e2.message);
        if (typeof callback === "function") callback(e2);
        return;
      }
      ensureSupportZoomColumns((e3) => {
        if (!e3) console.log("support chat tables ready ✅");
        if (typeof callback === "function") callback(e3);
      });
    });
  });
}

module.exports = db;
module.exports.ensureMealIntakeTable = ensureMealIntakeTable;
module.exports.ensureDailyStepsTable = ensureDailyStepsTable;
module.exports.ensureUserPreferenceColumns = ensureUserPreferenceColumns;
module.exports.ensureRoleBootstrap = ensureRoleBootstrap;
module.exports.ensureSupportTables = ensureSupportTables;
module.exports.ensureAppSettingsTable = ensureAppSettingsTable;
module.exports.ensureSubscriptionColumns = ensureSubscriptionColumns;

const AI_CHAT_HISTORY_DDL = `
CREATE TABLE IF NOT EXISTS ai_chat_history (
  chat_id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  message TEXT NOT NULL,
  response LONGTEXT NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
  INDEX idx_ai_chat_history_user (user_id, created_at)
)`;

function ensureAiChatHistoryTable(callback) {
  db.query(AI_CHAT_HISTORY_DDL, (err) => {
    if (err) {
      console.error("Could not ensure ai_chat_history table:", err.message);
    } else {
      console.log("ai_chat_history table ready ✅");
    }
    if (typeof callback === "function") callback(err);
  });
}

module.exports.ensureAiChatHistoryTable = ensureAiChatHistoryTable;
module.exports.ensureCommunityTables = ensureCommunityTables;