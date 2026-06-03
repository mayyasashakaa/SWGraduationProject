-- User <-> staff support chat (coach / nutritionist / admin)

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
);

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
);