const express = require("express");
const router = express.Router();

const verifyToken = require("../middleware/verifyToken");
const requireAdmin = require("../middleware/requireAdmin");
const requireApiRoles = require("../middleware/requireApiRoles");
const adminController = require("../controllers/adminController");
const supportController = require("../controllers/supportController");

const STAFF = ["admin", "coach", "nutritionist"];
const COACH_STAFF = ["admin", "coach"];
const NUTRITION_STAFF = ["admin", "nutritionist"];

router.get(
  "/stats",
  verifyToken,
  requireApiRoles(STAFF),
  adminController.getStats
);

router.get(
  "/catalog/meals",
  verifyToken,
  requireApiRoles(NUTRITION_STAFF),
  adminController.listMeals
);
router.post(
  "/catalog/meals",
  verifyToken,
  requireApiRoles(NUTRITION_STAFF),
  adminController.createMeal
);
router.patch(
  "/catalog/meals/:id",
  verifyToken,
  requireApiRoles(NUTRITION_STAFF),
  adminController.patchMeal
);
router.delete(
  "/catalog/meals/:id",
  verifyToken,
  requireApiRoles(NUTRITION_STAFF),
  adminController.deleteMeal
);

router.get(
  "/catalog/exercises",
  verifyToken,
  requireApiRoles(COACH_STAFF),
  adminController.listExercises
);
router.post(
  "/catalog/exercises",
  verifyToken,
  requireApiRoles(COACH_STAFF),
  adminController.createExercise
);
router.patch(
  "/catalog/exercises/:id",
  verifyToken,
  requireApiRoles(COACH_STAFF),
  adminController.patchExercise
);
router.delete(
  "/catalog/exercises/:id",
  verifyToken,
  requireApiRoles(COACH_STAFF),
  adminController.deleteExercise
);

router.get(
  "/catalog/challenges",
  verifyToken,
  requireAdmin,
  adminController.listChallenges
);
router.post(
  "/catalog/challenges",
  verifyToken,
  requireAdmin,
  adminController.createChallenge
);
router.patch(
  "/catalog/challenges/:id",
  verifyToken,
  requireAdmin,
  adminController.patchChallenge
);
router.delete(
  "/catalog/challenges/:id",
  verifyToken,
  requireAdmin,
  adminController.deleteChallenge
);

router.get(
  "/catalog/food-categories",
  verifyToken,
  requireApiRoles(NUTRITION_STAFF),
  adminController.listFoodCategories
);
router.post(
  "/catalog/food-categories",
  verifyToken,
  requireApiRoles(NUTRITION_STAFF),
  adminController.createFoodCategory
);
router.patch(
  "/catalog/food-categories/:id",
  verifyToken,
  requireApiRoles(NUTRITION_STAFF),
  adminController.patchFoodCategory
);
router.delete(
  "/catalog/food-categories/:id",
  verifyToken,
  requireApiRoles(NUTRITION_STAFF),
  adminController.deleteFoodCategory
);

router.get(
  "/user-challenges",
  verifyToken,
  requireAdmin,
  adminController.listUserChallenges
);
router.post(
  "/user-challenges",
  verifyToken,
  requireAdmin,
  adminController.assignUserChallenge
);
router.delete(
  "/user-challenges/:userId/:challengeId",
  verifyToken,
  requireAdmin,
  adminController.removeUserChallenge
);

router.get("/users", verifyToken, requireApiRoles(STAFF), adminController.listUsers);
router.get(
  "/users/:id",
  verifyToken,
  requireApiRoles(STAFF),
  adminController.getUserById
);
router.patch("/users/:id", verifyToken, requireAdmin, adminController.patchUser);
router.delete("/users/:id", verifyToken, requireAdmin, adminController.deleteUser);
router.post(
  "/users/:id/reset-data",
  verifyToken,
  requireAdmin,
  adminController.resetUserData
);
router.patch(
  "/users/:id/role",
  verifyToken,
  requireAdmin,
  adminController.setUserRole
);
router.patch(
  "/users/:id/subscription",
  verifyToken,
  requireAdmin,
  adminController.patchUserSubscription
);
router.get(
  "/subscription/settings",
  verifyToken,
  requireAdmin,
  adminController.getSubscriptionSettings
);
router.patch(
  "/subscription/settings",
  verifyToken,
  requireAdmin,
  adminController.patchSubscriptionSettings
);

// Staff support inbox (admin / coach / nutritionist)
router.get(
  "/support/threads",
  verifyToken,
  requireApiRoles(STAFF),
  supportController.listStaffThreads
);
router.get(
  "/support/threads/:id/messages",
  verifyToken,
  requireApiRoles(STAFF),
  supportController.listStaffThreadMessages
);
router.post(
  "/support/threads/:id/messages",
  verifyToken,
  requireApiRoles(STAFF),
  supportController.sendStaffThreadMessage
);
router.post(
  "/support/threads/:id/video-call",
  verifyToken,
  requireApiRoles(STAFF),
  supportController.createStaffThreadVideoCall
);
router.patch(
  "/support/threads/:id/status",
  verifyToken,
  requireApiRoles(STAFF),
  supportController.setThreadStatus
);

module.exports = router;