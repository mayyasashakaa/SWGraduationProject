import 'dart:convert' show jsonDecode, jsonEncode, base64Encode;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

final String _baseUrl = kIsWeb
    ? "http://localhost:5000"
    : "http://10.0.2.2:5000";

// ─── Accent (stays purple in both modes) ─────────────────────────────────────
const _accentStart = Color(0xFF7C6EFA);
const _accentEnd = Color(0xFF9B6EFA);

// ─── Per-theme palette helper ─────────────────────────────────────────────────
class _Palette {
  final Color scaffold;
  final Color appBar;
  final Color surface;
  final Color inputBg;
  final Color pillBg;
  final Color pillBorder;
  final Color divider;
  final Color iconBg;
  final Color textPrimary;
  final Color textSecondary;
  final Color textHint;
  final Color onlineGreen;
  final bool isDark;

  const _Palette({
    required this.scaffold,
    required this.appBar,
    required this.surface,
    required this.inputBg,
    required this.pillBg,
    required this.pillBorder,
    required this.divider,
    required this.iconBg,
    required this.textPrimary,
    required this.textSecondary,
    required this.textHint,
    required this.onlineGreen,
    required this.isDark,
  });

  factory _Palette.of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? _Palette._dark() : _Palette._light();
  }

  factory _Palette._dark() => const _Palette(
    scaffold: Color(0xFF0F0F14),
    appBar: Color(0xFF0F0F14),
    surface: Color(0xFF1E1E2E),
    inputBg: Color(0xFF1A1A27),
    pillBg: Color(0x0DFFFFFF),
    pillBorder: Color(0x17FFFFFF),
    divider: Color(0x0FFFFFFF),
    iconBg: Color(0x12FFFFFF),
    textPrimary: Color(0xDEFFFFFF),
    textSecondary: Color(0x73FFFFFF),
    textHint: Color(0x40FFFFFF),
    onlineGreen: Color(0xFF22C55E),
    isDark: true,
  );

  factory _Palette._light() => const _Palette(
    scaffold: Color(0xFFF5F5F7),
    appBar: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    inputBg: Color(0xFFF0F0F5),
    pillBg: Color(0x08000000),
    pillBorder: Color(0x14000000),
    divider: Color(0x14000000),
    iconBg: Color(0x0A000000),
    textPrimary: Color(0xFF111111),
    textSecondary: Color(0x99000000),
    textHint: Color(0x55000000),
    onlineGreen: Color(0xFF16A34A),
    isDark: false,
  );
}

// ─── Screen ───────────────────────────────────────────────────────────────────

class AiCoachScreen extends StatefulWidget {
  final String token;
  final String? goalHint;

  const AiCoachScreen({super.key, required this.token, this.goalHint});

  @override
  State<AiCoachScreen> createState() => _AiCoachScreenState();
}

class _AiCoachScreenState extends State<AiCoachScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<_Message> _messages = [];

  bool _sending = false;
  bool _isAnalyzingImage = false;
  bool? _cloudAiActive;

  @override
  void dispose() {
    _controller.dispose();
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
    final text = override ?? _controller.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() {
      _messages.add(_Message.user(text));
      _controller.clear();
      _sending = true;
    });
    _scrollToBottom();

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/api/auth/sendAIMessage'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({'message': text}),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final reply = (data['response'] ?? 'No reply').toString();
        final src = (data['source'] ?? '').toString();
        setState(() {
          _cloudAiActive = src == 'openai' || src == 'groq' || src == 'gemini';
          _messages.add(_Message.ai(reply));
        });
      } else {
        setState(
          () => _messages.add(
            _Message.ai('Could not reach the coach. Try again.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _messages.add(
            _Message.ai('Network error. Check your connection.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _scrollToBottom();
      }
    }
  }

  Future<void> _pickAndAnalyzeFood() async {
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 50,
    );
    if (image == null) return;

    setState(() {
      _isAnalyzingImage = true;
      _messages.add(_Message.user('📸 Analyzing your meal...'));
    });
    _scrollToBottom();

    try {
      final bytes = await image.readAsBytes();
      final response = await http.post(
        Uri.parse('$_baseUrl/api/auth/analyzeFood'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${widget.token}',
        },
        body: jsonEncode({'image': base64Encode(bytes)}),
      );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        setState(() {
          _messages.add(
            _Message.mealCard(
              mealName: data['meal_name']?.toString() ?? 'Unknown meal',
              calories: data['calories']?.toString() ?? '—',
              protein: data['protein']?.toString(),
              carbs: data['carbs']?.toString(),
              fat: data['fat']?.toString(),
            ),
          );
        });
      } else {
        setState(
          () =>
              _messages.add(_Message.ai("Sorry, couldn't recognize the food.")),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _messages.add(_Message.ai("Sorry, couldn't recognize the food.")),
        );
      }
    } finally {
      if (mounted) setState(() => _isAnalyzingImage = false);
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
            _AppBar(
              palette: p,
              goalHint: widget.goalHint,
              cloudAiActive: _cloudAiActive,
            ),
            Expanded(
              child: _messages.isEmpty
                  ? _EmptyState(palette: p)
                  : _ChatList(messages: _messages, scroll: _scroll, palette: p),
            ),
            _InputBar(
              palette: p,
              controller: _controller,
              sending: _sending,
              analyzingImage: _isAnalyzingImage,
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

// ─── AppBar ───────────────────────────────────────────────────────────────────

class _AppBar extends StatelessWidget {
  final _Palette palette;
  final String? goalHint;
  final bool? cloudAiActive;

  const _AppBar({required this.palette, this.goalHint, this.cloudAiActive});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      decoration: BoxDecoration(
        color: p.appBar,
        border: Border(bottom: BorderSide(color: p.divider, width: 0.5)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                _CircleIconButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  palette: p,
                  onTap: () => Navigator.maybePop(context),
                ),
                const SizedBox(width: 12),
                _CoachAvatar(palette: p),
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
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          _OnlineDot(color: p.onlineGreen),
                          const SizedBox(width: 5),
                          Text(
                            'Online · Ready to help',
                            style: TextStyle(
                              color: p.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                _CircleIconButton(
                  icon: Icons.more_vert_rounded,
                  palette: p,
                  onTap: () {},
                ),
              ],
            ),
          ),
          if (goalHint != null && goalHint!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: _GoalHintBanner(hint: goalHint!, palette: p),
            ),
          if (cloudAiActive == false)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: _OfflineBanner(palette: p),
            ),
        ],
      ),
    );
  }
}

class _CoachAvatar extends StatelessWidget {
  final _Palette palette;
  const _CoachAvatar({required this.palette});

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
              colors: [_accentStart, _accentEnd],
            ),
          ),
          child: const Center(
            child: Text(
              'F',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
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
              color: palette.onlineGreen,
              shape: BoxShape.circle,
              border: Border.all(color: palette.appBar, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

class _OnlineDot extends StatelessWidget {
  final Color color;
  const _OnlineDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final _Palette palette;
  final VoidCallback onTap;

  const _CircleIconButton({
    required this.icon,
    required this.palette,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: palette.iconBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: palette.textSecondary, size: 17),
      ),
    );
  }
}

class _GoalHintBanner extends StatelessWidget {
  final String hint;
  final _Palette palette;

  const _GoalHintBanner({required this.hint, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _accentStart.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _accentStart.withValues(alpha: 0.25),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: _accentStart.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.bolt_rounded, size: 14, color: _accentEnd),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Try: "$hint"',
              style: TextStyle(
                color: _accentEnd.withValues(alpha: 0.85),
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  final _Palette palette;
  const _OfflineBanner({required this.palette});

  @override
  Widget build(BuildContext context) {
    final dark = palette.isDark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF2D1515) : const Color(0xFFFEE2E2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: dark ? const Color(0x667F1D1D) : const Color(0xFFE57373),
          width: 0.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 16,
            color: dark ? const Color(0xFFF87171) : const Color(0xFFB71C1C),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Add GROQ_API_KEY to .env for full AI. Replies are limited until then.',
              style: TextStyle(
                color: dark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B),
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Chat list ────────────────────────────────────────────────────────────────

class _ChatList extends StatelessWidget {
  final List<_Message> messages;
  final ScrollController scroll;
  final _Palette palette;

  const _ChatList({
    required this.messages,
    required this.scroll,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      itemCount: messages.length,
      itemBuilder: (_, i) {
        final msg = messages[i];
        return switch (msg.type) {
          _MsgType.user => _UserBubble(msg: msg, palette: palette),
          _MsgType.ai => _AiBubble(msg: msg, palette: palette),
          _MsgType.mealCard => _MealCardBubble(msg: msg, palette: palette),
        };
      },
    );
  }
}

class _EmptyState extends StatelessWidget {
  final _Palette palette;
  const _EmptyState({required this.palette});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _accentStart.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: _accentEnd,
              size: 28,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Ask me anything',
            style: TextStyle(
              color: palette.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "Meals, workouts, habits — I'm here.",
            style: TextStyle(color: palette.textSecondary, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

// ─── Bubble widgets ───────────────────────────────────────────────────────────

class _UserBubble extends StatelessWidget {
  final _Message msg;
  final _Palette palette;

  const _UserBubble({required this.msg, required this.palette});

  @override
  Widget build(BuildContext context) {
    final maxWidth = MediaQuery.sizeOf(context).width * 0.75;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Flexible(
            child: Align(
              alignment: Alignment.centerRight,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.75,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [_accentStart, _accentEnd],
                    ),
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                      bottomLeft: Radius.circular(20),
                      bottomRight: Radius.circular(4),
                    ),
                  ),
                  child: Text(msg.text),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiBubble extends StatelessWidget {
  final _Message msg;
  final _Palette palette;

  const _AiBubble({required this.msg, required this.palette});

  @override
  Widget build(BuildContext context) {
    final maxWidth = MediaQuery.sizeOf(context).width * 0.75;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          _MiniAvatar(),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                  bottomLeft: Radius.circular(4),
                  bottomRight: Radius.circular(20),
                ),
                boxShadow: palette.isDark
                    ? null
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: Text(
                msg.text,
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MealCardBubble extends StatelessWidget {
  final _Message msg;
  final _Palette palette;

  const _MealCardBubble({required this.msg, required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final maxWidth = MediaQuery.sizeOf(context).width * 0.75;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          _MiniAvatar(),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                  bottomLeft: Radius.circular(4),
                  bottomRight: Radius.circular(20),
                ),
                boxShadow: p.isDark
                    ? null
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    height: 80,
                    decoration: BoxDecoration(
                      color: p.isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : Colors.black.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.restaurant_menu_rounded,
                        color: p.textSecondary,
                        size: 32,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    msg.mealName ?? '—',
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Estimated analysis',
                    style: TextStyle(color: p.textSecondary, fontSize: 11),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (msg.calories != null)
                        _MacroPill(label: '${msg.calories} kcal', palette: p),
                      if (msg.protein != null)
                        _MacroPill(
                          label: '${msg.protein}g protein',
                          palette: p,
                        ),
                      if (msg.carbs != null)
                        _MacroPill(label: '${msg.carbs}g carbs', palette: p),
                      if (msg.fat != null)
                        _MacroPill(label: '${msg.fat}g fat', palette: p),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroPill extends StatelessWidget {
  final String label;
  final _Palette palette;

  const _MacroPill({required this.label, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: palette.pillBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.pillBorder, width: 0.5),
      ),
      child: Text(
        label,
        style: TextStyle(color: palette.textSecondary, fontSize: 11),
      ),
    );
  }
}

class _MiniAvatar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_accentStart, _accentEnd],
        ),
      ),
    );
  }
}

// ─── Input bar ────────────────────────────────────────────────────────────────

class _InputBar extends StatelessWidget {
  final _Palette palette;
  final TextEditingController controller;
  final bool sending;
  final bool analyzingImage;
  final ValueChanged<String> onSuggestion;
  final VoidCallback onSend;
  final VoidCallback onCamera;

  static const _suggestions = [
    'Meal plan 🥗',
    'Track calories',
    'Workout tips 💪',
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
          SizedBox(
            height: 40,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              itemCount: _suggestions.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => onSuggestion(_suggestions[i]),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: p.pillBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: p.pillBorder, width: 0.5),
                    ),
                    child: Text(
                      _suggestions[i],
                      style: TextStyle(color: p.textSecondary, fontSize: 12),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.inputBg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: p.divider, width: 0.5),
                    ),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: analyzingImage ? null : onCamera,
                          child: Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: analyzingImage
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: _accentEnd,
                                    ),
                                  )
                                : Icon(
                                    Icons.camera_alt_outlined,
                                    color: p.textSecondary,
                                    size: 20,
                                  ),
                          ),
                        ),
                        Expanded(
                          child: TextField(
                            controller: controller,
                            minLines: 1,
                            maxLines: 4,
                            style: TextStyle(
                              color: p.textPrimary,
                              fontSize: 14,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Message…',
                              hintStyle: TextStyle(
                                color: p.textHint,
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
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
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
                              colors: [_accentStart, _accentEnd],
                            ),
                      color: sending ? p.pillBg : null,
                    ),
                    child: sending
                        ? const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: _accentEnd,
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

// ─── Data model ───────────────────────────────────────────────────────────────

enum _MsgType { user, ai, mealCard }

class _Message {
  final _MsgType type;
  final String text;
  final String? mealName;
  final String? calories;
  final String? protein;
  final String? carbs;
  final String? fat;

  const _Message._({
    required this.type,
    required this.text,
    this.mealName,
    this.calories,
    this.protein,
    this.carbs,
    this.fat,
  });

  factory _Message.user(String text) =>
      _Message._(type: _MsgType.user, text: text);

  factory _Message.ai(String text) => _Message._(type: _MsgType.ai, text: text);

  factory _Message.mealCard({
    required String mealName,
    required String calories,
    String? protein,
    String? carbs,
    String? fat,
  }) => _Message._(
    type: _MsgType.mealCard,
    text: '',
    mealName: mealName,
    calories: calories,
    protein: protein,
    carbs: carbs,
    fat: fat,
  );
}
