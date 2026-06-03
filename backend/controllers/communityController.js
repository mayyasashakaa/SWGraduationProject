// controllers/communityController.js
const util = require("util");
const db = require("../config/db");
const { levelFromXp } = require("../services/gamificationService");

const dbQuery = util.promisify(db.query).bind(db);

// ─── GET /api/community/feed ──────────────────────────────────────────────────
// Paginated feed of all posts, newest first.
exports.getFeed = async (req, res) => {
  try {
    const page = Math.max(1, parseInt(req.query.page, 10) || 1);
    const limit = Math.min(50, Math.max(1, parseInt(req.query.limit, 10) || 20));
    const offset = (page - 1) * limit;
    const userId = req.userId;

    const posts = await dbQuery(
      `SELECT
         p.post_id,
         p.user_id,
         p.content,
         p.image_url,
         p.post_type,
         p.created_at,
         u.name AS user_name,
         u.profile_image AS user_avatar,
         (SELECT COUNT(*) FROM community_likes cl WHERE cl.post_id = p.post_id) AS like_count,
         (SELECT COUNT(*) FROM community_likes cl2 WHERE cl2.post_id = p.post_id AND cl2.user_id = ?) AS liked_by_me,
         (SELECT COUNT(*) FROM community_comments cc WHERE cc.post_id = p.post_id) AS comment_count,
         COALESCE(ug.xp_total, 0) AS user_xp
       FROM community_posts p
       JOIN users u ON u.user_id = p.user_id
       LEFT JOIN user_gamification ug ON ug.user_id = p.user_id
       ORDER BY p.created_at DESC
       LIMIT ? OFFSET ?`,
      [userId, limit, offset]
    );

    const countRows = await dbQuery(
      "SELECT COUNT(*) AS total FROM community_posts"
    );
    const total = countRows[0]?.total || 0;

    const enriched = posts.map((p) => {
      const lvl = levelFromXp(p.user_xp);
      return {
        ...p,
        liked_by_me: Number(p.liked_by_me) > 0,
        like_count: Number(p.like_count),
        comment_count: Number(p.comment_count),
        user_level: lvl.level,
        user_level_title: lvl.levelTitle,
      };
    });

    return res.status(200).json({
      posts: enriched,
      page,
      limit,
      total,
      totalPages: Math.ceil(total / limit),
    });
  } catch (e) {
    console.error("community getFeed:", e.message || e);
    return res.status(500).json({ message: "Server error" });
  }
};

// ─── POST /api/community/posts ────────────────────────────────────────────────
exports.createPost = async (req, res) => {
  try {
    const userId = req.userId;
    const { content, image_url, post_type } = req.body;

    if (!content && !image_url) {
      return res
        .status(400)
        .json({ message: "Post must have text or an image" });
    }

    const validTypes = ["achievement", "transformation", "workout", "general"];
    const type = validTypes.includes(post_type) ? post_type : "general";

    // Limit image size (base64 data-url)
    if (image_url && typeof image_url === "string" && image_url.length > 3_000_000) {
      return res.status(400).json({ message: "Image too large (max ~2 MB)" });
    }

    const result = await dbQuery(
      `INSERT INTO community_posts (user_id, content, image_url, post_type)
       VALUES (?, ?, ?, ?)`,
      [userId, content || null, image_url || null, type]
    );

    // Award XP for posting (+10)
    try {
      const { addXp } = require("../services/gamificationService");
      await addXp(dbQuery, userId, 10);
    } catch (_) { /* non-critical */ }

    return res.status(201).json({
      message: "Post created",
      post_id: result.insertId,
    });
  } catch (e) {
    console.error("community createPost:", e.message || e);
    return res.status(500).json({ message: "Server error" });
  }
};

// ─── POST /api/community/posts/:id/like ───────────────────────────────────────
exports.toggleLike = async (req, res) => {
  try {
    const userId = req.userId;
    const postId = parseInt(req.params.id, 10);
    if (!Number.isFinite(postId)) {
      return res.status(400).json({ message: "Invalid post id" });
    }

    // Check if already liked
    const existing = await dbQuery(
      "SELECT like_id FROM community_likes WHERE post_id = ? AND user_id = ?",
      [postId, userId]
    );

    let liked;
    if (existing && existing.length > 0) {
      // Unlike
      await dbQuery(
        "DELETE FROM community_likes WHERE post_id = ? AND user_id = ?",
        [postId, userId]
      );
      liked = false;
    } else {
      // Like
      await dbQuery(
        "INSERT INTO community_likes (post_id, user_id) VALUES (?, ?)",
        [postId, userId]
      );
      liked = true;
    }

    const countRows = await dbQuery(
      "SELECT COUNT(*) AS cnt FROM community_likes WHERE post_id = ?",
      [postId]
    );

    return res.status(200).json({
      liked,
      like_count: Number(countRows[0]?.cnt || 0),
    });
  } catch (e) {
    console.error("community toggleLike:", e.message || e);
    return res.status(500).json({ message: "Server error" });
  }
};

// ─── DELETE /api/community/posts/:id ──────────────────────────────────────────
exports.deletePost = async (req, res) => {
  try {
    const userId = req.userId;
    const postId = parseInt(req.params.id, 10);
    if (!Number.isFinite(postId)) {
      return res.status(400).json({ message: "Invalid post id" });
    }

    const result = await dbQuery(
      "DELETE FROM community_posts WHERE post_id = ? AND user_id = ?",
      [postId, userId]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({ message: "Post not found or not yours" });
    }

    return res.status(200).json({ message: "Post deleted" });
  } catch (e) {
    console.error("community deletePost:", e.message || e);
    return res.status(500).json({ message: "Server error" });
  }
};

// ─── GET /api/community/posts/:id/comments ──────────────────────────────────
exports.getComments = async (req, res) => {
  try {
    const postId = parseInt(req.params.id, 10);
    if (!Number.isFinite(postId)) {
      return res.status(400).json({ message: "Invalid post id" });
    }

    const comments = await dbQuery(
      `SELECT
         c.comment_id,
         c.post_id,
         c.user_id,
         c.content,
         c.created_at,
         u.name AS user_name,
         u.profile_image AS user_avatar
       FROM community_comments c
       JOIN users u ON u.user_id = c.user_id
       WHERE c.post_id = ?
       ORDER BY c.created_at ASC`,
      [postId]
    );

    return res.status(200).json(comments);
  } catch (e) {
    console.error("community getComments:", e.message || e);
    return res.status(500).json({ message: "Server error" });
  }
};

// ─── POST /api/community/posts/:id/comments ─────────────────────────────────
exports.addComment = async (req, res) => {
  try {
    const userId = req.userId;
    const postId = parseInt(req.params.id, 10);
    const { content } = req.body;

    if (!Number.isFinite(postId)) {
      return res.status(400).json({ message: "Invalid post id" });
    }
    if (!content || !content.trim()) {
      return res.status(400).json({ message: "Comment cannot be empty" });
    }

    await dbQuery(
      "INSERT INTO community_comments (post_id, user_id, content) VALUES (?, ?, ?)",
      [postId, userId, content.trim()]
    );

    return res.status(201).json({ message: "Comment added" });
  } catch (e) {
    console.error("community addComment:", e.message || e);
    return res.status(500).json({ message: "Server error" });
  }
};

// ─── GET /api/community/profile/my-posts ────────────────────────────────────
exports.getMyPosts = async (req, res) => {
  try {
    const userId = req.userId;

    const posts = await dbQuery(
      `SELECT
         p.post_id,
         p.user_id,
         p.content,
         p.image_url,
         p.post_type,
         p.created_at,
         u.name AS user_name,
         u.profile_image AS user_avatar,
         (SELECT COUNT(*) FROM community_likes cl WHERE cl.post_id = p.post_id) AS like_count,
         (SELECT COUNT(*) FROM community_likes cl2 WHERE cl2.post_id = p.post_id AND cl2.user_id = ?) AS liked_by_me,
         (SELECT COUNT(*) FROM community_comments cc WHERE cc.post_id = p.post_id) AS comment_count,
         COALESCE(ug.xp_total, 0) AS user_xp
       FROM community_posts p
       JOIN users u ON u.user_id = p.user_id
       LEFT JOIN user_gamification ug ON ug.user_id = p.user_id
       WHERE p.user_id = ?
       ORDER BY p.created_at DESC`,
      [userId, userId]
    );

    const enriched = posts.map((p) => {
      const lvl = levelFromXp(p.user_xp);
      return {
        ...p,
        liked_by_me: Number(p.liked_by_me) > 0,
        like_count: Number(p.like_count),
        comment_count: Number(p.comment_count),
        user_level: lvl.level,
        user_level_title: lvl.levelTitle,
      };
    });

    return res.status(200).json(enriched);
  } catch (e) {
    console.error("community getMyPosts:", e.message || e);
    return res.status(500).json({ message: "Server error" });
  }
};

// ─── GET /api/community/leaderboard ───────────────────────────────────────────
exports.getLeaderboard = async (req, res) => {
  try {
    const userId = req.userId;
    const limit = Math.min(100, Math.max(1, parseInt(req.query.limit, 10) || 50));

    const rows = await dbQuery(
      `SELECT
         ug.user_id,
         u.name,
         u.profile_image,
         ug.xp_total,
         ug.streak_days
       FROM user_gamification ug
       JOIN users u ON u.user_id = ug.user_id
       ORDER BY ug.xp_total DESC
       LIMIT ?`,
      [limit]
    );

    const board = rows.map((r, idx) => {
      const lvl = levelFromXp(r.xp_total);
      return {
        rank: idx + 1,
        user_id: r.user_id,
        name: r.name,
        profile_image: r.profile_image,
        xp_total: Number(r.xp_total),
        streak_days: Number(r.streak_days),
        level: lvl.level,
        level_title: lvl.levelTitle,
        xp_into_level: lvl.xpIntoLevel,
        xp_for_next_level: lvl.xpForNextLevel,
        is_me: r.user_id === userId,
      };
    });

    // Find current user if not in top list
    let myRank = board.find((b) => b.is_me) || null;
    if (!myRank) {
      const myRows = await dbQuery(
        `SELECT
           ug.xp_total,
           ug.streak_days,
           u.name,
           u.profile_image,
           (SELECT COUNT(*) + 1 FROM user_gamification ug2 WHERE ug2.xp_total > ug.xp_total) AS my_rank
         FROM user_gamification ug
         JOIN users u ON u.user_id = ug.user_id
         WHERE ug.user_id = ?`,
        [userId]
      );
      if (myRows && myRows[0]) {
        const r = myRows[0];
        const lvl = levelFromXp(r.xp_total);
        myRank = {
          rank: Number(r.my_rank),
          user_id: userId,
          name: r.name,
          profile_image: r.profile_image,
          xp_total: Number(r.xp_total),
          streak_days: Number(r.streak_days),
          level: lvl.level,
          level_title: lvl.levelTitle,
          xp_into_level: lvl.xpIntoLevel,
          xp_for_next_level: lvl.xpForNextLevel,
          is_me: true,
        };
      }
    }

    return res.status(200).json({ board, myRank });
  } catch (e) {
    console.error("community getLeaderboard:", e.message || e);
    return res.status(500).json({ message: "Server error" });
  }
};
