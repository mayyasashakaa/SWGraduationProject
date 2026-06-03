import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/community_api.dart';
import '../theme/finesse_brand.dart';
import '../widgets/community_post_card.dart';
import '../widgets/profile_avatar.dart';

// ─── Accent (shared across the app) ──────────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);
const _colorAmber = Color(0xFFF59E0B);
const _colorTeal = Color(0xFF06B6D4);
const _colorGreen = Color(0xFF10B981);
const _colorRed = Color(0xFFEF4444);
const _colorGold = Color(0xFFFFD700);
const _colorSilver = Color(0xFFC0C0C0);
const _colorBronze = Color(0xFFCD7F32);

// ─── Palette (identical to other screens) ────────────────────────────────────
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
class CommunityScreen extends StatefulWidget {
  final String token;
  const CommunityScreen({super.key, required this.token});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen>
    with TickerProviderStateMixin {
  late final TabController _tabCtrl;
  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;

  // Feed state
  List<Map<String, dynamic>> _posts = [];
  bool _feedLoading = true;
  String? _feedError;
  int _feedPage = 1;
  int _feedTotalPages = 1;

  // Leaderboard state
  List<Map<String, dynamic>> _board = [];
  Map<String, dynamic>? _myRank;
  bool _boardLoading = true;
  String? _boardError;

  // Like animation tracking
  final Set<int> _likingPosts = {};

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _loadFeed();
    _loadLeaderboard();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  // ── Feed API ──────────────────────────────────────────────────────────────
  Future<void> _loadFeed({int page = 1}) async {
    setState(() {
      _feedLoading = true;
      _feedError = null;
    });
    final data = await CommunityApi.fetchFeed(widget.token, page: page);
    if (!mounted) return;
    if (data == null) {
      setState(() {
        _feedLoading = false;
        _feedError = 'Could not load community feed.';
      });
      return;
    }
    final rawPosts = (data['posts'] as List?) ?? [];
    setState(() {
      _posts = rawPosts
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      _feedPage = (data['page'] as num?)?.toInt() ?? 1;
      _feedTotalPages = (data['totalPages'] as num?)?.toInt() ?? 1;
      _feedLoading = false;
    });
    _fadeCtrl.forward(from: 0);
  }

  Future<void> _toggleLike(int postId) async {
    setState(() => _likingPosts.add(postId));
    final result = await CommunityApi.toggleLike(widget.token, postId);
    if (!mounted) return;
    setState(() => _likingPosts.remove(postId));
    if (result != null) {
      setState(() {
        for (int i = 0; i < _posts.length; i++) {
          if (_posts[i]['post_id'] == postId) {
            _posts[i]['liked_by_me'] = result['liked'] == true;
            _posts[i]['like_count'] = result['like_count'] ?? 0;
          }
        }
      });
    }
  }

  Future<void> _deletePost(int postId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete post?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: _colorRed),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    final ok = await CommunityApi.deletePost(widget.token, postId);
    if (ok && mounted) {
      await _loadFeed(page: _feedPage);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Post deleted')));
      }
    }
  }

  // ── Leaderboard API ───────────────────────────────────────────────────────
  Future<void> _loadLeaderboard() async {
    setState(() {
      _boardLoading = true;
      _boardError = null;
    });
    final data = await CommunityApi.fetchLeaderboard(widget.token);
    if (!mounted) return;
    if (data == null) {
      setState(() {
        _boardLoading = false;
        _boardError = 'Could not load leaderboard.';
      });
      return;
    }
    setState(() {
      _board = ((data['board'] as List?) ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      _myRank = data['myRank'] != null
          ? Map<String, dynamic>.from(data['myRank'] as Map)
          : null;
      _boardLoading = false;
    });
  }

  // ── Create Post ───────────────────────────────────────────────────────────
  void _showCreatePostSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _CreatePostSheet(
        token: widget.token,
        onPosted: () {
          Navigator.pop(ctx);
          _loadFeed();
        },
      ),
    );
  }

  // ── Comments Sheet ──────────────────────────────────────────────────────────
  void _showCommentsSheet(int postId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CommentsSheet(
        token: widget.token,
        postId: postId,
        onCommentAdded: () {
          _loadFeed(page: 1);
        },
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW > 640;
    final hPad = isWide ? (screenW - 600) / 2 : 16.0;

    return Scaffold(
      backgroundColor: p.scaffold,
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreatePostSheet,
        backgroundColor: _accentStart,
        foregroundColor: Colors.white,
        elevation: 4,
        child: const Icon(Icons.edit_rounded),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── AppBar ──────────────────────────────────────────────────
            _CommunityAppBar(palette: p, tabController: _tabCtrl),

            // ── Content ─────────────────────────────────────────────────
            Expanded(
              child: TabBarView(
                controller: _tabCtrl,
                children: [
                  // ── Feed Tab ───────────────────────────────────────────
                  _feedLoading
                      ? Center(
                          child: CircularProgressIndicator(color: _accentStart),
                        )
                      : _feedError != null
                      ? _ErrorView(
                          palette: p,
                          message: _feedError!,
                          onRetry: _loadFeed,
                        )
                      : _posts.isEmpty
                      ? _EmptyFeedView(palette: p)
                      : RefreshIndicator(
                          onRefresh: () => _loadFeed(page: 1),
                          color: _accentStart,
                          child: FadeTransition(
                            opacity: _fadeAnim,
                            child: ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: EdgeInsets.fromLTRB(hPad, 16, hPad, 100),
                              itemCount: _posts.length,
                              itemBuilder: (_, i) => Padding(
                                padding: const EdgeInsets.only(bottom: 14),
                                child: CommunityPostCard(
                                  post: _posts[i],
                                  isLiking: _likingPosts.contains(
                                    _posts[i]['post_id'],
                                  ),
                                  onLike: () =>
                                      _toggleLike(_posts[i]['post_id']),
                                  onDelete: () =>
                                      _deletePost(_posts[i]['post_id']),
                                  onComment: () =>
                                      _showCommentsSheet(_posts[i]['post_id']),
                                  cardColor: p.card,
                                  dividerColor: p.divider,
                                  textPrimary: p.textPrimary,
                                  textSecondary: p.textSecondary,
                                  textCaption: p.textCaption,
                                  hasShadow: !p.isDark,
                                ),
                              ),
                            ),
                          ),
                        ),

                  // ── Leaderboard Tab ────────────────────────────────────
                  _boardLoading
                      ? Center(
                          child: CircularProgressIndicator(color: _accentStart),
                        )
                      : _boardError != null
                      ? _ErrorView(
                          palette: p,
                          message: _boardError!,
                          onRetry: _loadLeaderboard,
                        )
                      : RefreshIndicator(
                          onRefresh: _loadLeaderboard,
                          color: _accentStart,
                          child: _LeaderboardView(
                            palette: p,
                            hPad: hPad,
                            board: _board,
                            myRank: _myRank,
                          ),
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── AppBar ───────────────────────────────────────────────────────────────────
class _CommunityAppBar extends StatelessWidget {
  final _Palette palette;
  final TabController tabController;

  const _CommunityAppBar({required this.palette, required this.tabController});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      decoration: BoxDecoration(
        color: p.appBar,
        border: Border(bottom: BorderSide(color: p.divider, width: 0.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: SizedBox(
              height: 64,
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.maybePop(context),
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
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _accentStart.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.people_rounded,
                      color: _accentStart,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Community',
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
          ),
          TabBar(
            controller: tabController,
            indicatorColor: _accentStart,
            indicatorWeight: 2.5,
            indicatorSize: TabBarIndicatorSize.label,
            dividerColor: Colors.transparent,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 14,
            ),
            labelColor: _accentStart,
            unselectedLabelColor: p.textSecondary,
            tabs: const [
              Tab(text: 'Feed'),
              Tab(text: 'Leaderboard'),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Create Post Sheet ────────────────────────────────────────────────────────
class _CreatePostSheet extends StatefulWidget {
  final String token;
  final VoidCallback onPosted;

  const _CreatePostSheet({required this.token, required this.onPosted});

  @override
  State<_CreatePostSheet> createState() => _CreatePostSheetState();
}

class _CreatePostSheetState extends State<_CreatePostSheet> {
  final _textCtrl = TextEditingController();
  String _postType = 'general';
  String? _imageBase64;
  bool _posting = false;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 75,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    final ext = picked.path.split('.').last.toLowerCase();
    final mime = ext == 'png' ? 'image/png' : 'image/jpeg';
    setState(() {
      _imageBase64 = 'data:$mime;base64,${base64Encode(bytes)}';
    });
  }

  Future<void> _submit() async {
    if (_textCtrl.text.trim().isEmpty && _imageBase64 == null) return;
    setState(() => _posting = true);
    final ok = await CommunityApi.createPost(
      widget.token,
      content: _textCtrl.text.trim().isNotEmpty ? _textCtrl.text.trim() : null,
      imageUrl: _imageBase64,
      postType: _postType,
    );
    if (!mounted) return;
    setState(() => _posting = false);
    if (ok) {
      widget.onPosted();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not create post. Try again.')),
      );
    }
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final bottom = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      margin: EdgeInsets.only(bottom: bottom),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title
              Text(
                'Share with the community',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 16),

              // Post type selector
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _TypeChip(
                      label: 'General',
                      icon: Icons.article_rounded,
                      color: _accentStart,
                      selected: _postType == 'general',
                      onTap: () => setState(() => _postType = 'general'),
                    ),
                    const SizedBox(width: 8),
                    _TypeChip(
                      label: 'Achievement',
                      icon: Icons.emoji_events_rounded,
                      color: _colorAmber,
                      selected: _postType == 'achievement',
                      onTap: () => setState(() => _postType = 'achievement'),
                    ),
                    const SizedBox(width: 8),
                    _TypeChip(
                      label: 'Transformation',
                      icon: Icons.compare_rounded,
                      color: _colorTeal,
                      selected: _postType == 'transformation',
                      onTap: () => setState(() => _postType = 'transformation'),
                    ),
                    const SizedBox(width: 8),
                    _TypeChip(
                      label: 'Workout',
                      icon: Icons.fitness_center_rounded,
                      color: _colorGreen,
                      selected: _postType == 'workout',
                      onTap: () => setState(() => _postType = 'workout'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Text input
              TextField(
                controller: _textCtrl,
                maxLines: 4,
                minLines: 2,
                style: TextStyle(color: p.textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  hintText: "What's on your mind?",
                  hintStyle: TextStyle(color: p.textCaption),
                  filled: true,
                  fillColor: p.iconBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Image preview / picker
              if (_imageBase64 != null)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(
                        base64Decode(_imageBase64!.split(',').last),
                        height: 150,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: GestureDetector(
                        onTap: () => setState(() => _imageBase64 = null),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

              const SizedBox(height: 12),

              // Bottom row
              Row(
                children: [
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: p.iconBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.image_rounded,
                            color: _accentStart,
                            size: 18,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Photo',
                            style: TextStyle(
                              color: p.textSecondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    height: 40,
                    child: FilledButton(
                      onPressed: _posting ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: _accentStart,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _posting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Post',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Type Chip ────────────────────────────────────────────────────────────────
class _TypeChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  const _TypeChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? color : color.withValues(alpha: 0.25),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Leaderboard View ─────────────────────────────────────────────────────────
class _LeaderboardView extends StatelessWidget {
  final _Palette palette;
  final double hPad;
  final List<Map<String, dynamic>> board;
  final Map<String, dynamic>? myRank;

  const _LeaderboardView({
    required this.palette,
    required this.hPad,
    required this.board,
    required this.myRank,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;

    if (board.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: p.iconBg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                Icons.leaderboard_rounded,
                color: p.textCaption,
                size: 28,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'No rankings yet. Start earning XP!',
              style: TextStyle(color: p.textSecondary, fontSize: 14),
            ),
          ],
        ),
      );
    }

    // Top 3 for podium
    final top3 = board.length >= 3 ? board.sublist(0, 3) : board;
    final rest = board.length > 3 ? board.sublist(3) : <Map<String, dynamic>>[];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 40),
      children: [
        // ── Podium ──────────────────────────────────────────────────
        if (top3.length >= 3) _Podium(palette: p, top3: top3),
        if (top3.length >= 3) const SizedBox(height: 24),

        // ── If less than 3, show all as list ────────────────────────
        if (top3.length < 3)
          ...top3.map(
            (u) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _LeaderboardTile(palette: p, user: u),
            ),
          ),

        // ── My rank card ────────────────────────────────────────────
        if (myRank != null && myRank!['is_me'] == true)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _accentStart.withValues(alpha: 0.12),
                    _accentEnd.withValues(alpha: 0.08),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _accentStart.withValues(alpha: 0.30),
                  width: 1.5,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: _accentStart.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Center(
                      child: Text(
                        '#${myRank!['rank']}',
                        style: const TextStyle(
                          color: _accentStart,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your Rank',
                          style: TextStyle(
                            color: p.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${myRank!['xp_total']} XP · Lv${myRank!['level']} ${myRank!['level_title']}',
                          style: TextStyle(
                            color: p.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if ((myRank!['streak_days'] as num?)?.toInt() != null &&
                      (myRank!['streak_days'] as num).toInt() > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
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
                          const SizedBox(width: 3),
                          Text(
                            '${myRank!['streak_days']}',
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
              ),
            ),
          ),

        // ── Divider ─────────────────────────────────────────────────
        if (rest.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Expanded(child: Divider(color: p.divider)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'All Rankings',
                    style: TextStyle(
                      color: p.textCaption,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(child: Divider(color: p.divider)),
              ],
            ),
          ),

        // ── Rest of the board ───────────────────────────────────────
        ...rest.map(
          (u) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _LeaderboardTile(palette: p, user: u),
          ),
        ),
      ],
    );
  }
}

// ─── Podium (top 3) ───────────────────────────────────────────────────────────
class _Podium extends StatelessWidget {
  final _Palette palette;
  final List<Map<String, dynamic>> top3;

  const _Podium({required this.palette, required this.top3});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final List<Color> podiumColors = [_colorGold, _colorSilver, _colorBronze];
    final List<double> heights = [100.0, 80.0, 65.0];
    final List<int> order = [1, 0, 2]; // Display: 2nd, 1st, 3rd

    return SizedBox(
      height: 260,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: order.map((idx) {
          if (idx >= top3.length) return const SizedBox.shrink();
          final user = top3[idx];
          final color = podiumColors[idx];
          final height = heights[idx];
          final String? avatar = user['profile_image'] as String?;
          final int rank = idx + 1;

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Crown for #1
                  if (rank == 1)
                    const Icon(
                      Icons.workspace_premium_rounded,
                      color: _colorGold,
                      size: 28,
                    ),
                  if (rank == 1) const SizedBox(height: 4),

                  // Avatar
                  Container(
                    width: rank == 1 ? 56 : 46,
                    height: rank == 1 ? 56 : 46,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: color, width: 2.5),
                      image: avatar != null && avatar.startsWith('data:')
                          ? DecorationImage(
                              image: MemoryImage(
                                base64Decode(avatar.split(',').last),
                              ),
                              fit: BoxFit.cover,
                            )
                          : null,
                    ),
                    child: avatar == null || !avatar.startsWith('data:')
                        ? Icon(
                            Icons.person_rounded,
                            color: color,
                            size: rank == 1 ? 28 : 22,
                          )
                        : null,
                  ),
                  const SizedBox(height: 6),

                  // Name
                  Text(
                    user['name']?.toString() ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  // XP
                  Text(
                    '${user['xp_total']} XP',
                    style: TextStyle(color: p.textSecondary, fontSize: 11),
                  ),
                  const SizedBox(height: 6),

                  // Podium bar
                  Container(
                    height: height,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          color.withValues(alpha: 0.35),
                          color.withValues(alpha: 0.15),
                        ],
                      ),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(14),
                      ),
                      border: Border.all(
                        color: color.withValues(alpha: 0.40),
                        width: 1,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '#$rank',
                        style: TextStyle(
                          color: color,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─── Leaderboard Tile ─────────────────────────────────────────────────────────
class _LeaderboardTile extends StatelessWidget {
  final _Palette palette;
  final Map<String, dynamic> user;

  const _LeaderboardTile({required this.palette, required this.user});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final int rank = (user['rank'] as num?)?.toInt() ?? 0;
    final bool isMe = user['is_me'] == true;
    final String? avatar = user['profile_image'] as String?;
    final int xp = (user['xp_total'] as num?)?.toInt() ?? 0;
    final int streak = (user['streak_days'] as num?)?.toInt() ?? 0;
    final int level = (user['level'] as num?)?.toInt() ?? 1;
    final String levelTitle = user['level_title']?.toString() ?? 'Beginner';

    // XP progress bar
    final int xpInto = (user['xp_into_level'] as num?)?.toInt() ?? 0;
    final int? xpForNext = (user['xp_for_next_level'] as num?)?.toInt();
    final double xpProgress = xpForNext != null && xpForNext > 0
        ? (xpInto / xpForNext).clamp(0, 1)
        : 1.0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isMe ? _accentStart.withValues(alpha: 0.06) : p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isMe ? _accentStart.withValues(alpha: 0.25) : p.divider,
          width: isMe ? 1.5 : 0.5,
        ),
      ),
      child: Row(
        children: [
          // Rank number
          SizedBox(
            width: 30,
            child: Text(
              '#$rank',
              style: TextStyle(
                color: p.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),

          // Avatar
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _accentStart.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
              image: avatar != null && avatar.startsWith('data:')
                  ? DecorationImage(
                      image: MemoryImage(base64Decode(avatar.split(',').last)),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: avatar == null || !avatar.startsWith('data:')
                ? Icon(Icons.person_rounded, color: _accentStart, size: 20)
                : null,
          ),
          const SizedBox(width: 10),

          // Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        user['name']?.toString() ?? 'User',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: _accentStart.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'YOU',
                          style: TextStyle(
                            color: _accentStart,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                // XP bar
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: xpProgress,
                          backgroundColor: p.iconBg,
                          color: _accentStart,
                          minHeight: 4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Lv$level',
                      style: TextStyle(
                        color: _accentStart,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // XP + streak
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$xp XP',
                style: TextStyle(
                  color: p.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (streak > 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: _colorAmber,
                      size: 12,
                    ),
                    const SizedBox(width: 2),
                    Text(
                      '$streak',
                      style: const TextStyle(
                        color: _colorAmber,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Empty Feed ───────────────────────────────────────────────────────────────
class _EmptyFeedView extends StatelessWidget {
  final _Palette palette;
  const _EmptyFeedView({required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: p.iconBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(Icons.forum_rounded, color: p.textCaption, size: 30),
          ),
          const SizedBox(height: 16),
          Text(
            'No posts yet',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Be the first to share your journey!',
            style: TextStyle(color: p.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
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
