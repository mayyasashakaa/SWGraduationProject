-- Optional manual setup for finessedb (backend also seeds on startup via ensureRoleBootstrap).

CREATE TABLE IF NOT EXISTS `role` (
  role_id INT AUTO_INCREMENT PRIMARY KEY,
  role_name VARCHAR(50) NOT NULL
);

INSERT INTO `role` (role_name) SELECT 'user' WHERE NOT EXISTS (SELECT 1 FROM `role` WHERE LOWER(TRIM(role_name)) = 'user' LIMIT 1);
INSERT INTO `role` (role_name) SELECT 'admin' WHERE NOT EXISTS (SELECT 1 FROM `role` WHERE LOWER(TRIM(role_name)) = 'admin' LIMIT 1);
INSERT INTO `role` (role_name) SELECT 'coach' WHERE NOT EXISTS (SELECT 1 FROM `role` WHERE LOWER(TRIM(role_name)) = 'coach' LIMIT 1);
INSERT INTO `role` (role_name) SELECT 'nutritionist' WHERE NOT EXISTS (SELECT 1 FROM `role` WHERE LOWER(TRIM(role_name)) = 'nutritionist' LIMIT 1);

UPDATE users SET role_id = (
  SELECT r.role_id FROM `role` r WHERE LOWER(TRIM(r.role_name)) = 'user' ORDER BY r.role_id ASC LIMIT 1
) WHERE role_id IS NULL;

-- Promote one email to admin:
-- UPDATE users SET role_id = (SELECT role_id FROM `role` WHERE LOWER(TRIM(role_name)) = 'admin' ORDER BY role_id ASC LIMIT 1) WHERE LOWER(TRIM(email)) = 'you@example.com';
