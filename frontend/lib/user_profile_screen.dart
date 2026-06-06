import 'dart:convert';

import 'package:flutter/material.dart';

import '../services/community_api.dart';
import '../services/community_json.dart';
import '../widgets/community_post_card.dart';
import '../widgets/create_post_sheet.dart'; // for CommentsSheet
import '../widgets/follow_list_modal.dart';

// ─── Accent ───────────────────────────────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);
const _colorAmber = Color(0xFFF59E0B);
const _colorGreen = Color(0xFF10B981);

// ─── Palette ──────────────────────────────────────────────────────────────────
class _Palette {
  final Color scaffold, appBar, card, divider, iconBg;
  final Color textPrimary, textSecondary, textCaption;
  final bool isDark;

  const _Palette({
    required this.scaffold,
    required this.appBar,
    required this.card,
    required this.divider,
    required this.iconBg,
    required this.textPrimary,
    required this.textSecondary,
    required this.textCaption,
    required this.isDark,
  });

  factory _Palette.of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? _Palette._dark() : _Palette._light();
  }

  factory _Palette._dark() => const _Palette(
    scaffold: Color(0xFF0F0F14),
    appBar: Color(0xFF0F0F14),
    card: Color(0xFF1E1E2E),
    divider: Color(0x0FFFFFFF),
    iconBg: Color(0xFF252535),
    textPrimary: Color(0xDEFFFFFF),
    textSecondary: Color(0x99FFFFFF),
    textCaption: Color(0x55FFFFFF),
    isDark: true,
  );

  factory _Palette._light() => const _Palette(
    scaffold: Color(0xFFF5F5F7),
    appBar: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    divider: Color(0x14000000),
    iconBg: Color(0xFFF0F0F5),
    textPrimary: Color(0xFF111111),
    textSecondary: Color(0x99000000),
    textCaption: Color(0x55000000),
    isDark: false,
  );
}

// ─── Screen ───────────────────────────────────────────────────────────────────
class UserProfileScreen extends StatefulWidget {
  final String token;
  final int userId;

  /// اسم مبدئي يظهر في AppBar ريثما يحمّل البيانات
  final String? initialName;

  const UserProfileScreen({
    super.key,
    required this.token,
    required this.userId,
    this.initialName,
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _posts = [];
  bool _loading = true;
  String? _error;
  bool _following = false;
  bool _followLoading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    // جلب بروفايل المستخدم
    final result = await CommunityApi.fetchUserProfile(
      widget.token,
      widget.userId,
    );
    if (!mounted) return;

    if (!result.ok || result.data == null) {
      setState(() {
        _loading = false;
        _error = result.error ?? 'Could not load profile.';
      });
      return;
    }

    final data = result.data!;
    final profile = Map<String, dynamic>.from(data['user'] as Map? ?? {});
    final rawPosts = (data['posts'] as List?) ?? [];
    final posts = rawPosts
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    setState(() {
      _profile = profile;
      _posts = posts;
      _following = CommunityJson.asBool(profile['is_following']);
      _loading = false;
    });
  }

  Future<void> _toggleFollow() async {
    if (_followLoading) return;
    setState(() => _followLoading = true);

    final result = await CommunityApi.toggleFollow(
      widget.token,
      widget.userId,
      currentlyFollowing: _following,
    );
    if (!mounted) return;
    setState(() => _followLoading = false);

    if (result.data != null) {
      final nowFollowing = CommunityJson.asBool(result.data!['following']);
      final count = CommunityJson.asInt(result.data!['follower_count']);
      setState(() {
        _following = nowFollowing;
        if (_profile != null) {
          _profile!['is_following'] = nowFollowing;
          if (count > 0) _profile!['follower_count'] = count;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(nowFollowing ? 'Following' : 'Unfollowed'),
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error ?? 'Could not follow')),
      );
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final screenW = MediaQuery.sizeOf(context).width;
    final hPad = screenW > 640 ? (screenW - 600) / 2 : 20.0;

    return Scaffold(
      backgroundColor: p.scaffold,
      body: SafeArea(
        child: _loading
            ? Center(child: CircularProgressIndicator(color: _accentStart))
            : _error != null
            ? _ErrorView(palette: p, message: _error!, onRetry: _load)
            : CustomScrollView(
                slivers: [
                  // AppBar
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _AppBarDelegate(
                      palette: p,
                      name:
                          _profile?['name']?.toString() ??
                          widget.initialName ??
                          'Profile',
                      onBack: () => Navigator.maybePop(context),
                    ),
                  ),

                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(hPad, 24, hPad, 60),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // ── Profile header ────────────────────────────
                        _ProfileHeader(
                          palette: p,
                          profile: _profile!,
                          following: _following,
                          followLoading: _followLoading,
                          onFollow: _toggleFollow,
                        ),
                        const SizedBox(height: 24),

                        // ── Stats row ─────────────────────────────────
                        _StatsRow(
                          palette: p, 
                          profile: _profile!,
                          onFollowersTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (_) => FollowListModal(
                                token: widget.token,
                                userId: widget.userId,
                                isFollowers: true,
                              ),
                            );
                          },
                          onFollowingTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (_) => FollowListModal(
                                token: widget.token,
                                userId: widget.userId,
                                isFollowers: false,
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 28),

                        // ── Posts ─────────────────────────────────────
                        if (_posts.isNotEmpty) ...[
                          _SectionLabel(label: 'Posts', palette: p),
                          const SizedBox(height: 10),
                          ..._posts.asMap().entries.map((entry) {
                            final post = entry.value;
                            final postId = CommunityJson.asInt(post['post_id']);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: CommunityPostCard(
                                post: post,
                                isLiking: false,
                                onLike: () async {
                                  final data = await CommunityApi.toggleLike(
                                    widget.token,
                                    postId,
                                  );
                                  if (data != null && mounted) {
                                    setState(() {
                                      post['liked_by_me'] = data['liked'];
                                      post['like_count'] = data['like_count'];
                                    });
                                  }
                                },
                                onComment: () {
                                  showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (ctx) => CommentsSheet(
                                      token: widget.token,
                                      postId: postId,
                                      onCommentAdded: _load,
                                    ),
                                  );
                                },
                                // لا يقدر يحذف بوستات غيره
                                onDelete: null,
                                // Follow من هون مش مطلوب (موجود بالـ header)
                                showFollow: false,
                                isFollowing: false,
                                onFollow: () {},
                                cardColor: p.card,
                                dividerColor: p.divider,
                                textPrimary: p.textPrimary,
                                textSecondary: p.textSecondary,
                                textCaption: p.textCaption,
                                hasShadow: !p.isDark,
                              ),
                            );
                          }),
                        ] else
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 32),
                              child: Text(
                                'No posts yet.',
                                style: TextStyle(
                                  color: p.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                      ]),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

// ─── AppBar Delegate ──────────────────────────────────────────────────────────
class _AppBarDelegate extends SliverPersistentHeaderDelegate {
  final _Palette palette;
  final String name;
  final VoidCallback onBack;

  const _AppBarDelegate({
    required this.palette,
    required this.name,
    required this.onBack,
  });

  @override
  double get minExtent => 64;
  @override
  double get maxExtent => 64;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final p = palette;
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: p.appBar,
        border: Border(bottom: BorderSide(color: p.divider, width: 0.5)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          GestureDetector(
            onTap: onBack,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: p.iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.arrow_back_ios_new_rounded,
                color: p.textSecondary,
                size: 16,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Text(
            name,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_AppBarDelegate old) =>
      old.palette.isDark != palette.isDark || old.name != name;
}

// ─── Profile Header ───────────────────────────────────────────────────────────
class _ProfileHeader extends StatelessWidget {
  final _Palette palette;
  final Map<String, dynamic> profile;
  final bool following;
  final bool followLoading;
  final VoidCallback onFollow;

  const _ProfileHeader({
    required this.palette,
    required this.profile,
    required this.following,
    required this.followLoading,
    required this.onFollow,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final name = profile['name']?.toString() ?? 'User';
    final photo = profile['profile_image']?.toString();
    final letter = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final level = CommunityJson.asInt(profile['level']);
    final title = profile['level_title']?.toString() ?? '';
    final xp = CommunityJson.asInt(profile['xp_total']);
    final streak = CommunityJson.asInt(profile['streak_days']);
    final isOwn = CommunityJson.asBool(profile['is_own']);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.divider, width: 0.5),
        boxShadow: p.isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        children: [
          // Avatar
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_accentStart, _accentEnd],
              ),
            ),
            child: ClipOval(child: _buildAvatar(photo, letter)),
          ),
          const SizedBox(height: 14),

          Text(
            name,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),

          if (level > 0)
            Text(
              'Lv$level${title.isNotEmpty ? ' · $title' : ''}',
              style: TextStyle(color: p.textSecondary, fontSize: 13),
            ),
          const SizedBox(height: 4),

          if (xp > 0)
            Text(
              '$xp XP',
              style: TextStyle(
                color: _accentStart,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),

          if (streak > 0) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: _colorAmber.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    color: _colorAmber,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$streak day streak',
                    style: const TextStyle(
                      color: _colorAmber,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (profile['goal'] != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.flag_outlined,
                    color: Color(0xFFF59E0B),
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _goalLabel(profile['goal']?.toString()),
                    style: const TextStyle(
                      color: Color(0xFFF59E0B),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Follow / Following button — لا يظهر لو هو حسابك
          if (!isOwn)
            SizedBox(
              width: double.infinity,
              height: 44,
              child: following
                  ? OutlinedButton.icon(
                      onPressed: followLoading ? null : onFollow,
                      icon: followLoading
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _accentStart,
                              ),
                            )
                          : const Icon(Icons.person_remove_rounded, size: 16),
                      label: const Text('Following'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _accentStart,
                        side: const BorderSide(color: _accentStart),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    )
                  : FilledButton.icon(
                      onPressed: followLoading ? null : onFollow,
                      icon: followLoading
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.person_add_rounded, size: 16),
                      label: const Text('Follow'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _accentStart,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
            ),
        ],
      ),
    );
  }

  String _goalLabel(String? g) {
    switch (g) {
      case 'lose_weight':
        return 'Lose weight';
      case 'gain_weight':
        return 'Gain weight';
      case 'maintain':
        return 'Maintain';
      default:
        return '—';
    }
  }

  Widget _buildAvatar(String? photo, String letter) {
    if (photo != null && photo.startsWith('data:')) {
      try {
        return Image.memory(
          base64Decode(photo.split(',').last),
          width: 84,
          height: 84,
          fit: BoxFit.cover,
        );
      } catch (_) {}
    }
    return Container(
      width: 84,
      height: 84,
      color: Colors.transparent,
      child: Center(
        child: Text(
          letter,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 32,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

// ─── Stats Row (followers / following / posts) ────────────────────────────────
class _StatsRow extends StatelessWidget {
  final _Palette palette;
  final Map<String, dynamic> profile;
  final VoidCallback? onFollowersTap;
  final VoidCallback? onFollowingTap;

  const _StatsRow({
    required this.palette, 
    required this.profile,
    this.onFollowersTap,
    this.onFollowingTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final followers = CommunityJson.asInt(profile['follower_count']);
    final following = CommunityJson.asInt(profile['following_count']);
    final postsCount = CommunityJson.asInt(profile['post_count']);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.divider, width: 0.5),
      ),
      child: Row(
        children: [
          _StatCell(palette: p, value: '$postsCount', label: 'Posts'),
          _Divider(palette: p),
          _StatCell(palette: p, value: '$followers', label: 'Followers', onTap: onFollowersTap),
          _Divider(palette: p),
          _StatCell(palette: p, value: '$following', label: 'Following', onTap: onFollowingTap),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final _Palette palette;
  final String value, label;
  final VoidCallback? onTap;
  const _StatCell({
    required this.palette,
    required this.value,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(label, style: TextStyle(color: p.textSecondary, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  final _Palette palette;
  const _Divider({required this.palette});
  @override
  Widget build(BuildContext context) =>
      Container(width: 0.5, height: 36, color: palette.divider);
}

// ─── Section label ────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  final _Palette palette;
  const _SectionLabel({required this.label, required this.palette});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4),
    child: Text(
      label.toUpperCase(),
      style: TextStyle(
        color: palette.textCaption,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
      ),
    ),
  );
}

// ─── Error View ───────────────────────────────────────────────────────────────
class _ErrorView extends StatelessWidget {
  final _Palette palette;
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({
    required this.palette,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.cloud_off_rounded, color: p.textCaption, size: 40),
          const SizedBox(height: 12),
          Text(
            message,
            style: TextStyle(color: p.textSecondary, fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
            style: FilledButton.styleFrom(
              backgroundColor: _accentStart,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
