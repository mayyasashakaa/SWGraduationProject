-- Run once in MySQL (e.g. USE finessedb; then paste):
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