import 'dart:convert';
import 'package:flutter/material.dart';

import '../services/community_api.dart';
import '../services/community_json.dart';

const _accentStart = Color(0xFF7C6EFA);
const _colorRed = Color(0xFFEF4444);
const _colorAmber = Color(0xFFF59E0B);
const _colorTeal = Color(0xFF14B8A6);
const _colorGreen = Color(0xFF10B981);

class CommunityPostCard extends StatefulWidget {
  final Map<String, dynamic> post;
  final bool isLiking;
  final VoidCallback onLike;
  final VoidCallback? onDelete;
  final VoidCallback onComment;
  final VoidCallback? onFollow;
  final bool showFollow;
  final bool isFollowing;
  final Color cardColor;
  final Color dividerColor;
  final Color textPrimary;
  final Color textSecondary;
  final Color textCaption;
  final bool hasShadow;
  final VoidCallback? onAvatarTap;

  const CommunityPostCard({
    super.key,
    required this.post,
    required this.isLiking,
    required this.onLike,
    this.onDelete,
    required this.onComment,
    this.onFollow,
    this.showFollow = false,
    this.isFollowing = false,
    required this.cardColor,
    required this.dividerColor,
    required this.textPrimary,
    required this.textSecondary,
    required this.textCaption,
    required this.hasShadow,
    this.onAvatarTap,
  });

  @override
  State<CommunityPostCard> createState() => _CommunityPostCardState();
}

class _CommunityPostCardState extends State<CommunityPostCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _heartCtrl;
  late final Animation<double> _heartScale;

  @override
  void initState() {
    super.initState();
    _heartCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _heartScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.35), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.35, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _heartCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _heartCtrl.dispose();
    super.dispose();
  }

  void _onLikeTap() {
    _heartCtrl.forward(from: 0);
    widget.onLike();
  }

  IconData _postTypeIcon(String? type) {
    switch (type) {
      case 'achievement':
        return Icons.emoji_events_rounded;
      case 'transformation':
        return Icons.compare_rounded;
      case 'workout':
        return Icons.fitness_center_rounded;
      default:
        return Icons.article_rounded;
    }
  }

  Color _postTypeColor(String? type) {
    switch (type) {
      case 'achievement':
        return _colorAmber;
      case 'transformation':
        return _colorTeal;
      case 'workout':
        return _colorGreen;
      default:
        return _accentStart;
    }
  }

  String _postTypeLabel(String? type) {
    switch (type) {
      case 'achievement':
        return 'Achievement';
      case 'transformation':
        return 'Transformation';
      case 'workout':
        return 'Workout';
      default:
        return 'Post';
    }
  }

  String _timeAgo(String? dateStr) {
    if (dateStr == null) return '';
    final date = DateTime.tryParse(dateStr);
    if (date == null) return '';
    final diff = DateTime.now().difference(date);
    if (diff.inDays > 30) return '${diff.inDays ~/ 30}mo ago';
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final bool liked = post['liked_by_me'] == true;
    final int likeCount = (post['like_count'] as num?)?.toInt() ?? 0;
    final int commentCount = (post['comment_count'] as num?)?.toInt() ?? 0;
    final String? imageUrl = post['image_url'] as String?;
    final String? content = post['content'] as String?;
    final String? userAvatar = post['user_avatar'] as String?;
    final String userName = post['user_name']?.toString() ?? 'User';
    final String postType = post['post_type']?.toString() ?? 'general';
    final int userLevel = CommunityJson.asInt(post['user_level']);
    final levelShown = userLevel > 0 ? userLevel : 1;
    final String levelTitle =
        post['user_level_title']?.toString() ?? 'Beginner';
    final bool isOwn = CommunityJson.asBool(post['is_own_post']);
    final int followers = CommunityJson.asInt(post['follower_count']);

    return Container(
      decoration: BoxDecoration(
        color: widget.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: widget.dividerColor, width: 0.5),
        boxShadow: widget.hasShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header ───────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 0),
            child: Row(
              children: [
                // Avatar
                GestureDetector(
                  onTap: widget.onAvatarTap,
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: _accentStart.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                      image:
                          userAvatar != null && userAvatar.startsWith('data:')
                          ? DecorationImage(
                              image: MemoryImage(
                                base64Decode(userAvatar.split(',').last),
                              ),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: userAvatar == null || !userAvatar.startsWith('data:')
                        ? const Icon(
                            Icons.person_rounded,
                            color: _accentStart,
                            size: 22,
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: widget.onAvatarTap,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          userName,
                          style: TextStyle(
                            color: widget.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _accentStart.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'Lv$levelShown $levelTitle',
                                style: const TextStyle(
                                  color: _accentStart,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Text(
                              _timeAgo(post['created_at']?.toString()),
                              style: TextStyle(
                                color: widget.textCaption,
                                fontSize: 11,
                              ),
                            ),
                            if (followers > 0)
                              Text(
                                '· $followers followers',
                                style: TextStyle(
                                  color: widget.textCaption,
                                  fontSize: 10,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (widget.showFollow && !isOwn && widget.onFollow != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: TextButton(
                      onPressed: widget.onFollow,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        backgroundColor: widget.isFollowing
                            ? _accentStart.withValues(alpha: 0.12)
                            : widget.textCaption.withValues(alpha: 0.08),
                        foregroundColor: widget.isFollowing
                            ? _accentStart
                            : widget.textSecondary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        widget.isFollowing ? 'Following' : 'Follow',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                // Post type badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _postTypeColor(postType).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _postTypeIcon(postType),
                        color: _postTypeColor(postType),
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _postTypeLabel(postType),
                        style: TextStyle(
                          color: _postTypeColor(postType),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isOwn && widget.onDelete != null)
                  PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_horiz_rounded,
                      color: widget.textCaption,
                      size: 20,
                    ),
                    onSelected: (val) {
                      if (val == 'delete') widget.onDelete!();
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: _colorRed,
                            ),
                            SizedBox(width: 8),
                            Text('Delete'),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),

          // ── Content text ─────────────────────────────────────────────
          if (content != null && content.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(
                content,
                style: TextStyle(
                  color: widget.textPrimary,
                  fontSize: 14,
                  height: 1.55,
                ),
              ),
            ),

          // ── Image ────────────────────────────────────────────────────
          if (imageUrl != null && imageUrl.startsWith('data:'))
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(
                  base64Decode(imageUrl.split(',').last),
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ),

          // ── Action bar (Like + Comment) ──────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Row(
              children: [
                // Like Button
                GestureDetector(
                  onTap: widget.isLiking ? null : _onLikeTap,
                  child: ScaleTransition(
                    scale: _heartScale,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Icon(
                        liked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        key: ValueKey(liked),
                        color: liked ? _colorRed : widget.textCaption,
                        size: 22,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  likeCount > 0 ? '$likeCount' : '',
                  style: TextStyle(
                    color: widget.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 20),

                // Comment Button
                GestureDetector(
                  onTap: widget.onComment,
                  child: Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: widget.textCaption,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  commentCount > 0 ? '$commentCount' : '',
                  style: TextStyle(
                    color: widget.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Comments Sheet ─────────────────────────────────────────────────────────────
class CommentsSheet extends StatefulWidget {
  final String token;
  final int postId;
  final VoidCallback onCommentAdded;

  const CommentsSheet({
    super.key,
    required this.token,
    required this.postId,
    required this.onCommentAdded,
  });

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final _ctrl = TextEditingController();
  List<dynamic> _comments = [];
  bool _loading = true;
  bool _posting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await CommunityApi.fetchComments(widget.token, widget.postId);
    if (!mounted) return;
    setState(() {
      _comments = data ?? [];
      _loading = false;
    });
  }

  Future<void> _submit() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() => _posting = true);
    final ok = await CommunityApi.addComment(widget.token, widget.postId, text);
    if (!mounted) return;
    setState(() => _posting = false);
    if (ok) {
      _ctrl.clear();
      widget.onCommentAdded();
      await _load();
    }
  }

  String _timeAgo(String? dateStr) {
    if (dateStr == null) return '';
    final date = DateTime.tryParse(dateStr);
    if (date == null) return '';
    final diff = DateTime.now().difference(date);
    if (diff.inDays > 30) return '${diff.inDays ~/ 30}mo ago';
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'Just now';
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark
        ? const Color(0xFF1E1E2E)
        : const Color(0xFFFFFFFF);
    final dividerColor = isDark
        ? const Color(0x0FFFFFFF)
        : const Color(0x14000000);
    final textPrimary = isDark
        ? const Color(0xDEFFFFFF)
        : const Color(0xFF111111);
    final textSecondary = isDark
        ? const Color(0x99FFFFFF)
        : const Color(0x99000000);
    final textCaption = isDark
        ? const Color(0x55FFFFFF)
        : const Color(0x55000000);
    final iconBg = isDark ? const Color(0xFF252535) : const Color(0xFFF0F0F5);

    return Container(
      margin: const EdgeInsets.only(top: 60),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: dividerColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Comments',
                style: TextStyle(
                  color: textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 10),
              Divider(color: dividerColor, height: 1),
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(color: _accentStart),
                      )
                    : _comments.isEmpty
                    ? Center(
                        child: Text(
                          'No comments yet. Be the first!',
                          style: TextStyle(color: textSecondary),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        itemCount: _comments.length,
                        itemBuilder: (_, i) {
                          final raw = _comments[i];
                          final c = raw is Map
                              ? Map<String, dynamic>.from(raw as Map)
                              : <String, dynamic>{};
                          final avatar = c['user_avatar'] as String?;
                          final name = c['user_name'] as String? ?? 'User';
                          final lvl = (c['user_level'] as num?)?.toInt();
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: _accentStart.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                    image:
                                        avatar != null &&
                                            avatar.startsWith('data:')
                                        ? DecorationImage(
                                            image: MemoryImage(
                                              base64Decode(
                                                avatar.split(',').last,
                                              ),
                                            ),
                                            fit: BoxFit.cover,
                                          )
                                        : null,
                                  ),
                                  child:
                                      avatar == null ||
                                          !avatar.startsWith('data:')
                                      ? const Icon(
                                          Icons.person_rounded,
                                          color: _accentStart,
                                          size: 18,
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            name,
                                            style: TextStyle(
                                              color: textPrimary,
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          if (lvl != null)
                                            Container(
                                              margin: const EdgeInsets.only(
                                                right: 6,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 5,
                                                    vertical: 1,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: _accentStart.withValues(
                                                  alpha: 0.1,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                'Lv$lvl',
                                                style: const TextStyle(
                                                  color: _accentStart,
                                                  fontSize: 9,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          Text(
                                            _timeAgo(
                                              c['created_at']?.toString(),
                                            ),
                                            style: TextStyle(
                                              color: textCaption,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        c['content'] ?? '',
                                        style: TextStyle(
                                          color: textSecondary,
                                          fontSize: 14,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              Divider(color: dividerColor, height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        style: TextStyle(color: textPrimary, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: "Write a comment...",
                          hintStyle: TextStyle(color: textCaption),
                          filled: true,
                          fillColor: iconBg,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: _posting ? null : _submit,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: _accentStart,
                          shape: BoxShape.circle,
                        ),
                        child: _posting
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.send_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
