const path = require("path");
const express = require("express");
// Always load backend/.env (not cwd — fixes missing GROQ_* when run from another folder)
require("dotenv").config({ path: path.join(__dirname, ".env") });
const cors = require("cors");

const db = require('./config/db');
const subscriptionController = require('./controllers/SubscriptionController');

const app = express();
app.use(cors());

// Stripe webhook must receive raw body (before express.json())
app.post(
  '/api/webhooks/stripe',
  express.raw({ type: 'application/json' }),
  subscriptionController.stripeWebhook
);

app.use(express.json({ limit: '50mb' }));
app.use((req, res, next) => { req.db = db; next(); });

const authRoutes = require('./routes/authRoutes');
const adminRoutes = require('./routes/adminRoutes');
app.use('/api/auth', authRoutes);
app.use('/api/admin', adminRoutes);

app.get('/', (req, res) => {
  res.send('Backend is running 🚀');
});

const watchRoutes = require('./routes/watchRoutes');
app.use('/api', watchRoutes);

const communityRoutes = require('./routes/communityRoutes');
app.use('/api/community', communityRoutes);

const PORT = process.env.PORT || 5000;

function printAiCoachLine() {
  const hasGroq = Boolean(process.env.GROQ_API_KEY?.trim());
  const model =
    process.env.GROQ_MODEL?.trim() || "llama-3.1-8b-instant";
  const aiMsg = hasGroq
    ? `Groq enabled (model: ${model})`
    : "NO GROQ_API_KEY — add it in backend/.env (https://console.groq.com)";
  console.log(`AI Coach: ${aiMsg}`);
}

db.ensureMealIntakeTable(() => {
  db.ensureDailyStepsTable(() => {
    db.ensureUserPreferenceColumns(() => {
      db.ensureRoleBootstrap(() => {
        db.ensureSupportTables(() => {
          db.ensureAppSettingsTable(() => {
            db.ensureSubscriptionColumns(() => {
              db.ensureAiChatHistoryTable(() => {
                db.ensureCommunityTables(() => {
            app.listen(PORT, "0.0.0.0", () => {
              console.log(`Server running on port ${PORT}`);
              printAiCoachLine();
            });
                });
              });
            });
          });
        });
      });
    });
  });
});