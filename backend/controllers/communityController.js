// controllers/communityController.js
const util = require("util");
const db = require("../config/db");
const { levelFromXp } = require("../services/gamificationService");

const dbQuery = util.promisify(db.query).bind(db);

const VALID_SORTS = new Set([
  "newest",
  "oldest",
  "most_liked",
  "most_commented",
]);

function feedOrderBy(sort) {
  switch (sort) {
    case "oldest":
      return "p.created_at ASC";
    case "most_liked":
      return "like_count DESC, p.created_at DESC";
    case "most_commented":
      return "comment_count DESC, p.created_at DESC";
    default:
      return "p.created_at DESC";
  }
}

function enrichPost(p, userId) {
  const lvl = levelFromXp(p.user_xp);
  const uid = Number(userId);
  const authorId = Number(p.user_id);
  return {
    post_id: Number(p.post_id),
    user_id: authorId,
    content: p.content,
    image_url: p.image_url,
    post_type: p.post_type,
    created_at: p.created_at,
    user_name: p.user_name,
    user_avatar: p.user_avatar,
    liked_by_me: Number(p.liked_by_me) > 0,
    like_count: Number(p.like_count),
    comment_count: Number(p.comment_count),
    user_level: lvl.level,
    user_level_title: lvl.levelTitle,
    is_own_post: authorId === uid,
    is_following: Number(p.is_following) > 0,
    follower_count: Number(p.follower_count || 0),
  };
}

// ─── GET /api/community/feed ──────────────────────────────────────────────────
exports.getFeed = async (req, res) => {
  try {
    const page = Math.max(1, parseInt(req.query.page, 10) || 1);
    const limit = Math.min(50, Math.max(1, parseInt(req.query.limit, 10) || 20));
    const offset = (page - 1) * limit;
    const userId = Number(req.userId);
    const sort = VALID_SORTS.has(req.query.sort) ? req.query.sort : "newest";
    const followingOnly = req.query.filter === "following";

    const whereParts = [];
    const params = [userId, userId];
    if (followingOnly) {
      whereParts.push(
        "(p.user_id IN (SELECT following_id FROM user_follows WHERE follower_id = ?) OR p.user_id = ?)"
      );
      params.push(userId, userId);
    }
    const whereSql = whereParts.length ? `WHERE ${whereParts.join(" AND ")}` : "";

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
         (SELECT COUNT(*) FROM user_follows uf WHERE uf.following_id = p.user_id) AS follower_count,
         (SELECT COUNT(*) FROM user_follows uf2 WHERE uf2.follower_id = ? AND uf2.following_id = p.user_id) AS is_following,
         COALESCE(ug.xp_total, 0) AS user_xp
       FROM community_posts p
       JOIN users u ON u.user_id = p.user_id
       LEFT JOIN user_gamification ug ON ug.user_id = p.user_id
       ${whereSql}
       ORDER BY ${feedOrderBy(sort)}
       LIMIT ? OFFSET ?`,
      [...params, limit, offset]
    );

    const countRows = await dbQuery(
      "SELECT COUNT(*) AS total FROM community_posts"
    );
    const total = countRows[0]?.total || 0;

    const enriched = posts.map((p) => enrichPost(p, userId));

    return res.status(200).json({
      posts: enriched,
      page,
      limit,
      total,
      totalPages: Math.ceil(total / limit),
      sort,
      filter: followingOnly ? "following" : "all",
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
         u.profile_image AS user_avatar,
         COALESCE(ug.xp_total, 0) AS user_xp
       FROM community_comments c
       JOIN users u ON u.user_id = c.user_id
       LEFT JOIN user_gamification ug ON ug.user_id = c.user_id
       WHERE c.post_id = ?
       ORDER BY c.created_at ASC`,
      [postId]
    );

    const enriched = (comments || []).map((c) => {
      const lvl = levelFromXp(c.user_xp);
      return {
        ...c,
        user_level: lvl.level,
        user_level_title: lvl.levelTitle,
      };
    });

    return res.status(200).json(enriched);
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

    try {
      const { addXp } = require("../services/gamificationService");
      await addXp(dbQuery, userId, 3);
    } catch (_) { /* non-critical */ }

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

    const enriched = posts.map((p) => enrichPost(p, userId));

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

// ─── POST /api/community/users/:id/follow ─────────────────────────────────────
exports.followUser = async (req, res) => {
  try {
    const followerId = Number(req.userId);
    const followingId = parseInt(req.params.id, 10);
    if (!Number.isFinite(followingId) || followingId < 1) {
      return res.status(400).json({ message: "Invalid user id" });
    }
    if (followingId === followerId) {
      return res.status(400).json({ message: "Cannot follow yourself" });
    }
    const users = await dbQuery(
      "SELECT user_id FROM users WHERE user_id = ?",
      [followingId]
    );
    if (!users || users.length === 0) {
      return res.status(404).json({ message: "User not found" });
    }
    await dbQuery(
      "INSERT IGNORE INTO user_follows (follower_id, following_id) VALUES (?, ?)",
      [followerId, followingId]
    );
    const countRows = await dbQuery(
      "SELECT COUNT(*) AS cnt FROM user_follows WHERE following_id = ?",
      [followingId]
    );
    return res.status(200).json({
      following: true,
      follower_count: Number(countRows[0]?.cnt || 0),
    });
  } catch (e) {
    console.error("community followUser:", e.message || e);
    return res.status(500).json({ message: "Server error" });
  }
};

// ─── DELETE /api/community/users/:id/follow ───────────────────────────────────
exports.unfollowUser = async (req, res) => {
  try {
    const followerId = Number(req.userId);
    const followingId = parseInt(req.params.id, 10);
    if (!Number.isFinite(followingId)) {
      return res.status(400).json({ message: "Invalid user id" });
    }
    await dbQuery(
      "DELETE FROM user_follows WHERE follower_id = ? AND following_id = ?",
      [followerId, followingId]
    );
    const countRows = await dbQuery(
      "SELECT COUNT(*) AS cnt FROM user_follows WHERE following_id = ?",
      [followingId]
    );
    return res.status(200).json({
      following: false,
      follower_count: Number(countRows[0]?.cnt || 0),
    });
  } catch (e) {
    console.error("community unfollowUser:", e.message || e);
    return res.status(500).json({ message: "Server error" });
  }
};

// ─── GET /api/community/widgets (rates + weather for Palestine) ───────────────
// ─── GET /api/community/widgets ───────────────────────────────────────────────
// استبدل الدالة getWidgets الموجودة بهذه بالكامل

exports.getWidgets = async (req, res) => {
  const fallback = {
    rates: {
      base: "ILS",
      updated: null,
      items: [
        { code: "USD", name: "US Dollar",      rate: 3.71 },
        { code: "EUR", name: "Euro",            rate: 4.05 },
        { code: "JOD", name: "Jordanian Dinar", rate: 5.23 },
      ],
      note: "₪ لكل وحدة أجنبية",
    },
    weather: {
      city: "Nablus",
      region: "Palestine",
      temp_c: 22,
      description: "Partly cloudy",
      humidity: 55,
    },
  };

  try {
    const [ratesRes, weatherRes] = await Promise.allSettled([
      // ✅ الطلب الصح: من ILS إلى العملات الأخرى، ثم نعكس النتيجة
      fetch("https://api.frankfurter.app/latest?from=ILS&to=USD,EUR,JOD"),
      fetch(
        "https://api.open-meteo.com/v1/forecast?latitude=32.2211&longitude=35.2544&current=temperature_2m,relative_humidity_2m,weather_code&timezone=Asia%2FJerusalem"
      ),
    ]);

    const out = { ...fallback };

    if (ratesRes.status === "fulfilled" && ratesRes.value.ok) {
      const data = await ratesRes.value.json();
      // data.rates = { USD: 0.269, EUR: 0.247, JOD: 0.191 }
      // يعني 1 شيكل = 0.269 دولار → 1 دولار = 1/0.269 شيكل
      const usdRate = Number(data?.rates?.USD);
      const eurRate = Number(data?.rates?.EUR);
      const jodRate = Number(data?.rates?.JOD);

      if (usdRate > 0 && eurRate > 0 && jodRate > 0) {
        out.rates = {
          base: "ILS",
          updated: data?.date || null,
          items: [
            { code: "USD", name: "US Dollar",      rate: +(1 / usdRate).toFixed(2) },
            { code: "EUR", name: "Euro",            rate: +(1 / eurRate).toFixed(2) },
            { code: "JOD", name: "Jordanian Dinar", rate: +(1 / jodRate).toFixed(2) },
          ],
          note: "₪ لكل وحدة أجنبية",
        };
      }
    }

    if (weatherRes.status === "fulfilled" && weatherRes.value.ok) {
      const w = await weatherRes.value.json();
      const cur = w?.current;
      if (cur) {
        out.weather = {
          city: "Nablus",
          region: "Palestine",
          temp_c: Math.round(Number(cur.temperature_2m) || 22),
          description: weatherCodeLabel(Number(cur.weather_code)),
          humidity: Number(cur.relative_humidity_2m) || null,
        };
      }
    }

    return res.status(200).json(out);
  } catch (e) {
    console.error("community getWidgets:", e.message || e);
    return res.status(200).json(fallback);
  }
};
function weatherCodeLabel(code) {
  if (code === 0) return "Clear sky";
  if (code <= 3) return "Partly cloudy";
  if (code <= 48) return "Fog";
  if (code <= 57) return "Drizzle";
  if (code <= 67) return "Rain";
  if (code <= 77) return "Snow";
  if (code <= 82) return "Rain showers";
  if (code <= 86) return "Snow showers";
  if (code <= 99) return "Thunderstorm";
  return "Variable";
}
// ─── GET /api/community/users/:id/profile ─────────────────────────────────────
exports.getUserProfile = async (req, res) => {
  try {
    const viewerId = Number(req.userId);
    const targetId = parseInt(req.params.id, 10);
    if (!Number.isFinite(targetId) || targetId < 1) {
      return res.status(400).json({ message: "Invalid user id" });
    }

    const users = await dbQuery(
      "SELECT user_id, name, profile_image, goal FROM users WHERE user_id = ?",
      [targetId]
    );
    if (!users || users.length === 0) {
      return res.status(404).json({ message: "User not found" });
    }

    const [[followerCount], [followingCount], [postCount]] = await Promise.all([
      dbQuery(
        "SELECT COUNT(*) AS cnt FROM user_follows WHERE following_id = ?",
        [targetId]
      ),
      dbQuery(
        "SELECT COUNT(*) AS cnt FROM user_follows WHERE follower_id = ?",
        [targetId]
      ),
      dbQuery(
        "SELECT COUNT(*) AS cnt FROM community_posts WHERE user_id = ?",
        [targetId]
      ),
    ]);

    const isFollowing =
      viewerId !== targetId
        ? await dbQuery(
            "SELECT 1 FROM user_follows WHERE follower_id = ? AND following_id = ? LIMIT 1",
            [viewerId, targetId]
          ).then((r) => r.length > 0)
        : false;

    // Fetch the user's posts
    const userPosts = await dbQuery(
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
      [viewerId, targetId]
    );

    const enrichedPosts = userPosts.map((p) => enrichPost(p, viewerId));

    return res.status(200).json({
      user: {
        user_id: targetId,
        name: users[0].name,
        profile_image: users[0].profile_image,
        goal: users[0].goal,
        follower_count: Number(followerCount?.cnt || 0),
        following_count: Number(followingCount?.cnt || 0),
        post_count: Number(postCount?.cnt || 0),
        is_following: isFollowing,
      },
      posts: enrichedPosts,
    });
  } catch (e) {
    console.error("community getUserProfile:", e.message || e);
    return res.status(500).json({ message: "Server error" });
  }
};

// ─── GET /api/community/users/:id/followers ───────────────────────────────────
exports.getUserFollowers = async (req, res) => {
  try {
    const userId = Number(req.userId);
    const targetId = parseInt(req.params.id, 10);
    if (!Number.isFinite(targetId) || targetId < 1) {
      return res.status(400).json({ message: "Invalid user id" });
    }

    const followers = await dbQuery(
      `SELECT
         u.user_id,
         u.name,
         u.profile_image,
         COALESCE(ug.xp_total, 0) AS user_xp,
         (SELECT 1 FROM user_follows uf2 WHERE uf2.follower_id = ? AND uf2.following_id = u.user_id LIMIT 1) AS is_following
       FROM user_follows uf
       JOIN users u ON u.user_id = uf.follower_id
       LEFT JOIN user_gamification ug ON ug.user_id = u.user_id
       WHERE uf.following_id = ?
       ORDER BY uf.created_at DESC`,
      [userId, targetId]
    );

    const enriched = followers.map((f) => {
      const lvl = levelFromXp(f.user_xp);
      return {
        user_id: f.user_id,
        name: f.name,
        profile_image: f.profile_image,
        level: lvl.level,
        is_following: !!f.is_following,
      };
    });

    return res.status(200).json(enriched);
  } catch (e) {
    console.error("community getUserFollowers:", e.message || e);
    return res.status(500).json({ message: "Server error" });
  }
};

// ─── GET /api/community/users/:id/following ───────────────────────────────────
exports.getUserFollowing = async (req, res) => {
  try {
    const userId = Number(req.userId);
    const targetId = parseInt(req.params.id, 10);
    if (!Number.isFinite(targetId) || targetId < 1) {
      return res.status(400).json({ message: "Invalid user id" });
    }

    const following = await dbQuery(
      `SELECT
         u.user_id,
         u.name,
         u.profile_image,
         COALESCE(ug.xp_total, 0) AS user_xp,
         (SELECT 1 FROM user_follows uf2 WHERE uf2.follower_id = ? AND uf2.following_id = u.user_id LIMIT 1) AS is_following
       FROM user_follows uf
       JOIN users u ON u.user_id = uf.following_id
       LEFT JOIN user_gamification ug ON ug.user_id = u.user_id
       WHERE uf.follower_id = ?
       ORDER BY uf.created_at DESC`,
      [userId, targetId]
    );

    const enriched = following.map((f) => {
      const lvl = levelFromXp(f.user_xp);
      return {
        user_id: f.user_id,
        name: f.name,
        profile_image: f.profile_image,
        level: lvl.level,
        is_following: !!f.is_following,
      };
    });

    return res.status(200).json(enriched);
  } catch (e) {
    console.error("community getUserFollowing:", e.message || e);
    return res.status(500).json({ message: "Server error" });
  }
};