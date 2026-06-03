// routes/subscriptionRoutes.js
// ─────────────────────────────────────────────────────────────
// IMPORTANT: Add this file to your main app.js / server.js
//
// In server.js / app.js, BEFORE express.json(), add:
//
//   const subscriptionRoutes = require("./routes/subscriptionRoutes");
//   app.use("/api/subscription", subscriptionRoutes);
//
// The webhook route MUST receive raw body (not parsed JSON),
// so we handle it here before express.json() is applied.
// ─────────────────────────────────────────────────────────────

const express = require("express");
const router  = express.Router();

const verifyToken    = require("../middleware/verifyToken");
const subController  = require("../controllers/subscriptionController");

// ── Stripe Webhook (raw body — no auth token needed) ──────────
// Stripe sends events here after payment

// ── Authenticated routes ───────────────────────────────────────
router.get("/status",          verifyToken, subController.getStatus);
router.post("/create-checkout", verifyToken, subController.createCheckout);
router.post("/cancel",         verifyToken, subController.cancelSubscription);
router.get("/verify-payment", verifyToken, subController.verifyPayment);
module.exports = router;

// ─────────────────────────────────────────────────────────────
// HOW TO PROTECT A ROUTE WITH PRO:
//
// In authRoutes.js, import requirePro:
//   const { requirePro } = require("../controllers/subscriptionController");
//
// Then add it as middleware:
//   router.post("/sendAIMessage", verifyToken, requirePro, authController.sendAIMessage);
//   router.post("/support/threads/:id/video-call", verifyToken, requirePro, supportController.createUserThreadVideoCall);
// ─────────────────────────────────────────────────────────────
