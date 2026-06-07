const express = require("express");
const router = express.Router();

const authController = require("../controllers/authController");
const subscriptionController = require("../controllers/SubscriptionController");
const supportController = require("../controllers/supportController");
const verifyToken = require("../middleware/verifyToken");
const requirePro = require("../middleware/requirePro");

const notificationController = require("../controllers/notificationController");
// Register
router.post("/register", authController.register);

// Login
router.post("/login", authController.login);
router.post("/google-login", authController.googleLogin);  

// Forgot password – send code to email
router.post("/request-password-reset", authController.requestPasswordReset);

// Reset password – verify code + set new password
router.post("/reset-password", authController.resetPassword);

router.post("/updateInfo", verifyToken, authController.updateInfo);

router.get("/getUserData", verifyToken, authController.getUserData);

router.get(
  "/subscription/status",
  verifyToken,
  subscriptionController.getStatus
);
router.post(
  "/subscription/subscribe",
  verifyToken,
  subscriptionController.subscribe
);
router.post(
  "/subscription/checkout",
  verifyToken,
  subscriptionController.createCheckout
);
router.get(
  "/subscription/verify",
  verifyToken,
  subscriptionController.verifyCheckout
);
router.post(
  "/subscription/expire/:userId",
  verifyToken,
  subscriptionController.expireUserSubscription
);
router.post("/profileImage", verifyToken, authController.updateProfileImage);
router.get("/getMealsToday", verifyToken, authController.getMealsToday);
router.get("/getExercisesToday", verifyToken, authController.getExercisesToday);
router.get("/getProgress", verifyToken, authController.getProgress);
router.post("/logWeight", verifyToken, authController.logWeightEntry);
router.post("/weightTarget", verifyToken, authController.setWeightTarget);
router.get("/getWaterToday", verifyToken, authController.getWaterToday);
router.post("/addWater", verifyToken, authController.addWater);
router.get("/steps", verifyToken, authController.getStepsForDate);
router.post("/steps", verifyToken, authController.setDailySteps);
router.post("/logMealIntake", verifyToken, authController.logMealIntake);
router.post(
  "/logWorkoutSession",
  verifyToken,
  authController.logWorkoutSession
);
router.post(
  "/workout/generate",
  verifyToken,
  requirePro,
  authController.generateMyWorkout
);
router.delete("/mealIntake/:id", verifyToken, authController.deleteMealIntake);
router.post(
  "/sendAIMessage",
  verifyToken,
  requirePro,
  authController.sendAIMessage
);

router.get("/notifications", verifyToken, notificationController.getNotifications);
router.patch(
  "/notifications/:id/read",
  verifyToken,
  notificationController.markNotificationRead
);
router.post(
  "/notifications/read-all",
  verifyToken,
  notificationController.markAllNotificationsRead
);
// Dashboard (home data)
router.get("/dashboard", verifyToken, authController.getDashboard);

router.get(
  "/weeklyWorkoutPlan",
  verifyToken,
  authController.getWeeklyWorkoutPlan
);
router.get("/exercise/:id", verifyToken, authController.getExerciseById);
router.get("/challenges", verifyToken, authController.getChallengesData);
router.post("/joinChallenge", verifyToken, authController.joinChallenge);
router.post("/leaveChallenge", verifyToken, authController.leaveChallenge);
router.post("/challengeCheckIn", verifyToken, authController.checkInChallenge);
router.post("/updateName", verifyToken, authController.updateName);

// User support chat (user -> coach / nutritionist / admin)
router.get("/support/threads", verifyToken, supportController.listUserThreads);
router.post("/support/threads", verifyToken, supportController.createUserThread);
router.get(
  "/support/threads/:id/messages",
  verifyToken,
  supportController.listUserThreadMessages
);
router.post(
  "/support/threads/:id/messages",
  verifyToken,
  supportController.sendUserThreadMessage
);
router.get(
  "/support/notifications",
  verifyToken,
  supportController.getMySupportNotifications
);

router.get("/ai-chat/history", verifyToken, authController.getAiChatHistory);
router.delete("/ai-chat/history", verifyToken, authController.clearAiChatHistory);
router.get(
  "/ai-coach/weekly-insight",
  verifyToken,
  authController.getAiCoachWeeklyInsight
);
router.post(
  "/support/threads/:id/video-call",
  verifyToken,
  requirePro,
  supportController.createUserThreadVideoCall
);
router.post("/analyzeFood", verifyToken, authController.analyzeFood);
module.exports = router;