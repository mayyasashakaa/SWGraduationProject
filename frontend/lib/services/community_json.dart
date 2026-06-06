/// Normalizes MySQL / JSON values (string ids, 0/1 booleans) for community UI.
class CommunityJson {
  static int asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v.trim()) ?? 0;
    return 0;
  }

  static bool asBool(dynamic v) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final s = v.toLowerCase();
      return s == 'true' || s == '1';
    }
    return false;
  }

  static Map<String, dynamic> normalizePost(Map<String, dynamic> raw) {
    return {
      ...raw,
      'post_id': asInt(raw['post_id']),
      'user_id': asInt(raw['user_id']),
      'like_count': asInt(raw['like_count']),
      'comment_count': asInt(raw['comment_count']),
      'follower_count': asInt(raw['follower_count']),
      'user_level': asInt(raw['user_level']),
      'liked_by_me': asBool(raw['liked_by_me']),
      'is_own_post': asBool(raw['is_own_post']),
      'is_following': asBool(raw['is_following']),
    };
  }

  static List<Map<String, dynamic>> parsePosts(List? raw) {
    if (raw == null) return [];
    return raw
        .whereType<Map>()
        .map((e) => normalizePost(Map<String, dynamic>.from(e)))
        .where((p) => asInt(p['post_id']) > 0)
        .toList();
  }
}
