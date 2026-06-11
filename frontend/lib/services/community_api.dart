import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

String _communityApiBase() =>
    kIsWeb ? "http://localhost:5000" : "http://192.168.88.7:5000";

class CommunityApiResult<T> {
  final T? data;
  final String? error;
  final int? statusCode;

  const CommunityApiResult({this.data, this.error, this.statusCode});

  bool get ok => data != null && error == null;
}

class CommunityApi {
  static Map<String, String> _headers(String token, {bool json = false}) {
    final h = <String, String>{"Authorization": "Bearer $token"};
    if (json) h["Content-Type"] = "application/json";
    return h;
  }

  static String? _errorFromResponse(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      if (body is Map && body["message"] != null) {
        return body["message"].toString();
      }
    } catch (_) {}
    if (res.statusCode == 401 || res.statusCode == 403) {
      return "Session expired. Please sign in again.";
    }
    if (res.statusCode == 404) {
      return "Community service not found. Restart the backend server.";
    }
    return "Request failed (${res.statusCode})";
  }

  static Future<CommunityApiResult<Map<String, dynamic>>> fetchFeed(
    String token, {
    int page = 1,
    int limit = 20,
    String sort = 'newest',
    String filter = 'all',
  }) async {
    try {
      final uri = Uri.parse("${_communityApiBase()}/api/community/feed")
          .replace(
            queryParameters: {
              "page": "$page",
              "limit": "$limit",
              "sort": sort,
              if (filter == 'following') "filter": "following",
            },
          );
      final res = await http.get(uri, headers: _headers(token));
      if (res.statusCode != 200) {
        return CommunityApiResult(
          error: _errorFromResponse(res),
          statusCode: res.statusCode,
        );
      }
      return CommunityApiResult(
        data: Map<String, dynamic>.from(jsonDecode(res.body) as Map),
      );
    } catch (e) {
      debugPrint("CommunityApi.fetchFeed error: $e");
      return const CommunityApiResult(
        error:
            "Cannot reach server. Check that backend is running on port 5000.",
      );
    }
  }

  static Future<Map<String, dynamic>?> fetchWidgets(String token) async {
    try {
      final res = await http.get(
        Uri.parse("${_communityApiBase()}/api/community/widgets"),
        headers: _headers(token),
      );
      if (res.statusCode != 200) return null;
      return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
    } catch (e) {
      debugPrint("CommunityApi.fetchWidgets error: $e");
      return null;
    }
  }

  static Future<bool> createPost(
    String token, {
    String? content,
    String? imageUrl,
    String postType = 'general',
  }) async {
    try {
      final res = await http.post(
        Uri.parse("${_communityApiBase()}/api/community/posts"),
        headers: _headers(token, json: true),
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

  static Future<Map<String, dynamic>?> toggleLike(
    String token,
    int postId,
  ) async {
    try {
      final res = await http.post(
        Uri.parse("${_communityApiBase()}/api/community/posts/$postId/like"),
        headers: _headers(token),
      );
      if (res.statusCode != 200) return null;
      return Map<String, dynamic>.from(jsonDecode(res.body) as Map);
    } catch (e) {
      debugPrint("CommunityApi.toggleLike error: $e");
      return null;
    }
  }

  static Future<bool> deletePost(String token, int postId) async {
    try {
      final res = await http.delete(
        Uri.parse("${_communityApiBase()}/api/community/posts/$postId"),
        headers: _headers(token),
      );
      return res.statusCode == 200;
    } catch (e) {
      debugPrint("CommunityApi.deletePost error: $e");
      return false;
    }
  }

  static Future<CommunityApiResult<Map<String, dynamic>>> fetchLeaderboard(
    String token, {
    int limit = 50,
  }) async {
    try {
      final res = await http.get(
        Uri.parse(
          "${_communityApiBase()}/api/community/leaderboard?limit=$limit",
        ),
        headers: _headers(token),
      );
      if (res.statusCode != 200) {
        return CommunityApiResult(
          error: _errorFromResponse(res),
          statusCode: res.statusCode,
        );
      }
      return CommunityApiResult(
        data: Map<String, dynamic>.from(jsonDecode(res.body) as Map),
      );
    } catch (e) {
      debugPrint("CommunityApi.fetchLeaderboard error: $e");
      return const CommunityApiResult(
        error: "Cannot reach server. Check that backend is running.",
      );
    }
  }

  static Future<List<dynamic>?> fetchComments(String token, int postId) async {
    try {
      final res = await http.get(
        Uri.parse(
          "${_communityApiBase()}/api/community/posts/$postId/comments",
        ),
        headers: _headers(token),
      );
      if (res.statusCode != 200) return null;
      return List<dynamic>.from(jsonDecode(res.body) as List);
    } catch (e) {
      debugPrint("CommunityApi.fetchComments error: $e");
      return null;
    }
  }

  static Future<bool> addComment(
    String token,
    int postId,
    String content,
  ) async {
    try {
      final res = await http.post(
        Uri.parse(
          "${_communityApiBase()}/api/community/posts/$postId/comments",
        ),
        headers: _headers(token, json: true),
        body: jsonEncode({"content": content}),
      );
      return res.statusCode == 201;
    } catch (e) {
      debugPrint("CommunityApi.addComment error: $e");
      return false;
    }
  }

  static Future<({Map<String, dynamic>? data, String? error})> toggleFollow(
    String token,
    int userId, {
    required bool currentlyFollowing,
  }) async {
    if (userId < 1) {
      return (data: null, error: 'Invalid user id');
    }
    try {
      final uri = Uri.parse(
        "${_communityApiBase()}/api/community/users/$userId/follow",
      );
      final res = currentlyFollowing
          ? await http.delete(uri, headers: _headers(token))
          : await http.post(uri, headers: _headers(token));
      if (res.statusCode != 200) {
        return (data: null, error: _errorFromResponse(res));
      }
      return (
        data: Map<String, dynamic>.from(jsonDecode(res.body) as Map),
        error: null,
      );
    } catch (e) {
      debugPrint("CommunityApi.toggleFollow error: $e");
      return (data: null, error: 'Network error. Is the backend running?');
    }
  }

  static Future<List<dynamic>?> fetchMyPosts(String token) async {
    try {
      final res = await http.get(
        Uri.parse("${_communityApiBase()}/api/community/profile/my-posts"),
        headers: _headers(token),
      );
      if (res.statusCode != 200) return null;
      return List<dynamic>.from(jsonDecode(res.body) as List);
    } catch (e) {
      debugPrint("CommunityApi.fetchMyPosts error: $e");
      return null;
    }
  }

  static Future<CommunityApiResult<Map<String, dynamic>>> fetchUserProfile(
    String token,
    int userId,
  ) async {
    try {
      final uri = Uri.parse(
        '${_communityApiBase()}/api/community/users/$userId/profile',
      );
      final res = await http.get(uri, headers: _headers(token));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        return CommunityApiResult(data: data);
      }
      return CommunityApiResult(
        error: _errorFromResponse(res),
        statusCode: res.statusCode,
      );
    } catch (e) {
      debugPrint('CommunityApi.fetchUserProfile error: $e');
      return CommunityApiResult(error: e.toString());
    }
  }

  static Future<CommunityApiResult<List<dynamic>>> fetchFollowers(
    String token,
    int userId,
  ) async {
    try {
      final uri = Uri.parse(
        '${_communityApiBase()}/api/community/users/$userId/followers',
      );
      final res = await http.get(uri, headers: _headers(token));
      if (res.statusCode == 200) {
        return CommunityApiResult(data: jsonDecode(res.body) as List<dynamic>);
      }
      return CommunityApiResult(
        error: _errorFromResponse(res),
        statusCode: res.statusCode,
      );
    } catch (e) {
      debugPrint('CommunityApi.fetchFollowers error: $e');
      return CommunityApiResult(error: e.toString());
    }
  }

  static Future<CommunityApiResult<List<dynamic>>> fetchFollowing(
    String token,
    int userId,
  ) async {
    try {
      final uri = Uri.parse(
        '${_communityApiBase()}/api/community/users/$userId/following',
      );
      final res = await http.get(uri, headers: _headers(token));
      if (res.statusCode == 200) {
        return CommunityApiResult(data: jsonDecode(res.body) as List<dynamic>);
      }
      return CommunityApiResult(
        error: _errorFromResponse(res),
        statusCode: res.statusCode,
      );
    } catch (e) {
      debugPrint('CommunityApi.fetchFollowing error: $e');
      return CommunityApiResult(error: e.toString());
    }
  }
}
