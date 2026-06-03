import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

String _communityApiBase() =>
    kIsWeb ? "http://localhost:5000" : "http://10.0.2.2:5000";

class CommunityApi {
  // ── Feed ────────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>?> fetchFeed(
    String token, {
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final res = await http.get(
        Uri.parse(
          "${_communityApiBase()}/api/community/feed?page=$page&limit=$limit",
        ),
        headers: {"Authorization": "Bearer $token"},
      );
      if (res.statusCode != 200) return null;
      return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
    } catch (e) {
      debugPrint("CommunityApi.fetchFeed error: $e");
      return null;
    }
  }

  // ── Create Post ─────────────────────────────────────────────────────────────
  static Future<bool> createPost(
    String token, {
    String? content,
    String? imageUrl,
    String postType = 'general',
  }) async {
    try {
      final res = await http.post(
        Uri.parse("${_communityApiBase()}/api/community/posts"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({
          "content": content,
          "image_url": imageUrl,
          "post_type": postType,
        }),
      );
      return res.statusCode == 201;
    } catch (e) {
      debugPrint("CommunityApi.createPost error: $e");
      return false;
    }
  }

  // ── Toggle Like ─────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>?> toggleLike(
    String token,
    int postId,
  ) async {
    try {
      final res = await http.post(
        Uri.parse("${_communityApiBase()}/api/community/posts/$postId/like"),
        headers: {"Authorization": "Bearer $token"},
      );
      if (res.statusCode != 200) return null;
      return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
    } catch (e) {
      debugPrint("CommunityApi.toggleLike error: $e");
      return null;
    }
  }

  // ── Delete Post ─────────────────────────────────────────────────────────────
  static Future<bool> deletePost(String token, int postId) async {
    try {
      final res = await http.delete(
        Uri.parse("${_communityApiBase()}/api/community/posts/$postId"),
        headers: {"Authorization": "Bearer $token"},
      );
      return res.statusCode == 200;
    } catch (e) {
      debugPrint("CommunityApi.deletePost error: $e");
      return false;
    }
  }

  // ── Leaderboard ─────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>?> fetchLeaderboard(
    String token, {
    int limit = 50,
  }) async {
    try {
      final res = await http.get(
        Uri.parse(
          "${_communityApiBase()}/api/community/leaderboard?limit=$limit",
        ),
        headers: {"Authorization": "Bearer $token"},
      );
      if (res.statusCode != 200) return null;
      return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
    } catch (e) {
      debugPrint("CommunityApi.fetchLeaderboard error: $e");
      return null;
    }
  }

  // ── Comments ────────────────────────────────────────────────────────────────
  static Future<List<dynamic>?> fetchComments(String token, int postId) async {
    try {
      final res = await http.get(
        Uri.parse("${_communityApiBase()}/api/community/posts/$postId/comments"),
        headers: {"Authorization": "Bearer $token"},
      );
      if (res.statusCode != 200) return null;
      return List<dynamic>.from(jsonDecode(res.body) as List);
    } catch (e) {
      debugPrint("CommunityApi.fetchComments error: $e");
      return null;
    }
  }

  static Future<bool> addComment(String token, int postId, String content) async {
    try {
      final res = await http.post(
        Uri.parse("${_communityApiBase()}/api/community/posts/$postId/comments"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({"content": content}),
      );
      return res.statusCode == 201;
    } catch (e) {
      debugPrint("CommunityApi.addComment error: $e");
      return false;
    }
  }

  // ── Profile Posts ───────────────────────────────────────────────────────────
  static Future<List<dynamic>?> fetchMyPosts(String token) async {
    try {
      final res = await http.get(
        Uri.parse("${_communityApiBase()}/api/community/profile/my-posts"),
        headers: {"Authorization": "Bearer $token"},
      );
      if (res.statusCode != 200) return null;
      return List<dynamic>.from(jsonDecode(res.body) as List);
    } catch (e) {
      debugPrint("CommunityApi.fetchMyPosts error: $e");
      return null;
    }
  }
}
