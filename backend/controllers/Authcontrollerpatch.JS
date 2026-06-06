// ─────────────────────────────────────────────────────────────
// PATCH for authController.js — register function
// 
// Find this block in your register() function (after INSERT user):
//
//   db.query(`INSERT INTO users ...`, [...], (err) => {
//     if (err) { ... }
//     res.status(201).json({ message: "Registered successfully ✅" });
//   });
//
// REPLACE the res.status(201) line with the code below:
// ─────────────────────────────────────────────────────────────

// After successful user INSERT, auto-create a 30-day trial:
db.query(
    `INSERT INTO users (name, email, password, role_id) VALUES (?, ?, ?, (...))`,
    [name, email, hashedPassword],
    (err, result) => {          // <── add "result" parameter
      if (err) {
        console.error(err);
        return res.status(500).json({ message: "Insert failed" });
      }
  
      // ── NEW: Create 30-day trial subscription ──────────────
      const newUserId = result.insertId;
      const trialEnd  = new Date();
      trialEnd.setDate(trialEnd.getDate() + 30);
  
      db.query(
        `INSERT INTO subscriptions (user_id, plan, status, trial_start, trial_end)
         VALUES (?, 'trial', 'active', NOW(), ?)`,
        [newUserId, trialEnd],
        (subErr) => {
          if (subErr) {
            // Non-fatal: trigger in DB handles this as fallback
            console.error("subscription insert:", subErr.message);
          }
          return res.status(201).json({ message: "Registered successfully ✅" });
        }
      );
      // ── END NEW ────────────────────────────────────────────
    }
  );
  
  // ─────────────────────────────────────────────────────────────
  // PATCH for authController.js — login response
  //
  // In your login() function, find the res.status(200).json({...})
  // and add subscription info:
  // ─────────────────────────────────────────────────────────────
  
  // Add this BEFORE the final res.status(200).json in login():
  const { resolveAccess } = require("./SubscriptionController");
  
  // Replace the token res.status(200).json block with:
  resolveAccess(user.user_id).then((access) => {
    res.status(200).json({
      message: "Login successful ✅",
      token,
      user: {
        id:     user.user_id,
        name:   user.name,
        email:  user.email,
        age:    user.age,
        height: user.height,
        weight: user.weight,
        gender: user.gender,
        goal:   user.goal,
        role:   apiRole,
        // ── NEW subscription fields ──
        subscription: {
          plan:      access.plan,
          isPro:     access.isPro,
          isTrial:   access.isTrial,
          isExpired: access.isExpired,
          daysLeft:  access.daysLeft,
          trialEnd:  access.sub.trial_end,
        },
      },
    });
  }).catch(() => {
    // Fallback if subscription table not ready yet
    res.status(200).json({
      message: "Login successful ✅",
      token,
      user: { id: user.user_id, name: user.name, email: user.email, role: apiRole },
    });
  });