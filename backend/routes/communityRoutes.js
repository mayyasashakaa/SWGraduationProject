const express = require("express");
const router = express.Router();
const verifyToken = require("../middleware/verifyToken");
const communityController = require("../controllers/communityController");

router.get("/feed", verifyToken, communityController.getFeed);
router.get("/leaderboard", verifyToken, communityController.getLeaderboard);
router.get("/widgets", verifyToken, communityController.getWidgets);

router.post("/posts", verifyToken, communityController.createPost);
router.post("/posts/:id/like", verifyToken, communityController.toggleLike);
router.delete("/posts/:id", verifyToken, communityController.deletePost);

router.get("/posts/:id/comments", verifyToken, communityController.getComments);
router.post("/posts/:id/comments", verifyToken, communityController.addComment);

router.get("/profile/my-posts", verifyToken, communityController.getMyPosts);
router.get("/users/:id/profile", verifyToken, communityController.getUserProfile);
router.post("/users/:id/follow", verifyToken, communityController.followUser);
router.delete("/users/:id/follow", verifyToken, communityController.unfollowUser);

router.get("/users/:id/followers", verifyToken, communityController.getUserFollowers);
router.get("/users/:id/following", verifyToken, communityController.getUserFollowing);

module.exports = router;
