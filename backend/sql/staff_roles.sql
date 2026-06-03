-- Staff roles: coach + nutritionist (idempotent; same seeds as db.js ensureRoleBootstrap).
-- If users.role_id FK points to table `roles` (plural), set in backend .env: DB_ROLE_TABLE=roles
-- Each user has ONE role_id → pick coach OR nutritionist OR admin OR user per account.

INSERT INTO `role` (role_name) SELECT 'coach' WHERE NOT EXISTS (SELECT 1 FROM `role` WHERE LOWER(TRIM(role_name)) = 'coach' LIMIT 1);
INSERT INTO `role` (role_name) SELECT 'nutritionist' WHERE NOT EXISTS (SELECT 1 FROM `role` WHERE LOWER(TRIM(role_name)) = 'nutritionist' LIMIT 1);

-- Promote an existing login to coach (replace email):
-- UPDATE users SET role_id = (SELECT role_id FROM `role` WHERE LOWER(TRIM(role_name)) = 'coach' ORDER BY role_id ASC LIMIT 1)
-- WHERE LOWER(TRIM(email)) = 'coach@example.com';

-- Promote to nutritionist:
-- UPDATE users SET role_id = (SELECT role_id FROM `role` WHERE LOWER(TRIM(role_name)) = 'nutritionist' ORDER BY role_id ASC LIMIT 1)
-- WHERE LOWER(TRIM(email)) = 'nutritionist@example.com';

-- ---------------------------------------------------------------------------
-- Optional provenance (run only if you want “who created this row” in DB):
-- ---------------------------------------------------------------------------
-- ALTER TABLE exercises
--   ADD COLUMN created_by_user_id INT NULL,
--   ADD CONSTRAINT fk_exercises_created_by FOREIGN KEY (created_by_user_id) REFERENCES users(user_id) ON DELETE SET NULL;
--
-- ALTER TABLE meals
--   ADD COLUMN created_by_user_id INT NULL,
--   ADD CONSTRAINT fk_meals_created_by FOREIGN KEY (created_by_user_id) REFERENCES users(user_id) ON DELETE SET NULL;
--
-- ALTER TABLE workout_plans
--   ADD COLUMN created_by_user_id INT NULL,
--   ADD CONSTRAINT fk_wp_created_by FOREIGN KEY (created_by_user_id) REFERENCES users(user_id) ON DELETE SET NULL;
--
-- ALTER TABLE meal_plans
--   ADD COLUMN created_by_user_id INT NULL,
--   ADD CONSTRAINT fk_mp_created_by FOREIGN KEY (created_by_user_id) REFERENCES users(user_id) ON DELETE SET NULL;
--
-- App APIs for meal_plans / workout_plans authoring by staff can set created_by_user_id later.