import 'package:flutter/material.dart';
import '../services/community_api.dart';
import '../user_profile_screen.dart';

// ─── Accent (same as UserProfileScreen) ──────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);

// ─── Palette ──────────────────────────────────────────────────────────────────
class _Palette {
  final Color scaffold, card, divider, iconBg;
  final Color textPrimary, textSecondary, textCaption;
  final bool isDark;

  const _Palette({
    required this.scaffold,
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
    card: Color(0xFFFFFFFF),
    divider: Color(0x14000000),
    iconBg: Color(0xFFF0F0F5),
    textPrimary: Color(0xFF111111),
    textSecondary: Color(0x99000000),
    textCaption: Color(0x55000000),
    isDark: false,
  );
}

class FollowListModal extends StatefulWidget {
  final String token;
  final int userId;
  final bool isFollowers;
  final VoidCallback? onFollowChanged;

  const FollowListModal({
    super.key,
    required this.token,
    required this.userId,
    required this.isFollowers,
    this.onFollowChanged,
  });

  @override
  State<FollowListModal> createState() => _FollowListModalState();
}

class _FollowListModalState extends State<FollowListModal> {
  bool _isLoading = true;
  String? _error;
  List<dynamic> _users = [];

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final res = widget.isFollowers
        ? await CommunityApi.fetchFollowers(widget.token, widget.userId)
        : await CommunityApi.fetchFollowing(widget.token, widget.userId);

    if (!mounted) return;

    if (res.ok) {
      setState(() {
        _users = res.data ?? [];
        _isLoading = false;
      });
    } else {
      setState(() {
        _error = res.error ?? "Failed to load list.";
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleFollow(int index) async {
    final u = _users[index];
    final uid = u['user_id'] as int;
    final currentlyFollowing = u['is_following'] == true;

    setState(() {
      _users[index]['is_following'] = !currentlyFollowing;
    });

    final res = await CommunityApi.toggleFollow(
      widget.token,
      uid,
      currentlyFollowing: currentlyFollowing,
    );

    if (!mounted) return;

    if (res.error != null) {
      setState(() {
        _users[index]['is_following'] = currentlyFollowing;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(res.error!)));
    } else {
      if (widget.onFollowChanged != null) widget.onFollowChanged!();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final title = widget.isFollowers ? "Followers" : "Following";

    return Container(
      height: MediaQuery.sizeOf(context).height * 0.75,
      decoration: BoxDecoration(
        color: p.scaffold,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // ── Handle bar ──────────────────────────────────────────────
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: p.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // ── Title row ───────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                // Back / close button — same style as UserProfileScreen AppBar
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: p.iconBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      color: p.textSecondary,
                      size: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Text(
                  title,
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ── Divider ─────────────────────────────────────────────────
          Container(height: 0.5, color: p.divider),

          // ── List ────────────────────────────────────────────────────
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: _accentStart))
                : _error != null
                ? _ErrorState(
                    palette: p,
                    message: _error!,
                    onRetry: _fetchUsers,
                  )
                : _users.isEmpty
                ? _EmptyState(palette: p, isFollowers: widget.isFollowers)
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    itemCount: _users.length,
                    itemBuilder: (context, i) {
                      final u = _users[i];
                      final uid = u['user_id'] as int;
                      final isFollowing = u['is_following'] == true;
                      final name = u['name']?.toString() ?? 'Unknown';
                      final level = u['level'] ?? 1;
                      final photo = u['profile_image']?.toString();
                      final letter = name.isNotEmpty
                          ? name[0].toUpperCase()
                          : '?';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: GestureDetector(
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => UserProfileScreen(
                                  token: widget.token,
                                  userId: uid,
                                ),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: p.card,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: p.divider, width: 0.5),
                              boxShadow: p.isDark
                                  ? null
                                  : [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.04,
                                        ),
                                        blurRadius: 8,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                            ),
                            child: Row(
                              children: [
                                // Avatar
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [_accentStart, _accentEnd],
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: photo != null
                                        ? Image.network(
                                            photo,
                                            width: 46,
                                            height: 46,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                _AvatarLetter(letter: letter),
                                          )
                                        : _AvatarLetter(letter: letter),
                                  ),
                                ),
                                const SizedBox(width: 14),

                                // Name + level
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        style: TextStyle(
                                          color: p.textPrimary,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Level $level',
                                        style: TextStyle(
                                          color: p.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Follow button
                                GestureDetector(
                                  onTap: () => _toggleFollow(i),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isFollowing
                                          ? Colors.transparent
                                          : _accentStart,
                                      borderRadius: BorderRadius.circular(12),
                                      border: isFollowing
                                          ? Border.all(
                                              color: _accentStart,
                                              width: 1.5,
                                            )
                                          : null,
                                    ),
                                    child: Text(
                                      isFollowing ? 'Following' : 'Follow',
                                      style: TextStyle(
                                        color: isFollowing
                                            ? _accentStart
                                            : Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// ─── Avatar Letter ────────────────────────────────────────────────────────────
class _AvatarLetter extends StatelessWidget {
  final String letter;
  const _AvatarLetter({required this.letter});

  @override
  Widget build(BuildContext context) => Center(
    child: Text(
      letter,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

// ─── Empty State ──────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final _Palette palette;
  final bool isFollowers;
  const _EmptyState({required this.palette, required this.isFollowers});

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          isFollowers
              ? Icons.people_outline_rounded
              : Icons.person_search_rounded,
          color: palette.textCaption,
          size: 44,
        ),
        const SizedBox(height: 12),
        Text(
          isFollowers ? 'No followers yet' : 'Not following anyone yet',
          style: TextStyle(color: palette.textSecondary, fontSize: 14),
        ),
      ],
    ),
  );
}

// ─── Error State ──────────────────────────────────────────────────────────────
class _ErrorState extends StatelessWidget {
  final _Palette palette;
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({
    required this.palette,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.cloud_off_rounded, color: palette.textCaption, size: 40),
        const SizedBox(height: 12),
        Text(
          message,
          style: TextStyle(color: palette.textSecondary, fontSize: 14),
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
