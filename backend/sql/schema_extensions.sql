-- Extensions used by the Finesse backend (goal-based meals/workouts + calorie log).
-- Run against your database after the base schema exists.

CREATE TABLE IF NOT EXISTS user_calories (
    id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT,
    bmr FLOAT,
    tdee FLOAT,
    daily_calories INT,
    protein FLOAT,
    carbs FLOAT,
    fats FLOAT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS food_categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(50)
);

-- Safe re-run: skip if columns already exist (run manually if needed).
-- ALTER TABLE exercises ADD COLUMN goal_type ENUM('lose_weight','gain_weight','maintain') NULL;
-- ALTER TABLE meals ADD COLUMN goal_type ENUM('lose_weight','gain_weight','maintain') NULL;
-- ALTER TABLE meals ADD COLUMN category_id INT NULL,
--   ADD CONSTRAINT fk_meals_category FOREIGN KEY (category_id) REFERENCES food_categories(category_id);

-- Logged foods (drives dashboard "calories consumed")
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
);

-- Completed workout minutes per day (sums toward dashboard workout goal)
CREATE TABLE IF NOT EXISTS workout_log (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    record_date DATE NOT NULL,
    minutes INT NOT NULL,
    note VARCHAR(255) NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
);

-- Goal weight (kg). Run once: ALTER TABLE users ADD COLUMN target_weight DECIMAL(6,2) NULL;

-- Profile photo (data URL, e.g. data:image/jpeg;base64,...). Run once if missing:
-- ALTER TABLE users ADD COLUMN profile_image MEDIUMTEXT NULL;

-- Goal pace, target date, steps goal + daily_steps table — see user_preferences_steps.sql

-- Optional: per-day plan overrides (only if your API expects them). Not required by getWeeklyWorkoutPlan.
-- ALTER TABLE workout_plan_details ADD COLUMN sets INT NULL, ADD COLUMN reps INT NULL;

-- Challenges (if not in base schema)
CREATE TABLE IF NOT EXISTS challenges (
    challenge_id INT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(120) NOT NULL,
    description TEXT,
    duration_days INT NOT NULL DEFAULT 30
);

CREATE TABLE IF NOT EXISTS user_challenges (
    user_challenge_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    challenge_id INT NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'active',
    progress_percentage INT NOT NULL DEFAULT 0,
    FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (challenge_id) REFERENCES challenges(challenge_id) ON DELETE CASCADE,
    UNIQUE KEY uq_user_challenge (user_id, challenge_id)
);

-- Sample rows (safe re-run: skip duplicates by title if you prefer manual inserts)
INSERT IGNORE INTO challenges (challenge_id, title, description, duration_days) VALUES
(1, '30 Day Fitness Challenge', 'Stay consistent with workouts and daily movement for 30 days.', 30),
(2, 'Drink Water Challenge', 'Hit your hydration goal every day for two weeks.', 14);