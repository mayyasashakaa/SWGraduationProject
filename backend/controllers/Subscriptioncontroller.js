// controllers/subscriptionController.js
// ─────────────────────────────────────────────────────────────
// Handles: get status, create checkout, webhook, cancel
// ─────────────────────────────────────────────────────────────
const util = require("util");
const db   = require("../config/db");
const Stripe = require("stripe");

const dbQuery = util.promisify(db.query).bind(db);
const stripe  = Stripe(process.env.STRIPE_SECRET_KEY);

// ── PRO FEATURES LIST (used by middleware + frontend) ─────────
const PRO_FEATURES = [
  "ai_chat_unlimited",
  "video_call",
  "advanced_analytics",
  "custom_meal_plan",
  // add more here anytime
];

// ═══════════════════════════════════════════════════════════════
// HELPER — get or create a subscription row for a user
// ═══════════════════════════════════════════════════════════════
async function ensureSubscription(userId) {
  const rows = await dbQuery(
    "SELECT * FROM subscriptions WHERE user_id = ? LIMIT 1",
    [userId]
  );
  if (rows && rows[0]) return rows[0];

  // Create a fresh 30-day trial
  const trialEnd = new Date();
  trialEnd.setDate(trialEnd.getDate() + 30);

  await dbQuery(
    `INSERT INTO subscriptions (user_id, plan, status, trial_start, trial_end)
     VALUES (?, 'trial', 'active', NOW(), ?)`,
    [userId, trialEnd]
  );
  const fresh = await dbQuery(
    "SELECT * FROM subscriptions WHERE user_id = ? LIMIT 1",
    [userId]
  );
  return fresh[0];
}

// ═══════════════════════════════════════════════════════════════
// HELPER — check if user has active pro OR active trial
// returns: { isPro, isTrial, isExpired, plan, daysLeft }
// ═══════════════════════════════════════════════════════════════
async function resolveAccess(userId) {
  const sub = await ensureSubscription(userId);
  const now = new Date();

  // ── Active Pro ──────────────────────────────────────────────
  if (
    sub.plan === "pro" &&
    sub.status === "active" &&
    (sub.pro_end === null || new Date(sub.pro_end) > now)
  ) {
    return { isPro: true, isTrial: false, isExpired: false, plan: "pro", daysLeft: null, sub };
  }

  // ── Active Trial ────────────────────────────────────────────
  const trialEnd = new Date(sub.trial_end);
  if (trialEnd > now && sub.status === "active") {
    const daysLeft = Math.ceil((trialEnd - now) / (1000 * 60 * 60 * 24));
    return { isPro: false, isTrial: true, isExpired: false, plan: "trial", daysLeft, sub };
  }

  // ── Expired ─────────────────────────────────────────────────
  // Mark as expired in DB if not already
  if (sub.status === "active") {
    await dbQuery(
      "UPDATE subscriptions SET status = 'expired' WHERE user_id = ?",
      [userId]
    );
  }
  return { isPro: false, isTrial: false, isExpired: true, plan: "free", daysLeft: 0, sub };
}

// ═══════════════════════════════════════════════════════════════
// GET /api/subscription/status
// Returns the current user's subscription status
// ═══════════════════════════════════════════════════════════════
exports.getStatus = async (req, res) => {
  try {
    const access = await resolveAccess(req.userId);
    return res.status(200).json({
      plan: access.plan,
      isPro: access.isPro,
      isTrial: access.isTrial,
      isExpired: access.isExpired,
      daysLeft: access.daysLeft,
      trialEnd: access.sub.trial_end,
      proEnd: access.sub.pro_end,
      proFeatures: PRO_FEATURES,
    });
  } catch (err) {
    console.error("getStatus:", err);
    return res.status(500).json({ message: "Server error" });
  }
};

/*exports.getStatus = async (req, res) => {
  return res.status(200).json({
    plan: "free",
    isPro: false,
    isTrial: false,
    isExpired: true,
    daysLeft: 0,
    proFeatures: [],
  });
};
*/
// ═══════════════════════════════════════════════════════════════
// POST /api/subscription/create-checkout
// Creates a Stripe Checkout session → returns URL to redirect to
// Body: { priceId } — your Stripe monthly price ID
// ═══════════════════════════════════════════════════════════════
exports.createCheckout = async (req, res) => {
  try {
    const userId = req.userId;
    const { priceId } = req.body;

    if (!priceId) {
      return res.status(400).json({ message: "priceId is required" });
    }

    // Get or create Stripe customer
    const sub = await ensureSubscription(userId);
    const userRows = await dbQuery(
      "SELECT name, email FROM users WHERE user_id = ?",
      [userId]
    );
    const user = userRows[0];

    let customerId = sub.stripe_customer_id;
    if (!customerId) {
      const customer = await stripe.customers.create({
        email: user.email,
        name: user.name,
        metadata: { userId: String(userId) },
      });
      customerId = customer.id;
      await dbQuery(
        "UPDATE subscriptions SET stripe_customer_id = ? WHERE user_id = ?",
        [customerId, userId]
      );
    }

    // Create Checkout session
    const session = await stripe.checkout.sessions.create({
      customer: customerId,
      mode: "subscription",
      line_items: [{ price: priceId, quantity: 1 }],
      success_url: `${process.env.APP_URL}/subscription/success?session_id={CHECKOUT_SESSION_ID}`,
      cancel_url:  `${process.env.APP_URL}/subscription/cancel`,
      metadata: { userId: String(userId) },
      subscription_data: {
    metadata: { userId: String(userId) }, 
  },
    });

    return res.status(200).json({ url: session.url, sessionId: session.id });
  } catch (err) {
    console.error("createCheckout:", err);
    return res.status(500).json({ message: "Failed to create checkout session" });
  }
};

// ═══════════════════════════════════════════════════════════════
// POST /api/subscription/webhook
// Stripe webhook — MUST be raw body (see routes setup below)
// ═══════════════════════════════════════════════════════════════
exports.webhook = async (req, res) => {
  const sig = req.headers["stripe-signature"];
  let event;

  try {
    event = stripe.webhooks.constructEvent(
      req.body,                            // raw Buffer
      sig,
      process.env.STRIPE_WEBHOOK_SECRET
    );
  } catch (err) {
    console.error("Webhook signature error:", err.message);
    return res.status(400).send(`Webhook Error: ${err.message}`);
  }

  try {
   switch (event.type) {
    
case "invoice.payment_succeeded": {
  const invoice = event.data.object;
  const stripeSubId = invoice.subscription;
  if (!stripeSubId) break;

  // جيبي الـ customer من Stripe بالـ email
  const customer = await stripe.customers.retrieve(invoice.customer);
  const email = customer.email;

  // دوري على اليوزر بالـ email
  const userRows = await dbQuery(
    `SELECT s.user_id FROM subscriptions s 
     JOIN users u ON u.user_id = s.user_id 
     WHERE LOWER(u.email) = LOWER(?) LIMIT 1`,
    [email]
  );

  if (!userRows || !userRows[0]) {
    console.log("❌ User not found for email:", email);
    break;
  }

  const uid = userRows[0].user_id;
  const stripeSub = await stripe.subscriptions.retrieve(stripeSubId);
  const proEnd = new Date(stripeSub.current_period_end * 1000);

  await dbQuery(
    `UPDATE subscriptions 
     SET plan = 'pro', status = 'active',
         stripe_customer_id = ?,
         stripe_subscription_id = ?, 
         pro_start = COALESCE(pro_start, NOW()), 
         pro_end = ?
     WHERE user_id = ?`,
    [invoice.customer, stripeSubId, proEnd, uid]
  );
  console.log(`✅ Pro activated for user ${uid} until ${proEnd}`);
  break;
}

  case "customer.subscription.deleted": {
    const stripeSub = event.data.object;
    await dbQuery(
      `UPDATE subscriptions SET plan = 'trial', status = 'cancelled', pro_end = NOW()
       WHERE stripe_subscription_id = ?`,
      [stripeSub.id]
    );
    console.log(`❌ Subscription cancelled: ${stripeSub.id}`);
    break;
  }

  case "customer.subscription.updated": {
    const stripeSub = event.data.object;
    const proEnd = new Date(stripeSub.current_period_end * 1000);
    if (stripeSub.status === "active") {
      await dbQuery(
        `UPDATE subscriptions SET pro_end = ?, status = 'active'
         WHERE stripe_subscription_id = ?`,
        [proEnd, stripeSub.id]
      );
    }
    break;
  }

  default:
    break;
}
  } catch (err) {
    console.error("Webhook handler error:", err);
  }

  return res.status(200).json({ received: true });
};

// ═══════════════════════════════════════════════════════════════
// POST /api/subscription/cancel
// User cancels their pro subscription
// ═══════════════════════════════════════════════════════════════
exports.verifyPayment = async (req, res) => {
  try {
    const { session_id } = req.query;
    if (!session_id) return res.status(400).json({ message: "session_id required" });

    const session = await stripe.checkout.sessions.retrieve(session_id);
    
    if (session.payment_status === "paid") {
      const userId = req.userId;
      const subId = session.subscription;
      const stripeSub = await stripe.subscriptions.retrieve(subId);
      const proEnd = new Date(stripeSub.current_period_end * 1000);

      await dbQuery(
        `UPDATE subscriptions SET plan = 'pro', status = 'active',
         stripe_customer_id = ?, stripe_subscription_id = ?,
         pro_start = COALESCE(pro_start, NOW()), pro_end = ?
         WHERE user_id = ?`,
        [session.customer, subId, proEnd, userId]
      );
      return res.status(200).json({ success: true, plan: "pro" });
    }
    return res.status(200).json({ success: false });
  } catch (err) {
    console.error("verifyPayment:", err);
    return res.status(500).json({ message: "Server error" });
  }
};

exports.cancelSubscription = async (req, res) => {
  try {
    const sub = await ensureSubscription(req.userId);
    if (!sub.stripe_subscription_id) {
      return res.status(400).json({ message: "No active subscription to cancel" });
    }

    // Cancel at period end (user keeps Pro until billing cycle ends)
    await stripe.subscriptions.update(sub.stripe_subscription_id, {
      cancel_at_period_end: true,
    });

    return res.status(200).json({ message: "Subscription will cancel at period end" });
  } catch (err) {
    console.error("cancelSubscription:", err);
    return res.status(500).json({ message: "Failed to cancel subscription" });
  }
};

// ═══════════════════════════════════════════════════════════════
// MIDDLEWARE — requirePro
// Use on any route that needs Pro access
// Usage: router.post("/sendAIMessage", verifyToken, requirePro, handler)
// ═══════════════════════════════════════════════════════════════
exports.requirePro = async (req, res, next) => {
  try {
    const access = await resolveAccess(req.userId);
    if (access.isPro || access.isTrial) return next();

    return res.status(403).json({
      message: "Pro subscription required",
      code: "PRO_REQUIRED",
      upgradeUrl: `${process.env.APP_URL}/subscription/upgrade`,
    });
  } catch (err) {
    console.error("requirePro:", err);
    return res.status(500).json({ message: "Server error" });
  }
};

// Export resolveAccess so other controllers can use it
exports.resolveAccess = resolveAccess;
