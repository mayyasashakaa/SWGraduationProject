import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/profile_api.dart';
import '../services/community_api.dart';
import '../widgets/profile_avatar.dart';
import 'widgets/community_post_card.dart';

import 'widgets/follow_list_modal.dart';
import 'user_info_screen.dart';
import 'community_screen.dart';
import 'widgets/create_post_sheet.dart';

// ─── Accent (same as SettingsScreen / AiCoachScreen) ─────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);

// ─── Palette (identical to SettingsScreen) ───────────────────────────────────
class _Palette {
  final Color scaffold;
  final Color appBar;
  final Color card;
  final Color divider;
  final Color iconBg;
  final Color textPrimary;
  final Color textSecondary;
  final Color textCaption;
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

class ProfileScreen extends StatefulWidget {
  final String token;

  const ProfileScreen({super.key, required this.token});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _user;
  bool _loading = true;
  bool _uploading = false;
  String? _error;

  List<dynamic> _myPosts = [];
  bool _loadingPosts = true;
  bool _didLoad = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_didLoad) _load();
    _didLoad = true;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadingPosts = true;
      _error = null;
    });

    final u = await ProfileApi.fetchUser(widget.token);
    if (!mounted) return;

    if (u == null) {
      setState(() {
        _loading = false;
        _error = 'Could not load profile';
      });
      return;
    }

    setState(() {
      _user = u;
      _loading = false;
    });
    // getUserData returns the raw DB row: primary key is 'user_id', not 'id'.
    final rawUid = u['user_id'] ?? u['id'];
    final uid = rawUid is int ? rawUid : int.tryParse(rawUid?.toString() ?? '');
    if (uid != null && uid > 0) {
      final statsResult = await CommunityApi.fetchUserProfile(
        widget.token,
        uid,
      );
      if (mounted && statsResult.ok && statsResult.data != null) {
        final profileData = statsResult.data!['user'] as Map<String, dynamic>?;
        if (profileData != null) {
          setState(() {
            _user!['follower_count'] = profileData['follower_count'] ?? 0;
            _user!['following_count'] = profileData['following_count'] ?? 0;
            _user!['post_count'] = profileData['post_count'] ?? 0;
          });
        }
      }
    }
    final posts = await CommunityApi.fetchMyPosts(widget.token);
    if (mounted) {
      setState(() {
        _myPosts = posts ?? [];
        _loadingPosts = false;
      });
    }
  }

  // ── Photo helpers ──────────────────────────────────────────────────────────

  Future<void> _pickAndUpload(ImageSource source) async {
    Navigator.pop(context);
    final picker = ImagePicker();
    final x = await picker.pickImage(
      source: source,
      maxWidth: 900,
      maxHeight: 900,
      imageQuality: 85,
    );
    if (x == null || !mounted) return;
    setState(() => _uploading = true);
    try {
      final bytes = await x.readAsBytes();
      if (bytes.length > 600000) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Image is too large')));
        }
        return;
      }
      final ok = await ProfileApi.updateProfileImage(
        widget.token,
        'data:image/jpeg;base64,${base64Encode(bytes)}',
      );
      if (!mounted) return;
      if (ok) {
        await _load();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profile photo updated')),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _removePhoto() async {
    Navigator.pop(context);
    setState(() => _uploading = true);
    try {
      final ok = await ProfileApi.updateProfileImage(widget.token, '');
      if (!mounted) return;
      if (ok) {
        await _load();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Photo removed')));
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _showPhotoSheet(_Palette p) {
    final hasPhoto = (_user?['profile_image']?.toString() ?? '').isNotEmpty;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _PhotoSheet(
        palette: p,
        hasPhoto: hasPhoto,
        onGallery: () => _pickAndUpload(ImageSource.gallery),
        onCamera: () => _pickAndUpload(ImageSource.camera),
        onRemove: _removePhoto,
      ),
    );
  }

  void _showCreatePostSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CreatePostSheet(
        token: widget.token,
        onPosted: () {
          Navigator.pop(ctx);
          _load();
        },
      ),
    );
  }

  void _showEditNameDialog(_Palette p) {
    final ctrl = TextEditingController(text: _user?['name']?.toString() ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        title: Text('Edit Name', style: TextStyle(color: p.textPrimary)),
        content: TextField(
          controller: ctrl,
          style: TextStyle(color: p.textPrimary),
          decoration: InputDecoration(
            hintText: 'Your name',
            hintStyle: TextStyle(color: p.textCaption),
            filled: true,
            fillColor: p.iconBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
          ),
          FilledButton(
            onPressed: () async {
              final name = ctrl.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(ctx);
              final ok = await ProfileApi.updateName(widget.token, name);
              if (ok && mounted) {
                await _load();
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Name updated ✓')));
              }
            },
            style: FilledButton.styleFrom(backgroundColor: _accentStart),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);

    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW > 640;
    final hPad = isWide ? (screenW - 600) / 2 : 20.0;

    return Scaffold(
      backgroundColor: p.scaffold,
      body: SafeArea(
        child: _loading
            ? Center(child: CircularProgressIndicator(color: _accentStart))
            : _error != null
            ? _ErrorView(message: _error!, onRetry: _load, palette: p)
            : CustomScrollView(
                slivers: [
                  // ── AppBar ──────────────────────────────────────────
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _SliverAppBarDelegate(
                      palette: p,
                      onBack: () => Navigator.maybePop(context),
                    ),
                  ),

                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(hPad, 24, hPad, 48),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // ── Avatar card ───────────────────────────────
                        _AvatarCard(
                          palette: p,
                          user: _user!,
                          uploading: _uploading,
                          onPhotoTap: () => _showPhotoSheet(p),
                          onEditName: () => _showEditNameDialog(p),
                          token: widget.token,
                          onFollowersTap: () => showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (_) => FollowListModal(
                              token: widget.token,
                              userId: _user?['user_id'] ?? _user?['id'],
                              isFollowers: true,
                            ),
                          ),
                          onFollowingTap: () => showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (_) => FollowListModal(
                              token: widget.token,
                              userId: _user?['user_id'] ?? _user?['id'],
                              isFollowers: false,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // ── Stats grid ────────────────────────────────
                        _SectionLabel(label: 'Fitness stats', palette: p),
                        const SizedBox(height: 10),
                        _StatsGrid(palette: p, user: _user!),
                        const SizedBox(height: 28),

                        // ── Edit button ───────────────────────────────
                        _EditProfileButton(
                          palette: p,
                          onTap: () async {
                            final email = _user?['email']?.toString() ?? '';
                            final saved = await Navigator.push<bool>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => UserInfoScreen(
                                  email: email,
                                  token: widget.token,
                                  isOnboarding: false,
                                ),
                              ),
                            );
                            if (saved == true && mounted) await _load();
                          },
                        ),

                        // ── My Posts ──────────────────────────────────
                        const SizedBox(height: 32),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _SectionLabel(label: 'My Posts', palette: p),
                              ],
                            ),
                            GestureDetector(
                              onTap: _showCreatePostSheet,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _accentStart.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.edit_rounded,
                                      color: _accentStart,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 5),
                                    const Text(
                                      'New Post',
                                      style: TextStyle(
                                        color: _accentStart,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (_loadingPosts)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: CircularProgressIndicator(
                                color: _accentStart,
                              ),
                            ),
                          )
                        else if (_myPosts.isEmpty)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              child: Text(
                                "You haven't posted anything yet.",
                                style: TextStyle(
                                  color: p.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          )
                        else
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _myPosts.length,
                            itemBuilder: (_, i) {
                              final post = _myPosts[i];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: CommunityPostCard(
                                  post: post,
                                  isLiking: false,
                                  onLike: () async {
                                    // toggle like
                                    final data = await CommunityApi.toggleLike(
                                      widget.token,
                                      post['post_id'],
                                    );
                                    if (data != null && mounted) {
                                      setState(() {
                                        post['liked_by_me'] = data['liked'];
                                        post['like_count'] = data['like_count'];
                                      });
                                    }
                                  },
                                  onDelete: () async {
                                    final ok = await CommunityApi.deletePost(
                                      widget.token,
                                      post['post_id'],
                                    );
                                    if (ok && mounted) {
                                      setState(() {
                                        _myPosts.removeAt(i);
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
                                        postId: post['post_id'],
                                        onCommentAdded: () {
                                          _load();
                                        },
                                      ),
                                    );
                                  },
                                  onAvatarTap: () {},
                                  cardColor: p.card,
                                  dividerColor: p.divider,
                                  textPrimary: p.textPrimary,
                                  textSecondary: p.textSecondary,
                                  textCaption: p.textCaption,
                                  hasShadow: !p.isDark,
                                ),
                              );
                            },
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

// ─── Sliver AppBar ────────────────────────────────────────────────────────────

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final _Palette palette;
  final VoidCallback onBack;

  const _SliverAppBarDelegate({required this.palette, required this.onBack});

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
            'My Profile',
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
  bool shouldRebuild(_SliverAppBarDelegate old) =>
      old.palette.isDark != palette.isDark;
}

// ─── Avatar card ──────────────────────────────────────────────────────────────

class _AvatarCard extends StatelessWidget {
  final _Palette palette;
  final Map<String, dynamic> user;
  final bool uploading;
  final VoidCallback onPhotoTap;
  final VoidCallback onEditName;
  final String token;
  final VoidCallback? onFollowersTap;
  final VoidCallback? onFollowingTap;

  const _AvatarCard({
    required this.palette,
    required this.user,
    required this.uploading,
    required this.onPhotoTap,
    required this.onEditName,
    required this.token,
    this.onFollowersTap,
    this.onFollowingTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final name = user['name']?.toString() ?? 'Athlete';
    final email = user['email']?.toString() ?? '';
    final photo = user['profile_image']?.toString();
    final letter = name.isNotEmpty ? name[0].toUpperCase() : '?';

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
          // Avatar + camera button
          Stack(
            children: [
              Hero(
                tag: 'profile_avatar',
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_accentStart, _accentEnd],
                    ),
                  ),
                  child: ProfileAvatar(
                    profileImageDataUrl: photo,
                    radius: 45,
                    letter: letter,
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: GestureDetector(
                  onTap: uploading ? null : onPhotoTap,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _accentStart,
                      border: Border.all(color: p.card, width: 2),
                    ),
                    child: uploading
                        ? const Padding(
                            padding: EdgeInsets.all(6),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.camera_alt_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Name
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                name,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onEditName,
                child: Icon(Icons.edit_rounded, color: p.textCaption, size: 16),
              ),
            ],
          ),
          const SizedBox(height: 4),

          // Email
          Text(email, style: TextStyle(color: p.textSecondary, fontSize: 13)),
          const SizedBox(height: 14),

          // Role badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: _accentStart.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Active Member',
              style: TextStyle(
                color: _accentEnd.withValues(alpha: 0.9),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _FollowStatsRow(
            palette: p,
            user: user,
            onFollowersTap: onFollowersTap,
            onFollowingTap: onFollowingTap,
          ),
        ],
      ),
    );
  }
}

// ─── Section label ────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String label;
  final _Palette palette;

  const _SectionLabel({required this.label, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Padding(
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
}

// ─── Stats grid ───────────────────────────────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  final _Palette palette;
  final Map<String, dynamic> user;

  const _StatsGrid({required this.palette, required this.user});

  @override
  Widget build(BuildContext context) {
    String goalLabel(String? g) => switch (g) {
      'lose_weight' => 'Lose weight',
      'gain_weight' => 'Gain weight',
      'maintain' => 'Maintain',
      _ => '—',
    };

    final stats = [
      _StatItem(
        Icons.cake_outlined,
        const Color(0xFF7C6EFA),
        'Age',
        user['age']?.toString() ?? '—',
      ),
      _StatItem(
        Icons.height_rounded,
        const Color(0xFF06B6D4),
        'Height',
        '${user["height"] ?? "—"} cm',
      ),
      _StatItem(
        Icons.monitor_weight_outlined,
        const Color(0xFF10B981),
        'Weight',
        '${user["weight"] ?? "—"} kg',
      ),
      _StatItem(
        Icons.flag_outlined,
        const Color(0xFFF59E0B),
        'Goal',
        goalLabel(user['goal']?.toString()),
      ),
      _StatItem(
        Icons.track_changes_rounded,
        const Color(0xFFEF4444),
        'Target',
        '${user["target_weight"] ?? "—"} kg',
      ),
      _StatItem(
        Icons.directions_walk_rounded,
        const Color(0xFF7C6EFA),
        'Steps goal',
        user['daily_steps_goal']?.toString() ?? '—',
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth > 500 ? 3 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: stats.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: constraints.maxWidth > 500 ? 1.3 : 1.6,
          ),
          itemBuilder: (_, i) => _StatCard(palette: palette, item: stats[i]),
        );
      },
    );
  }
}

class _StatItem {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _StatItem(this.icon, this.color, this.label, this.value);
}

class _StatCard extends StatelessWidget {
  final _Palette palette;
  final _StatItem item;

  const _StatCard({required this.palette, required this.item});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.divider, width: 0.5),
        boxShadow: p.isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(item.icon, color: item.color, size: 18),
          ),
          const Spacer(),
          Text(
            item.label,
            style: TextStyle(
              color: p.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            item.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Edit profile button ──────────────────────────────────────────────────────

class _EditProfileButton extends StatelessWidget {
  final _Palette palette;
  final VoidCallback onTap;

  const _EditProfileButton({required this.palette, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 54,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_accentStart, _accentEnd],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: _accentStart.withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.edit_rounded, color: Colors.white, size: 18),
            SizedBox(width: 10),
            Text(
              'Update fitness profile',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Photo bottom sheet ───────────────────────────────────────────────────────

class _PhotoSheet extends StatelessWidget {
  final _Palette palette;
  final bool hasPhoto;
  final VoidCallback onGallery;
  final VoidCallback onCamera;
  final VoidCallback onRemove;

  const _PhotoSheet({
    required this.palette,
    required this.hasPhoto,
    required this.onGallery,
    required this.onCamera,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: p.divider, width: 0.5)),
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // handle bar
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: p.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            _SheetTile(
              palette: p,
              icon: Icons.photo_library_rounded,
              iconColor: _accentStart,
              label: 'Choose from gallery',
              onTap: onGallery,
            ),
            const SizedBox(height: 10),
            _SheetTile(
              palette: p,
              icon: Icons.camera_alt_rounded,
              iconColor: const Color(0xFF06B6D4),
              label: 'Take a photo',
              onTap: onCamera,
            ),
            if (hasPhoto) ...[
              const SizedBox(height: 10),
              _SheetTile(
                palette: p,
                icon: Icons.delete_outline_rounded,
                iconColor: const Color(0xFFEF4444),
                label: 'Remove photo',
                onTap: onRemove,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SheetTile extends StatelessWidget {
  final _Palette palette;
  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;

  const _SheetTile({
    required this.palette,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: p.iconBg,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 14),
              Text(
                label,
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Error view ───────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final _Palette palette;

  const _ErrorView({
    required this.message,
    required this.onRetry,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline_rounded, color: p.textSecondary, size: 48),
          const SizedBox(height: 12),
          Text(message, style: TextStyle(color: p.textSecondary, fontSize: 14)),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onRetry,
            style: FilledButton.styleFrom(backgroundColor: _accentStart),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _FollowStatsRow extends StatelessWidget {
  final _Palette palette;
  final Map<String, dynamic> user;
  final VoidCallback? onFollowersTap;
  final VoidCallback? onFollowingTap;

  const _FollowStatsRow({
    required this.palette,
    required this.user,
    this.onFollowersTap,
    this.onFollowingTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final followers = (user['follower_count'] as num?)?.toInt() ?? 0;
    final following = (user['following_count'] as num?)?.toInt() ?? 0;
    final posts = (user['post_count'] as num?)?.toInt() ?? 0;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _FollowStat(palette: p, value: '$posts', label: 'Posts'),
        _FollowDivider(palette: p),
        _FollowStat(
          palette: p,
          value: '$followers',
          label: 'Followers',
          onTap: onFollowersTap,
        ),
        _FollowDivider(palette: p),
        _FollowStat(
          palette: p,
          value: '$following',
          label: 'Following',
          onTap: onFollowingTap,
        ),
      ],
    );
  }
}

class _FollowStat extends StatelessWidget {
  final _Palette palette;
  final String value, label;
  final VoidCallback? onTap;
  const _FollowStat({
    required this.palette,
    required this.value,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(color: p.textSecondary, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _FollowDivider extends StatelessWidget {
  final _Palette palette;
  const _FollowDivider({required this.palette});
  @override
  Widget build(BuildContext context) =>
      Container(width: 0.5, height: 28, color: palette.divider);
}
