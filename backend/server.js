const path = require("path");
const express = require("express");
require("dotenv").config({ path: path.join(__dirname, ".env") });
const cors = require("cors");

const db = require('./config/db');

const app = express();

app.use(cors());

// ✅ Webhook فقط — قبل express.json (يحتاج raw body)
app.post(
  '/api/subscription/webhook',
  express.raw({ type: 'application/json' }),
  require('./controllers/subscriptionController').webhook
);

app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ limit: '10mb', extended: true }));

app.use((req, res, next) => { req.db = db; next(); });

// ✅ باقي الـ subscription routes (status, create-checkout, verify, cancel)
const subscriptionRoutes = require('./routes/subscriptionRoutes');
app.use('/api/subscription', subscriptionRoutes);

const authRoutes = require('./routes/authRoutes');
const adminRoutes = require('./routes/adminRoutes');
const communityRoutes = require('./routes/communityRoutes');
app.use('/api/auth', authRoutes);
app.use('/api/admin', adminRoutes);
app.use('/api/community', communityRoutes);

app.get('/', (req, res) => {
  res.send('Backend is running 🚀');
});

const watchRoutes = require('./routes/watchRoutes');
app.use('/api', watchRoutes);

const PORT = process.env.PORT || 5000;

function printAiCoachLine() {
  const hasGroq = Boolean(process.env.GROQ_API_KEY?.trim());
  const model = process.env.GROQ_MODEL?.trim() || "llama-3.1-8b-instant";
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
          db.ensureAiChatHistoryTable(() => {
            db.ensureSubscriptionsTable(() => {
              db.ensureCommunityTables(() => {
                require("./services/notificationService").ensureUserNotificationsTable(
                  () => {
                app.listen(PORT, "0.0.0.0", () => {
                  console.log(`Server running on port ${PORT}`);
                  printAiCoachLine();
                });
                  }
                );
              });
            });
          });
        });
      });
    });
  });
});