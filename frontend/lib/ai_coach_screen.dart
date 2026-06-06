import 'dart:convert' show jsonDecode, jsonEncode, base64Encode;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../services/ai_coach_api.dart';
import '../services/auth_prefs.dart';
import '../services/meal_intake_service.dart';
import '../theme/finesse_brand.dart';

// ── Accent — same as HomeScreen ───────────────────────────────────────────────
const _kAccentA = Color(0xFF7C6EFA);
const _kAccentB = Color(0xFF9B6EFA);

// ── Palette — identical to HomeScreen ────────────────────────────────────────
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

// ── Screen ───────────────────────────────────────────────────────────────────
class AiCoachScreen extends StatefulWidget {
  final String token;
  final String? goalHint;

  const AiCoachScreen({super.key, required this.token, this.goalHint});

  @override
  State<AiCoachScreen> createState() => _AiCoachScreenState();
}

class _AiCoachScreenState extends State<AiCoachScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  final List<_Msg> _msgs = [];

  bool _sending = false;
  bool _analyzingImage = false;
  bool _loadingHistory = true;
  bool? _cloudAiActive;
  Map<String, dynamic>? _weeklyInsight;

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _loadWeeklyInsight();
  }

  Future<void> _loadWeeklyInsight() async {
    final data = await AiCoachApi.fetchWeeklyInsight(widget.token);
    if (!mounted) return;
    setState(() => _weeklyInsight = data);
  }

  Future<void> _loadHistory() async {
    setState(() => _loadingHistory = true);
    final rows = await AiCoachApi.fetchHistory(widget.token);
    if (!mounted) return;
    final restored = <_Msg>[];
    for (final row in rows) {
      final userMsg = row['message']?.toString().trim() ?? '';
      final aiMsg = row['response']?.toString().trim() ?? '';
      if (userMsg.isNotEmpty) restored.add(_Msg.user(userMsg));
      if (aiMsg.isNotEmpty) restored.add(_Msg.ai(aiMsg));
    }
    setState(() {
      _msgs
        ..clear()
        ..addAll(restored);
      _loadingHistory = false;
    });
    _scrollToBottom();
  }

  Future<void> _clearChat() async {
    final p = _Palette.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        title: Text(
          'Delete conversation?',
          style: TextStyle(color: p.textPrimary),
        ),
        content: Text(
          'All messages will be removed from this device and the server. This cannot be undone.',
          style: TextStyle(color: p.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: p.textSecondary)),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE24B4A),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final cleared = await AiCoachApi.clearHistory(widget.token);
    if (!mounted) return;
    if (cleared) {
      setState(() => _msgs.clear());
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Conversation deleted'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showChatMenu() {
    final p = _Palette.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(
                Icons.delete_outline_rounded,
                color: Color(0xFFE24B4A),
              ),
              title: Text(
                'Delete conversation',
                style: TextStyle(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                'Remove all messages manually',
                style: TextStyle(color: p.textSecondary, fontSize: 12),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _clearChat();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send([String? override]) async {
    final text = override ?? _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() {
      _msgs.add(_Msg.user(text));
      _ctrl.clear();
      _sending = true;
    });
    _scrollToBottom();
    try {
      final res = await http.post(
        Uri.parse('${finesseApiBase()}/api/auth/sendAIMessage'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({'message': text}),
      );
      if (!mounted) return;
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final reply = (data['response'] ?? 'No reply').toString();
        final src = (data['source'] ?? '').toString();
        setState(() {
          _cloudAiActive = src == 'openai' || src == 'groq' || src == 'gemini';
          _msgs.add(_Msg.ai(reply));
        });
      } else {
        setState(
          () => _msgs.add(_Msg.ai('Could not reach the coach. Try again.')),
        );
      }
    } catch (_) {
      if (mounted)
        setState(
          () => _msgs.add(_Msg.ai('Network error. Check your connection.')),
        );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _scrollToBottom();
      }
    }
  }

  Future<ImageSource?> _pickImageSource() async {
    if (kIsWeb) return ImageSource.gallery;
    final p = _Palette.of(context);
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: p.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined, color: _kAccentB),
              title: Text('Take photo', style: TextStyle(color: p.textPrimary)),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: _kAccentB,
              ),
              title: Text(
                'Choose from gallery',
                style: TextStyle(color: p.textPrimary),
              ),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickAndAnalyzeFood() async {
    final source = await _pickImageSource();
    if (source == null) return;
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: source,
      imageQuality: 30,
      maxWidth: 800,
      maxHeight: 800,
    );
    if (image == null) return;
    setState(() {
      _analyzingImage = true;
      _msgs.add(_Msg.user('Scanning meal photo for calories…'));
    });
    _scrollToBottom();
    try {
      final bytes = await image.readAsBytes();
      final res = await http.post(
        Uri.parse('${finesseApiBase()}/api/auth/analyzeFood'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({'image': base64Encode(bytes)}),
      );
      if (!mounted) return;
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final calRaw = data['calories'];
        final calInt = calRaw is num
            ? calRaw.round()
            : int.tryParse(calRaw?.toString() ?? '');
        setState(() {
          _msgs.add(
            _Msg.mealCard(
              mealName: data['meal_name']?.toString() ?? 'Meal',
              calories: calInt != null ? '$calInt' : '—',
              caloriesInt: calInt,
            ),
          );
        });
      } else {
        String msg = "Couldn't estimate calories from this photo.";
        try {
          final err = jsonDecode(res.body) as Map<String, dynamic>;
          if (err['message'] != null) msg = err['message'].toString();
        } catch (_) {}
        setState(() => _msgs.add(_Msg.ai(msg)));
      }
    } catch (_) {
      if (mounted)
        setState(
          () => _msgs.add(
            _Msg.ai('Network error. Check backend is running and try again.'),
          ),
        );
    } finally {
      if (mounted) setState(() => _analyzingImage = false);
      _scrollToBottom();
    }
  }

  Future<void> _logMealCalories(int calories, String mealName) async {
    final ok = await MealIntakeService.log(
      token: widget.token,
      calories: calories,
      note: 'AI scan: $mealName',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'Logged $calories kcal to today' : 'Could not log calories',
        ),
      ),
    );
    if (ok) {
      setState(
        () => _msgs.add(
          _Msg.ai('Added $calories kcal to your food log for today.'),
        ),
      );
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    return Scaffold(
      backgroundColor: p.scaffold,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _CoachAppBar(
              palette: p,
              goalHint: widget.goalHint,
              cloudAiActive: _cloudAiActive,
              onMenu: _showChatMenu,
            ),
            Expanded(
              child: _loadingHistory
                  ? Center(child: CircularProgressIndicator(color: _kAccentB))
                  : Column(
                      children: [
                        if (_weeklyInsight != null)
                          _WeeklyInsightBanner(
                            palette: p,
                            insight: _weeklyInsight!,
                            onAskReview: () => _send(
                              'Review my last 7 days, compare my performance, and give personalized recommendations.',
                            ),
                          ),
                        Expanded(
                          child: _msgs.isEmpty
                              ? _EmptyState(
                                  palette: p,
                                  recommendations:
                                      (_weeklyInsight?['recommendations']
                                              as List?)
                                          ?.map((e) => e.toString())
                                          .toList() ??
                                      const [],
                                )
                              : _ChatList(
                                  palette: p,
                                  messages: _msgs,
                                  scroll: _scroll,
                                  onLogCalories: _logMealCalories,
                                ),
                        ),
                      ],
                    ),
            ),
            _InputBar(
              palette: p,
              controller: _ctrl,
              sending: _sending,
              analyzingImage: _analyzingImage,
              onSend: _send,
              onCamera: _pickAndAnalyzeFood,
              onSuggestion: _send,
            ),
          ],
        ),
      ),
    );
  }
}

// ── AppBar ────────────────────────────────────────────────────────────────────
class _CoachAppBar extends StatelessWidget {
  final _Palette palette;
  final String? goalHint;
  final bool? cloudAiActive;
  final VoidCallback onMenu;

  const _CoachAppBar({
    required this.palette,
    this.goalHint,
    this.cloudAiActive,
    required this.onMenu,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      decoration: BoxDecoration(
        color: p.appBar,
        border: Border(bottom: BorderSide(color: p.divider, width: 0.5)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        children: [
          Row(
            children: [
              _IconBtn(
                icon: Icons.arrow_back_ios_new_rounded,
                palette: p,
                onTap: () => Navigator.maybePop(context),
              ),
              const SizedBox(width: 10),
              _CoachAvatar(),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AI Coach',
                      style: TextStyle(
                        color: p.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: Color(0xFF22C55E),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Online · Ready to help',
                          style: TextStyle(
                            fontSize: 11,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _IconBtn(
                icon: Icons.more_vert_rounded,
                palette: p,
                onTap: onMenu,
              ),
            ],
          ),

          // Goal hint banner
          if (goalHint != null && goalHint!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: _kAccentA.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: _kAccentA.withValues(alpha: 0.25),
                  width: 0.5,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: _kAccentA.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.bolt_rounded,
                      size: 14,
                      color: _kAccentB,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Try: "${goalHint!}"',
                      style: TextStyle(
                        color: _kAccentB.withValues(alpha: 0.85),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Offline banner
          if (cloudAiActive == false) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0x1AE24B4A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0x40E24B4A), width: 0.5),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 15,
                    color: Color(0xFFF87171),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Add GROQ_API_KEY to .env for full AI. Replies are limited until then.',
                      style: TextStyle(
                        color: Color(0xFFFCA5A5),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CoachAvatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_kAccentA, _kAccentB],
            ),
          ),
          child: const Center(
            child: Text(
              'F',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: Container(
            width: 11,
            height: 11,
            decoration: BoxDecoration(
              color: const Color(0xFF22C55E),
              shape: BoxShape.circle,
              border: Border.all(color: _Palette._dark().appBar, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final _Palette palette;
  final VoidCallback onTap;
  const _IconBtn({
    required this.icon,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: p.iconBg,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: p.textSecondary, size: 17),
      ),
    );
  }
}

// ── Chat list ─────────────────────────────────────────────────────────────────
class _ChatList extends StatelessWidget {
  final _Palette palette;
  final List<_Msg> messages;
  final ScrollController scroll;
  final void Function(int calories, String mealName)? onLogCalories;

  const _ChatList({
    required this.palette,
    required this.messages,
    required this.scroll,
    this.onLogCalories,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
      itemCount: messages.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) return _DateSeparator(palette: palette, label: 'Today');
        final msg = messages[i - 1];
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: switch (msg.type) {
            _MsgType.user => _UserBubble(msg: msg),
            _MsgType.ai => _AiBubble(palette: palette, msg: msg),
            _MsgType.mealCard => _MealCardBubble(
              palette: palette,
              msg: msg,
              onLog: msg.caloriesInt != null && onLogCalories != null
                  ? () =>
                        onLogCalories!(msg.caloriesInt!, msg.mealName ?? 'Meal')
                  : null,
            ),
          },
        );
      },
    );
  }
}

class _DateSeparator extends StatelessWidget {
  final _Palette palette;
  final String label;
  const _DateSeparator({required this.palette, required this.label});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Container(height: 0.5, color: p.divider)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: p.textCaption,
                letterSpacing: 0.3,
              ),
            ),
          ),
          Expanded(child: Container(height: 0.5, color: p.divider)),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final _Palette palette;
  final List<String> recommendations;

  const _EmptyState({required this.palette, this.recommendations = const []});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _kAccentA.withValues(alpha: 0.12),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: _kAccentB,
                size: 28,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Ask me anything',
              style: TextStyle(
                color: p.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'I read your last 7 days and compare your progress.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.textSecondary, fontSize: 13),
            ),
            if (recommendations.isNotEmpty) ...[
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Quick tips from your week',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              ...recommendations
                  .take(3)
                  .map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('• ', style: TextStyle(color: _kAccentB)),
                          Expanded(
                            child: Text(
                              r,
                              style: TextStyle(
                                color: p.textSecondary,
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WeeklyInsightBanner extends StatelessWidget {
  final _Palette palette;
  final Map<String, dynamic> insight;
  final VoidCallback onAskReview;

  const _WeeklyInsightBanner({
    required this.palette,
    required this.insight,
    required this.onAskReview,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final agg = insight['aggregates'] as Map<String, dynamic>? ?? {};
    final goals = insight['goals'] as Map<String, dynamic>? ?? {};
    final avgSteps = (agg['avgSteps'] as num?)?.toInt();
    final avgCal = (agg['avgCaloriesLogged'] as num?)?.toInt();
    final hitDays = (agg['stepsGoalHitDays'] as num?)?.toInt();
    final calTarget = (goals['calorieTarget'] as num?)?.toInt();

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.insights_rounded, size: 16, color: _kAccentB),
              const SizedBox(width: 6),
              Text(
                'Last 7 days',
                style: TextStyle(
                  color: p.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (avgSteps != null)
                _StatChip(palette: p, label: 'Avg steps', value: '$avgSteps'),
              if (avgCal != null)
                _StatChip(palette: p, label: 'Avg kcal', value: '$avgCal'),
              if (hitDays != null)
                _StatChip(palette: p, label: 'Step goals', value: '$hitDays/7'),
              if (calTarget != null)
                _StatChip(
                  palette: p,
                  label: 'Target',
                  value: '$calTarget kcal',
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onAskReview,
            style: TextButton.styleFrom(
              foregroundColor: _kAccentB,
              padding: EdgeInsets.zero,
              minimumSize: const Size(0, 32),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text('Get personalized weekly review →'),
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final _Palette palette;
  final String label;
  final String value;

  const _StatChip({
    required this.palette,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: p.iconBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(color: p.textSecondary, fontSize: 11),
      ),
    );
  }
}

// ── Bubbles ───────────────────────────────────────────────────────────────────
class _UserBubble extends StatelessWidget {
  final _Msg msg;
  const _UserBubble({required this.msg});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.72,
        ),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_kAccentA, _kAccentB],
          ),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(4),
          ),
        ),
        child: Text(
          msg.text,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}

class _AiBubble extends StatelessWidget {
  final _Palette palette;
  final _Msg msg;
  const _AiBubble({required this.palette, required this.msg});

  List<Widget> _buildContent() {
    final p = palette;
    final lines = msg.text
        .split('\n')
        .where((l) => l.trim().isNotEmpty)
        .toList();
    final isList =
        lines.length > 1 &&
        lines.any((l) => l.trimLeft().startsWith(RegExp(r'[\d\-\*•]')));

    if (!isList) {
      return [
        Text(
          msg.text,
          style: TextStyle(color: p.textPrimary, fontSize: 14, height: 1.55),
        ),
      ];
    }

    return [
      if (!lines[0].trimLeft().startsWith(RegExp(r'[\d\-\*•]')))
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            lines[0],
            style: TextStyle(color: p.textPrimary, fontSize: 14, height: 1.5),
          ),
        ),
      ...lines.where((l) => l.trimLeft().startsWith(RegExp(r'[\d\-\*•]'))).map((
        l,
      ) {
        final clean = l.replaceFirst(RegExp(r'^[\d\.\-\*•]+\s*'), '').trim();
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 20,
                height: 20,
                margin: const EdgeInsets.only(top: 1),
                decoration: BoxDecoration(
                  color: _kAccentA.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 12,
                  color: _kAccentB,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  clean,
                  style: TextStyle(
                    color: p.textSecondary,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _MiniAvatar(),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(20),
              ),
              border: Border.all(color: p.divider, width: 0.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: _buildContent(),
            ),
          ),
        ),
      ],
    );
  }
}

class _MealCardBubble extends StatelessWidget {
  final _Palette palette;
  final _Msg msg;
  final VoidCallback? onLog;

  const _MealCardBubble({required this.palette, required this.msg, this.onLog});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _MiniAvatar(),
        const SizedBox(width: 8),
        Flexible(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(20),
              ),
              border: Border.all(color: p.divider, width: 0.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.camera_alt_outlined,
                      size: 12,
                      color: p.textCaption,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Calories from photo',
                      style: TextStyle(
                        fontSize: 11,
                        color: p.textCaption,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  msg.mealName ?? 'Meal',
                  style: TextStyle(
                    color: p.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      msg.calories ?? '—',
                      style: const TextStyle(
                        color: Color(0xFF4ADE80),
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'kcal',
                      style: TextStyle(
                        color: p.textSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Estimated from image only',
                  style: TextStyle(fontSize: 11, color: p.textCaption),
                ),
                if (onLog != null) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: onLog,
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      label: const Text('Add to today\'s log'),
                      style: TextButton.styleFrom(
                        foregroundColor: _kAccentB,
                        backgroundColor: _kAccentA.withValues(alpha: 0.15),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MiniAvatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      margin: const EdgeInsets.only(bottom: 2),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_kAccentA, _kAccentB],
        ),
      ),
    );
  }
}

// ── Input bar ─────────────────────────────────────────────────────────────────
class _InputBar extends StatelessWidget {
  final _Palette palette;
  final TextEditingController controller;
  final bool sending, analyzingImage;
  final ValueChanged<String> onSuggestion;
  final VoidCallback onSend, onCamera;

  static const _chips = [
    'Meal plan',
    'Track calories',
    'Workout tips',
    'Sleep habits',
    'Hydration goal',
  ];

  const _InputBar({
    required this.palette,
    required this.controller,
    required this.sending,
    required this.analyzingImage,
    required this.onSuggestion,
    required this.onSend,
    required this.onCamera,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + 8,
      ),
      decoration: BoxDecoration(
        color: p.appBar,
        border: Border(top: BorderSide(color: p.divider, width: 0.5)),
      ),
      child: Column(
        children: [
          // Quick suggestion chips
          SizedBox(
            height: 38,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
              itemCount: _chips.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => onSuggestion(_chips[i]),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: p.iconBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: p.divider, width: 0.5),
                    ),
                    child: Text(
                      _chips[i],
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Input row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.iconBg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: p.divider, width: 0.5),
                    ),
                    child: Row(
                      children: [
                        // Camera
                        GestureDetector(
                          onTap: analyzingImage ? null : onCamera,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: analyzingImage
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: _kAccentB,
                                    ),
                                  )
                                : Icon(
                                    Icons.camera_alt_outlined,
                                    color: p.textSecondary,
                                    size: 20,
                                  ),
                          ),
                        ),
                        // Text field
                        Expanded(
                          child: TextField(
                            controller: controller,
                            minLines: 1,
                            maxLines: 4,
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 14,
                              height: 1.45,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Message…',
                              hintStyle: TextStyle(
                                color: p.textCaption,
                                fontSize: 14,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 11,
                              ),
                              isDense: true,
                            ),
                            onSubmitted: (_) => onSend(),
                          ),
                        ),
                        // Mic
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: Icon(
                            Icons.mic_none_rounded,
                            color: p.textSecondary,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Send button
                GestureDetector(
                  onTap: sending ? null : onSend,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: sending
                          ? null
                          : const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [_kAccentA, _kAccentB],
                            ),
                      color: sending ? p.iconBg : null,
                    ),
                    child: sending
                        ? Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _kAccentB,
                              ),
                            ),
                          )
                        : const Icon(
                            Icons.send_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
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

// ── Data model ────────────────────────────────────────────────────────────────
enum _MsgType { user, ai, mealCard }

class _Msg {
  final _MsgType type;
  final String text;
  final String? mealName;
  final String? calories;
  final int? caloriesInt;

  const _Msg._({
    required this.type,
    required this.text,
    this.mealName,
    this.calories,
    this.caloriesInt,
  });

  factory _Msg.user(String text) => _Msg._(type: _MsgType.user, text: text);
  factory _Msg.ai(String text) => _Msg._(type: _MsgType.ai, text: text);
  factory _Msg.mealCard({
    required String mealName,
    required String calories,
    int? caloriesInt,
  }) => _Msg._(
    type: _MsgType.mealCard,
    text: '',
    mealName: mealName,
    calories: calories,
    caloriesInt: caloriesInt,
  );
}
