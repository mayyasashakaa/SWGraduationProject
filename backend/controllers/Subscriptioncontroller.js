const subscriptionService = require("../services/subscriptionService");
const stripeService = require("../services/stripeService");
const util = require("util");
const db = require("../config/db");

const dbQuery = util.promisify(db.query).bind(db);

async function loadUserEmail(userId) {
  const rows = await dbQuery(
    "SELECT user_id, email, name FROM users WHERE user_id = ?",
    [userId]
  );
  return rows && rows[0] ? rows[0] : null;
}

exports.getStatus = async (req, res) => {
  try {
    const data = await subscriptionService.buildSubscriptionResponse(req.userId);
    if (!data) return res.status(404).json({ message: "User not found" });
    const stripeEnabled = stripeService.isStripeConfigured();
    return res.status(200).json({
      subscription: data.subscription,
      settings: {
        trial_days: data.settings.trial_days,
        pro_price_monthly: data.settings.pro_price_monthly,
        pro_currency: data.settings.pro_currency,
        payment_instructions: data.settings.payment_instructions,
        pro_features_label: data.settings.pro_features_label,
        payment_demo_enabled: data.settings.payment_demo_enabled,
        stripe_enabled: stripeEnabled ? "true" : "false",
      },
    });
  } catch (err) {
    console.error("getSubscriptionStatus:", err.message || err);
    return res.status(500).json({ message: "Server error" });
  }
};

exports.createCheckout = async (req, res) => {
  try {
    if (!stripeService.isStripeConfigured()) {
      return res.status(503).json({
        message: "Stripe غير مفعّل. أضف STRIPE_SECRET_KEY في backend/.env",
        code: "STRIPE_NOT_CONFIGURED",
      });
    }

    const settings = await subscriptionService.getSettings();
    const user = await loadUserEmail(req.userId);
    if (!user) return res.status(404).json({ message: "User not found" });

    const months = Math.min(
      Math.max(parseInt(req.body?.months, 10) || 1, 1),
      12
    );

    const session = await stripeService.createCheckoutSession({
      userId: req.userId,
      email: user.email,
      name: user.name,
      months,
      settings,
    });

    return res.status(200).json({
      checkoutUrl: session.url,
      sessionId: session.id,
      months,
      amount: (
        parseFloat(settings.pro_price_monthly || "9.99") * months
      ).toFixed(2),
      currency: settings.pro_currency || "USD",
    });
  } catch (err) {
    console.error("createCheckout:", err.message || err);
    return res.status(500).json({
      message: err.message || "Could not start checkout",
    });
  }
};

exports.verifyCheckout = async (req, res) => {
  try {
    const sessionId = String(req.query.session_id || req.body?.session_id || "").trim();
    if (!sessionId) {
      return res.status(400).json({ message: "session_id is required" });
    }
    if (!stripeService.isStripeConfigured()) {
      return res.status(503).json({ message: "Stripe not configured" });
    }

    const session = await stripeService.retrieveCheckoutSession(sessionId);
    const sessionUserId = parseInt(
      session.metadata?.userId || session.client_reference_id,
      10
    );
    if (sessionUserId !== req.userId) {
      return res.status(403).json({ message: "Session does not belong to this user" });
    }

    const result = await stripeService.fulfillCheckoutSession(session);
    const data = await subscriptionService.buildSubscriptionResponse(req.userId);

    return res.status(200).json({
      message: result.fulfilled
        ? "Payment confirmed — Pro is active"
        : "Payment pending or already processed",
      fulfilled: result.fulfilled,
      subscription: data?.subscription,
    });
  } catch (err) {
    console.error("verifyCheckout:", err.message || err);
    return res.status(500).json({ message: "Could not verify payment" });
  }
};

exports.stripeWebhook = async (req, res) => {
  const signature = req.headers["stripe-signature"];
  try {
    const event = stripeService.constructWebhookEvent(req.body, signature);

    if (event.type === "checkout.session.completed") {
      const session = event.data.object;
      await stripeService.fulfillCheckoutSession(session);
    }

    return res.status(200).json({ received: true });
  } catch (err) {
    console.error("stripeWebhook:", err.message || err);
    return res.status(400).json({ message: `Webhook Error: ${err.message}` });
  }
};

exports.subscribe = async (req, res) => {
  try {
    if (stripeService.isStripeConfigured()) {
      return res.status(400).json({
        message: "Use Stripe checkout for payment",
        code: "USE_STRIPE_CHECKOUT",
      });
    }

    const settings = await subscriptionService.getSettings();
    const demo =
      String(settings.payment_demo_enabled || "").toLowerCase() === "true" ||
      process.env.PAYMENT_DEMO_ENABLED === "true";

    if (!demo) {
      return res.status(402).json({
        message: "Online payment is not configured yet.",
        code: "PAYMENT_NOT_CONFIGURED",
        payment_instructions: settings.payment_instructions,
        price_monthly: settings.pro_price_monthly,
        currency: settings.pro_currency,
      });
    }

    const months = Math.min(Math.max(parseInt(req.body?.months, 10) || 1, 1), 12);
    const data = await subscriptionService.activatePaidSubscription(
      req.userId,
      months
    );
    return res.status(200).json({
      message: `Pro activated for ${months} month(s) (demo mode)`,
      subscription: data.subscription,
    });
  } catch (err) {
    console.error("subscribe:", err.message || err);
    return res.status(500).json({ message: "Server error" });
  }
};

exports.expireUserSubscription = async (req, res) => {
  try {
    const userId = parseInt(req.body?.user_id || req.params?.userId, 10);
    if (!userId || userId <= 0) {
      return res.status(400).json({ 
        message: "user_id is required and must be positive" 
      });
    }

    const data = await subscriptionService.expireSubscriptionForUser(userId);
    if (!data) {
      return res.status(404).json({ message: "User not found" });
    }

    return res.status(200).json({
      message: "User subscription expired successfully",
      subscription: data.subscription,
    });
  } catch (err) {
    console.error("expireUserSubscription:", err.message || err);
    return res.status(500).json({ message: "Server error" });
  }
};