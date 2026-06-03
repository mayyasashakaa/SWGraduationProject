const express = require("express");
const router = express.Router();

const communityController = require("../controllers/communityController");
const verifyToken = require("../middleware/verifyToken");

// Feed
router.get("/feed", verifyToken, communityController.getFeed);

// Posts
router.post("/posts", verifyToken, communityController.createPost);
router.delete("/posts/:id", verifyToken, communityController.deletePost);

// Likes
router.post("/posts/:id/like", verifyToken, communityController.toggleLike);

// Comments
router.get("/posts/:id/comments", verifyToken, communityController.getComments);
router.post("/posts/:id/comments", verifyToken, communityController.addComment);

// My Posts
router.get("/profile/my-posts", verifyToken, communityController.getMyPosts);

// Leaderboard
router.get("/leaderboard", verifyToken, communityController.getLeaderboard);

module.exports = router;
