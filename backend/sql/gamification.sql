-- XP, streak, daily login bonus (run once after base schema).
CREATE TABLE IF NOT EXISTS user_gamification (
  user_id INT PRIMARY KEY,
  xp_total INT NOT NULL DEFAULT 0,
  streak_days INT NOT NULL DEFAULT 0,
  last_active_date DATE NULL,
  last_daily_xp_date DATE NULL,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);
