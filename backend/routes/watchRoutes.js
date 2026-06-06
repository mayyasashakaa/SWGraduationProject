const express = require("express");
const router = express.Router();
const verifyToken = require("../middleware/verifyToken");
const watchController = require("../controllers/watchController");

router.get("/watch/dashboard", verifyToken, watchController.getDashboard);
router.get("/watch/coach-tip", verifyToken, watchController.getCoachTip);

module.exports = router;