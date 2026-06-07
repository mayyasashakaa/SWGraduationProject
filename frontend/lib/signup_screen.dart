import 'package:flutter/material.dart';
import 'package:swproject/services/auth_prefs.dart';
import '../theme/finesse_theme.dart';
import 'dart:convert' show jsonDecode, jsonEncode;
import 'package:http/http.dart' as http;

final String baseUrl = finesseApiBase();

// ─── Design Tokens ────────────────────────────────────────────────────────────
const _violet = Color(0xFF7C6EFA);
const _violetLight = Color(0xFFAB9FFB);
const _violetDeep = Color(0xFF5B4EE0);
const _emerald = Color(0xFF10B981);
const _amber = Color(0xFFF59E0B);
const _rose = Color(0xFFEF4444);

// ─── Palette ──────────────────────────────────────────────────────────────────
class _Palette {
  final Color scaffold;
  final Color appBar;
  final Color card;
  final Color divider;
  final Color iconBg;
  final Color textPrimary;
  final Color textSecondary;
  final Color textCaption;
  final Color destructive;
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
    required this.destructive,
    required this.isDark,
  });

  factory _Palette.of(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return dark ? _Palette._dark() : _Palette._light();
  }

  factory _Palette._dark() => const _Palette(
    scaffold: Color(0xFF0D0D18),
    appBar: Color(0xFF0D0D18),
    card: Color(0xFF151524),
    divider: Color(0xFF262640),
    iconBg: Color(0xFF1C1C30),
    textPrimary: Color(0xF2FFFFFF),
    textSecondary: Color(0x99FFFFFF),
    textCaption: Color(0x55FFFFFF),
    destructive: Color(0xFFFF6B6B),
    isDark: true,
  );

  factory _Palette._light() => const _Palette(
    scaffold: Color(0xFFF2F2FA),
    appBar: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    divider: Color(0xFFE2E2F0),
    iconBg: Color(0xFFF0F0F8),
    textPrimary: Color(0xFF0F0F1A),
    textSecondary: Color(0x99000000),
    textCaption: Color(0x55000000),
    destructive: Color(0xFFD93025),
    isDark: false,
  );
}

// ─── Screen ───────────────────────────────────────────────────────────────────
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _obscure = true;
  bool _loading = false;
  String? _nameError;
  String? _emailError;
  String? _passwordError;
  bool _nameFocused = false;
  bool _emailFocused = false;
  bool _passwordFocused = false;

  late final AnimationController _cardCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..forward();

  late final Animation<double> _cardOpacity = CurvedAnimation(
    parent: _cardCtrl,
    curve: Curves.easeOut,
  );

  late final Animation<Offset> _cardSlide = Tween<Offset>(
    begin: const Offset(0, 0.06),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOut));

  @override
  void initState() {
    super.initState();
    _nameFocus.addListener(
      () => setState(() => _nameFocused = _nameFocus.hasFocus),
    );
    _emailFocus.addListener(
      () => setState(() => _emailFocused = _emailFocus.hasFocus),
    );
    _passwordFocus.addListener(
      () => setState(() => _passwordFocused = _passwordFocus.hasFocus),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _cardCtrl.dispose();
    super.dispose();
  }

  // ── Validation ────────────────────────────────────────────────────────────
  void _validate() {
    setState(() {
      _nameError = null;
      _emailError = null;
      _passwordError = null;

      if (_nameCtrl.text.trim().isEmpty) {
        _nameError = "Please enter your name";
      }
      if (_emailCtrl.text.trim().isEmpty) {
        _emailError = "Please enter your email";
      } else if (!RegExp(
        r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$",
      ).hasMatch(_emailCtrl.text)) {
        _emailError = "Enter a valid email";
      }
      if (_passwordCtrl.text.isEmpty) {
        _passwordError = "Please enter a password";
      } else if (_passwordCtrl.text.length < 6) {
        _passwordError = "Password must be at least 6 characters";
      }

      if (_nameError == null && _emailError == null && _passwordError == null) {
        _register();
      }
    });
  }

  // ── Register ──────────────────────────────────────────────────────────────
  Future<void> _register() async {
    setState(() => _loading = true);
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/api/auth/register"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "name": _nameCtrl.text.trim(),
          "email": _emailCtrl.text.trim(),
          "password": _passwordCtrl.text.trim(),
        }),
      );
      final data = jsonDecode(response.body);
      if (!mounted) return;

      if (response.statusCode == 201) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Account created! Please sign in.",
                    style: TextStyle(fontSize: 13, color: Colors.white),
                  ),
                ),
              ],
            ),
            backgroundColor: _emerald,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            elevation: 0,
            duration: const Duration(seconds: 3),
          ),
        );
      } else {
        final msg = data["message"] ?? "Registration failed";
        final field = data["field"] ?? "";
        setState(() {
          if (field == "name") {
            _nameError = msg;
          } else if (field == "email")
            _emailError = msg;
          else if (field == "password")
            _passwordError = msg;
          else
            _emailError = msg;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _emailError = "Connection error. Try again.");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW > 640;
    final hPad = isWide ? (screenW - 480) / 2 : 20.0;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: p.scaffold,
      body: Stack(
        children: [
          Positioned.fill(child: _BackgroundDecor(palette: p)),
          FadeTransition(
            opacity: _cardOpacity,
            child: SlideTransition(
              position: _cardSlide,
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      hPad,
                      28,
                      hPad,
                      48 + bottomPadding + bottomInset,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // ── Hero Card ──────────────────────────────────────
                        _HeroCard(palette: p),
                        const SizedBox(height: 22),

                        // ── SECTION: Info ──────────────────────────────────
                        _SectionLabel(label: 'YOUR INFO', palette: p),
                        const SizedBox(height: 10),

                        // Name field
                        _FancyInputField(
                          controller: _nameCtrl,
                          focusNode: _nameFocus,
                          isFocused: _nameFocused,
                          icon: Icons.person_outline_rounded,
                          iconColor: _emerald,
                          label: 'FULL NAME',
                          hint: 'Your full name',
                          textInputAction: TextInputAction.next,
                          palette: p,
                          error: _nameError,
                        ),
                        const SizedBox(height: 10),

                        // Email field
                        _FancyInputField(
                          controller: _emailCtrl,
                          focusNode: _emailFocus,
                          isFocused: _emailFocused,
                          icon: Icons.alternate_email_rounded,
                          iconColor: _emerald,
                          label: 'EMAIL ADDRESS',
                          hint: 'you@example.com',
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          textInputAction: TextInputAction.next,
                          palette: p,
                          error: _emailError,
                        ),
                        const SizedBox(height: 10),

                        // Password field
                        _FancyInputField(
                          controller: _passwordCtrl,
                          focusNode: _passwordFocus,
                          isFocused: _passwordFocused,
                          icon: Icons.shield_outlined,
                          iconColor: _emerald,
                          label: 'PASSWORD',
                          hint: '••••••••',
                          obscureText: _obscure,
                          autofillHints: const [AutofillHints.password],
                          textInputAction: TextInputAction.done,
                          onEditingComplete: _validate,
                          palette: p,
                          error: _passwordError,
                          suffixIcon: GestureDetector(
                            onTap: () => setState(() => _obscure = !_obscure),
                            child: Padding(
                              padding: const EdgeInsets.only(right: 2),
                              child: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                                color: p.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),

                        // ── Create Account Button ──────────────────────────
                        _CreateButton(
                          loading: _loading,
                          onTap: _loading ? null : _validate,
                        ),
                        const SizedBox(height: 24),

                        // ── Sign in link ───────────────────────────────────
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Already have an account? ",
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: const Text(
                                'Sign in',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _violet,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        Center(
                          child: Text(
                            'Finesse · v1.0',
                            style: TextStyle(
                              color: p.textCaption,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ]),
                    ),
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

// ─── Hero Card ────────────────────────────────────────────────────────────────
class _HeroCard extends StatelessWidget {
  final _Palette palette;
  const _HeroCard({required this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: p.isDark
              ? [const Color(0xFF0F2420), const Color(0xFF0A1A14)]
              : [const Color(0xFFE6F7F1), const Color(0xFFD1F0E4)],
        ),
        border: Border.all(
          color: p.isDark ? const Color(0xFF1A4030) : const Color(0xFFB2E4D0),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _emerald.withValues(alpha: p.isDark ? 0.18 : 0.08),
            blurRadius: 36,
            spreadRadius: -6,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      child: Column(
        children: [
          // ── Logo ──────────────────────────────────────────────────────
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _emerald.withValues(alpha: 0.25),
                      _emerald.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.isDark ? const Color(0xFF1A3830) : Colors.white,
                  border: Border.all(
                    color: _emerald.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _emerald.withValues(alpha: 0.25),
                      blurRadius: 20,
                      spreadRadius: -3,
                    ),
                  ],
                ),
              ),
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF34D399), _emerald, Color(0xFF059669)],
                  ),
                ),
                child: const Icon(
                  Icons.person_add_rounded,
                  color: Colors.white,
                  size: 25,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Title ─────────────────────────────────────────────────────
          Text(
            'Create account',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.0,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Start your fitness journey today',
            style: TextStyle(color: p.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 22),

          // ── Stat Pills ────────────────────────────────────────────────
          Wrap(
            alignment: WrapAlignment.center,
            runSpacing: 8.0,
            spacing: 8.0,
            children: [
              _StatPill(
                label: 'Track',
                icon: Icons.show_chart_rounded,
                color: _violet,
              ),
              const SizedBox(width: 8),
              _StatPill(
                label: 'Train',
                icon: Icons.fitness_center_rounded,
                color: _emerald,
              ),
              const SizedBox(width: 8),
              _StatPill(
                label: 'Thrive',
                icon: Icons.favorite_outline_rounded,
                color: _amber,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Stat Pill ────────────────────────────────────────────────────────────────
class _StatPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  const _StatPill({
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(30),
      border: Border.all(color: color.withValues(alpha: 0.28), width: 0.8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
        ),
      ],
    ),
  );
}

// ─── Fancy Input Field ────────────────────────────────────────────────────────
class _FancyInputField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool isFocused;
  final IconData icon;
  final Color iconColor;
  final String label;
  final String hint;
  final _Palette palette;
  final String? error;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final List<String>? autofillHints;
  final VoidCallback? onEditingComplete;
  final Widget? suffixIcon;

  const _FancyInputField({
    required this.controller,
    required this.focusNode,
    required this.isFocused,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.hint,
    required this.palette,
    this.error,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onEditingComplete,
    this.suffixIcon,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final hasErr = error != null;
    final bColor = hasErr
        ? _rose
        : isFocused
        ? _emerald
        : p.divider;
    final bWidth = isFocused || hasErr ? 1.5 : 1.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: p.isDark ? const Color(0xFF12121F) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: bColor, width: bWidth),
            boxShadow: isFocused
                ? [
                    BoxShadow(
                      color: hasErr
                          ? _rose.withValues(alpha: 0.1)
                          : _emerald.withValues(alpha: 0.15),
                      blurRadius: 16,
                      spreadRadius: -3,
                    ),
                  ]
                : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: isFocused ? 0.16 : 0.1),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: iconColor.withValues(
                        alpha: isFocused ? 0.4 : 0.22,
                      ),
                      width: 0.8,
                    ),
                  ),
                  child: Icon(icon, color: iconColor, size: 21),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          color: isFocused ? iconColor : p.textCaption,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                        ),
                      ),
                      const SizedBox(height: 3),
                      TextField(
                        controller: controller,
                        focusNode: focusNode,
                        keyboardType: keyboardType,
                        autofillHints: autofillHints,
                        textInputAction: textInputAction,
                        obscureText: obscureText,
                        onEditingComplete: onEditingComplete,
                        style: TextStyle(
                          color: p.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        cursorColor: _emerald,
                        decoration: InputDecoration(
                          hintText: hint,
                          hintStyle: TextStyle(
                            color: p.textSecondary,
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ?suffixIcon,
              ],
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 12,
                  color: Color(0xFFFC8181),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    error!,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFFC8181),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ─── Create Account Button ────────────────────────────────────────────────────
class _CreateButton extends StatefulWidget {
  final bool loading;
  final VoidCallback? onTap;
  const _CreateButton({required this.loading, required this.onTap});
  @override
  State<_CreateButton> createState() => _CreateButtonState();
}

class _CreateButtonState extends State<_CreateButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTapDown: (_) => setState(() => _down = true),
    onTapUp: (_) {
      setState(() => _down = false);
      widget.onTap?.call();
    },
    onTapCancel: () => setState(() => _down = false),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 100),
      height: 54,
      transform: Matrix4.identity()..scale(_down ? 0.975 : 1.0),
      transformAlignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: widget.onTap == null
              ? [
                  _emerald.withValues(alpha: 0.4),
                  const Color(0xFF059669).withValues(alpha: 0.4),
                ]
              : [const Color(0xFF34D399), _emerald, const Color(0xFF059669)],
        ),
        boxShadow: widget.onTap == null
            ? null
            : [
                BoxShadow(
                  color: _emerald.withValues(alpha: _down ? 0.2 : 0.4),
                  blurRadius: _down ? 8 : 22,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Center(
        child: widget.loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation(Colors.white),
                ),
              )
            : const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.person_add_rounded, color: Colors.white, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'Create account',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                ],
              ),
      ),
    ),
  );
}

// ─── Section Label ────────────────────────────────────────────────────────────
class _SectionLabel extends StatelessWidget {
  final String label;
  final _Palette palette;
  const _SectionLabel({required this.label, required this.palette});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4),
    child: Text(
      label,
      style: TextStyle(
        color: palette.textCaption,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
      ),
    ),
  );
}

class _BackgroundDecor extends StatelessWidget {
  final _Palette palette;
  const _BackgroundDecor({required this.palette});

  @override
  Widget build(BuildContext context) {
    final op = palette.isDark ? 0.07 : 0.15;
    final c1 = _violet.withValues(alpha: op);
    final c2 = _emerald.withValues(alpha: op);

    return IgnorePointer(
      child: Stack(
        children: [
          // top-left dumbbell
          Positioned(
            top: 30,
            left: -10,
            child: Icon(Icons.fitness_center_rounded, size: 90, color: c1),
          ),
          // top-right running
          Positioned(
            top: 20,
            right: -5,
            child: Icon(Icons.directions_run_rounded, size: 85, color: c2),
          ),
          // mid-left heartbeat
          Positioned(
            top: 280,
            left: -8,
            child: Icon(Icons.monitor_heart_outlined, size: 80, color: c1),
          ),
          // mid-right apple
          Positioned(
            top: 320,
            right: -5,
            child: Icon(Icons.apple_outlined, size: 75, color: c2),
          ),
          // bottom-left water
          Positioned(
            bottom: 60,
            left: -5,
            child: Icon(Icons.water_drop_outlined, size: 85, color: c1),
          ),
          // bottom-right dumbbell
          Positioned(
            bottom: 40,
            right: -10,
            child: Icon(Icons.fitness_center_rounded, size: 80, color: c2),
          ),
        ],
      ),
    );
  }
}
