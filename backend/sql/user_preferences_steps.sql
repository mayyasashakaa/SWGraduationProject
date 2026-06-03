-- Run once against your Finesse DB (after base `users` exists).
-- Adds goal pace, optional target date, steps goal, and daily_steps log.

ALTER TABLE users ADD COLUMN goal_pace VARCHAR(16) NOT NULL DEFAULT 'moderate';
ALTER TABLE users ADD COLUMN goal_target_date DATE NULL;
ALTER TABLE users ADD COLUMN daily_steps_goal INT UNSIGNED NOT NULL DEFAULT 8000;

-- target_weight may already exist from earlier schema; skip if error "Duplicate column"
-- ALTER TABLE users ADD COLUMN target_weight DECIMAL(6,2) NULL;

CREATE TABLE IF NOT EXISTS daily_steps (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  record_date DATE NOT NULL,
  steps INT UNSIGNED NOT NULL DEFAULT 0,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uq_daily_steps_user_date (user_id, record_date),
  FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);