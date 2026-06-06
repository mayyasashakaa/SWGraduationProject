const Stripe = require("stripe");
const subscriptionService = require("./subscriptionService");

let _stripe = null;

function getStripe() {
  const key = process.env.STRIPE_SECRET_KEY?.trim();
  if (!key) return null;
  if (!_stripe) _stripe = new Stripe(key);
  return _stripe;
}

function isStripeConfigured() {
  return Boolean(process.env.STRIPE_SECRET_KEY?.trim());
}

function frontendBaseUrl() {
  return (
    process.env.FRONTEND_URL?.trim() ||
    process.env.APP_FRONTEND_URL?.trim() ||
    "http://localhost:3000"
  ).replace(/\/$/, "");
}

function currencyCode(settings) {
  return (settings.pro_currency || "USD").toString().toLowerCase();
}

function monthlyCents(settings) {
  const price = parseFloat(settings.pro_price_monthly || "9.99");
  if (!Number.isFinite(price) || price <= 0) return 999;
  return Math.round(price * 100);
}

async function createCheckoutSession({ userId, email, name, months, settings }) {
  const stripe = getStripe();
  if (!stripe) {
    throw new Error("Stripe is not configured");
  }

  const m = Math.min(Math.max(parseInt(months, 10) || 1, 1), 12);
  const currency = currencyCode(settings);
  const unitAmount = monthlyCents(settings) * m;
  const frontend = frontendBaseUrl();

  const priceId = process.env.STRIPE_PRICE_ID?.trim();
  const lineItems = priceId
    ? [{ price: priceId, quantity: m }]
    : [
        {
          price_data: {
            currency,
            unit_amount: unitAmount,
            product_data: {
              name: "Finesse Pro",
              description: `اشتراك Pro لمدة ${m} شهر`,
            },
          },
          quantity: 1,
        },
      ];

  const session = await stripe.checkout.sessions.create({
    mode: "payment",
    payment_method_types: ["card"],
    customer_email: email || undefined,
    client_reference_id: String(userId),
    metadata: {
      userId: String(userId),
      months: String(m),
      plan: "pro",
    },
    line_items: lineItems,
    success_url: `${frontend}/?subscription=success&session_id={CHECKOUT_SESSION_ID}`,
    cancel_url: `${frontend}/?subscription=cancel`,
    locale: "auto",
    billing_address_collection: "auto",
  });

  return session;
}

async function retrieveCheckoutSession(sessionId) {
  const stripe = getStripe();
  if (!stripe) throw new Error("Stripe is not configured");
  return stripe.checkout.sessions.retrieve(sessionId, {
    expand: ["payment_intent"],
  });
}

async function fulfillCheckoutSession(session) {
  if (!session || session.payment_status !== "paid") {
    return { fulfilled: false, reason: "not_paid" };
  }

  const userId = parseInt(
    session.metadata?.userId || session.client_reference_id,
    10
  );
  if (!userId) return { fulfilled: false, reason: "no_user" };

  const months = Math.min(
    Math.max(parseInt(session.metadata?.months || "1", 10) || 1, 1),
    12
  );

  const data = await subscriptionService.activatePaidSubscription(userId, months);

  if (session.customer) {
    try {
      const util = require("util");
      const db = require("../config/db");
      const dbQuery = util.promisify(db.query).bind(db);
      await dbQuery(
        "UPDATE users SET stripe_customer_id = ? WHERE user_id = ?",
        [String(session.customer), userId]
      );
    } catch (e) {
      console.warn("stripe_customer_id update:", e.message || e);
    }
  }

  return { fulfilled: true, userId, months, subscription: data?.subscription };
}

function constructWebhookEvent(rawBody, signature) {
  const stripe = getStripe();
  const secret = process.env.STRIPE_WEBHOOK_SECRET?.trim();
  if (!stripe || !secret) {
    throw new Error("Stripe webhook not configured");
  }
  return stripe.webhooks.constructEvent(rawBody, signature, secret);
}

module.exports = {
  getStripe,
  isStripeConfigured,
  frontendBaseUrl,
  createCheckoutSession,
  retrieveCheckoutSession,
  fulfillCheckoutSession,
  constructWebhookEvent,
};