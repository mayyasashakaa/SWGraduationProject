import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/finesse_theme.dart';
import 'signup_screen.dart';
import 'user_info_screen.dart';
import 'home_screen.dart';
import 'reset_password_screen.dart';
import 'dart:convert' show jsonDecode, jsonEncode;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../services/auth_prefs.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/watch_session_sync.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;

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
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _obscure = true;
  bool _loading = false;
  bool _googleLoading = false;
  bool _rememberEmail = true;
  String? _emailError;
  String? _passwordError;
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
    _loadSavedCredentials();
    _emailFocus.addListener(
      () => setState(() => _emailFocused = _emailFocus.hasFocus),
    );
    _passwordFocus.addListener(
      () => setState(() => _passwordFocused = _passwordFocus.hasFocus),
    );
  }

  Future<void> _loadSavedCredentials() async {
    final p = await SharedPreferences.getInstance();
    final remember = p.getBool(AuthPrefs.rememberEmailKey) ?? true;
    final saved = p.getString(AuthPrefs.savedEmailKey);
    if (!mounted) return;
    setState(() {
      _rememberEmail = remember;
      if (saved != null && saved.isNotEmpty) _emailCtrl.text = saved;
    });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _cardCtrl.dispose();
    super.dispose();
  }

  // ── Login ─────────────────────────────────────────────────────────────────
  Future<void> _login() async {
    setState(() => _loading = true);
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/api/auth/login"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": _emailCtrl.text.trim(),
          "password": _passwordCtrl.text,
        }),
      );
      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data.containsKey("token")) {
        TextInput.finishAutofillContext(shouldSave: true);
        final token = data["token"] as String;
        final email = _emailCtrl.text.trim();

        Map<String, dynamic>? userMap;
        try {
          final userRes = await http.get(
            Uri.parse("$baseUrl/api/auth/getUserData"),
            headers: {
              "Content-Type": "application/json",
              "Authorization": "Bearer $token",
            },
          );
          if (userRes.statusCode == 200) {
            userMap = jsonDecode(userRes.body) as Map<String, dynamic>;
          }
        } catch (_) {}

        String role = "user";
        if (userMap != null && userMap["role"] != null) {
          role = userMap["role"].toString().toLowerCase();
        } else if (data["user"] is Map &&
            (data["user"] as Map)["role"] != null) {
          role = (data["user"] as Map)["role"].toString().toLowerCase();
        }

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(AuthPrefs.userRoleKey, role);
        await AuthPrefs.saveSession(
          token,
          email: email,
          rememberEmail: _rememberEmail,
        );
        await WatchSessionSync.push(token: token);
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) =>
                userMap != null && AuthPrefs.isProfileComplete(userMap)
                ? HomeScreen(token: token)
                : UserInfoScreen(
                    email: email,
                    token: token,
                    isOnboarding: true,
                  ),
          ),
        );
      } else {
        setState(() => _passwordError = "Invalid email or password");
      }
    } catch (_) {
      setState(() => _passwordError = "Something went wrong. Try again.");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Google Sign-In ────────────────────────────────────────────────────────
  Future<void> _signInWithGoogle() async {
    setState(() => _googleLoading = true);
    try {
      final GoogleSignIn googleSignIn = GoogleSignIn(
        clientId: kIsWeb
            ? '852345296208-t2hg5623acbh50odbsbei4uclngubbcs.apps.googleusercontent.com'
            : (defaultTargetPlatform == TargetPlatform.iOS
                  ? '852345296208-1d3525a5340adababbc855.apps.googleusercontent.com'
                  : null),
        serverClientId: kIsWeb
            ? null
            : '852345296208-t2hg5623acbh50odbsbei4uclngubbcs.apps.googleusercontent.com',
        scopes: ['email', 'profile'],
      );

      GoogleSignInAccount? googleUser = await googleSignIn.signInSilently();
      googleUser ??= await googleSignIn.signIn();
      if (googleUser == null) {
        setState(() => _googleLoading = false);
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      if (googleAuth.idToken != null) {
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        final uc = await FirebaseAuth.instance.signInWithCredential(credential);
        final ft = await uc.user!.getIdToken();
        await _sendToBackend(
          ft!,
          uc.user!.email ?? "",
          uc.user!.displayName ?? "",
        );
      } else {
        final googleProvider = GoogleAuthProvider()
          ..addScope('email')
          ..addScope('profile');
        final result = await FirebaseAuth.instance.signInWithPopup(
          googleProvider,
        );
        final ft = await result.user!.getIdToken();
        await _sendToBackend(
          ft!,
          result.user!.email ?? "",
          result.user!.displayName ?? "",
        );
      }
    } catch (e) {
      debugPrint("Google sign-in error: $e");
      _showSnackBar("Google sign-in failed. Please try again.");
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  Future<void> _sendToBackend(
    String firebaseToken,
    String email,
    String name,
  ) async {
    final response = await http.post(
      Uri.parse("$baseUrl/api/auth/google-login"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "firebaseToken": firebaseToken,
        "email": email,
        "name": name,
      }),
    );
    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data.containsKey("token")) {
      final token = data["token"] as String;

      Map<String, dynamic>? userMap;
      try {
        final userRes = await http.get(
          Uri.parse("$baseUrl/api/auth/getUserData"),
          headers: {
            "Content-Type": "application/json",
            "Authorization": "Bearer $token",
          },
        );
        if (userRes.statusCode == 200) {
          userMap = jsonDecode(userRes.body) as Map<String, dynamic>;
        }
      } catch (_) {}

      String role = "user";
      if (userMap != null && userMap["role"] != null) {
        role = userMap["role"].toString().toLowerCase();
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AuthPrefs.userRoleKey, role);
      await AuthPrefs.saveSession(token, email: email, rememberEmail: true);
      await WatchSessionSync.push(token: token);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) =>
              userMap != null && AuthPrefs.isProfileComplete(userMap)
              ? HomeScreen(token: token)
              : UserInfoScreen(email: email, token: token, isOnboarding: true),
        ),
      );
    } else {
      _showSnackBar(data["message"] ?? "Google sign-in failed.");
    }
  }

  // ── Validation ────────────────────────────────────────────────────────────
  void _validate() {
    setState(() {
      _emailError = null;
      _passwordError = null;
      if (_emailCtrl.text.isEmpty) {
        _emailError = "Please enter your email";
      } else if (!RegExp(
        r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$",
      ).hasMatch(_emailCtrl.text)) {
        _emailError = "Enter a valid email";
      }
      if (_passwordCtrl.text.isEmpty) {
        _passwordError = "Please enter your password";
      } else if (_passwordCtrl.text.length < 6) {
        _passwordError = "Password must be at least 6 characters";
      }
      if (_emailError == null && _passwordError == null) _login();
    });
  }

  // ── Forgot Password ───────────────────────────────────────────────────────
  Future<void> _forgotPassword() async {
    if (_emailCtrl.text.isEmpty) {
      _showSnackBar("Please enter your email first.", isError: false);
      return;
    }
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/api/auth/request-password-reset"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": _emailCtrl.text.trim()}),
      );
      final data = jsonDecode(response.body);
      if (!mounted) return;
      if (response.statusCode == 200) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ResetPasswordScreen(
              email: _emailCtrl.text.trim(),
              resetToken: data["resetToken"],
            ),
          ),
        );
      } else {
        _showSnackBar(data["message"] ?? "Something went wrong.");
      }
    } catch (_) {
      _showSnackBar("Something went wrong. Please try again.");
    }
  }

  // ── SnackBar ──────────────────────────────────────────────────────────────
  void _showSnackBar(String msg, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.info_outline,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(fontSize: 13, color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: isError ? const Color(0xFFE24B4A) : _emerald,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        elevation: 0,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final p = _Palette.of(context);
    final screenW = MediaQuery.sizeOf(context).width;
    final isWide = screenW > 640;
    final hPad = isWide ? (screenW - 480) / 2 : 20.0;

    return Scaffold(
      backgroundColor: p.scaffold,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: _BackgroundDecor(palette: p)),
            FadeTransition(
              opacity: _cardOpacity,
              child: SlideTransition(
                position: _cardSlide,
                child: CustomScrollView(
                  slivers: [
                    // ── AppBar ───────────────────────────────────────────────
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(hPad, 28, hPad, 48),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          // ── Hero Card ──────────────────────────────────────
                          _HeroCard(palette: p),
                          const SizedBox(height: 22),

                          // ── SECTION: Account ───────────────────────────────
                          _SectionLabel(label: 'ACCOUNT', palette: p),
                          const SizedBox(height: 10),

                          // Email field
                          _FancyInputField(
                            controller: _emailCtrl,
                            focusNode: _emailFocus,
                            isFocused: _emailFocused,
                            icon: Icons.alternate_email_rounded,
                            iconColor: _violet,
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
                            iconColor: _violet,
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
                          const SizedBox(height: 22),

                          // ── SECTION: Options ───────────────────────────────
                          _SectionLabel(label: 'OPTIONS', palette: p),
                          const SizedBox(height: 10),

                          _SettingsCard(
                            palette: p,
                            children: [
                              // Remember me
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                child: Row(
                                  children: [
                                    _IconChip(
                                      icon: Icons.bookmark_outline_rounded,
                                      color: _emerald,
                                      palette: p,
                                    ),
                                    const SizedBox(width: 13),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Remember me',
                                            style: TextStyle(
                                              color: p.textPrimary,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Keep my email saved',
                                            style: TextStyle(
                                              color: p.textSecondary,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Switch(
                                      value: _rememberEmail,
                                      onChanged: (v) =>
                                          setState(() => _rememberEmail = v),
                                      activeThumbColor: _emerald,
                                      activeTrackColor: _emerald.withValues(
                                        alpha: 0.25,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              _Divider(palette: p),

                              // Forgot password
                              Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: _forgotPassword,
                                  borderRadius: const BorderRadius.vertical(
                                    bottom: Radius.circular(18),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 11,
                                    ),
                                    child: Row(
                                      children: [
                                        _IconChip(
                                          icon: Icons.lock_reset_rounded,
                                          color: _rose,
                                          palette: p,
                                        ),
                                        const SizedBox(width: 13),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Forgot password?',
                                                style: TextStyle(
                                                  color: p.textPrimary,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                'Send a reset code to your email',
                                                style: TextStyle(
                                                  color: p.textSecondary,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Icon(
                                          Icons.chevron_right_rounded,
                                          color: p.textCaption,
                                          size: 20,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 26),

                          // ── Sign-in button ─────────────────────────────────
                          _SignInButton(
                            loading: _loading,
                            onTap: _loading ? null : _validate,
                          ),
                          const SizedBox(height: 18),

                          // ── Or divider ─────────────────────────────────────
                          Row(
                            children: [
                              Expanded(
                                child: Container(height: 0.5, color: p.divider),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Text(
                                  'or continue with',
                                  style: TextStyle(
                                    color: p.textCaption,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Container(height: 0.5, color: p.divider),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // ── Google button ──────────────────────────────────
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: p.textPrimary,
                                side: BorderSide(color: p.divider, width: 1),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                backgroundColor: p.isDark
                                    ? const Color(0xFF12121F)
                                    : Colors.white,
                              ),
                              onPressed: _googleLoading
                                  ? null
                                  : _signInWithGoogle,
                              child: _googleLoading
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: p.textSecondary,
                                      ),
                                    )
                                  : Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 26,
                                          height: 26,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Colors.white,
                                          ),
                                          child: const Center(
                                            child: Text(
                                              'G',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF4285F4),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          'Continue with Google',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // ── Register link ──────────────────────────────────
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                "Don't have an account? ",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.textSecondary,
                                ),
                              ),
                              GestureDetector(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => SignupScreen(),
                                  ),
                                ),
                                child: const Text(
                                  'Register',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _emerald,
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
          ], // end Stack children
        ), // end Stack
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
              ? [const Color(0xFF1C1838), const Color(0xFF110F22)]
              : [const Color(0xFFEDEAFF), const Color(0xFFE4DFFF)],
        ),
        border: Border.all(
          color: p.isDark ? const Color(0xFF302860) : const Color(0xFFCDC6FF),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: _violet.withValues(alpha: p.isDark ? 0.18 : 0.08),
            blurRadius: 36,
            spreadRadius: -6,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 28),
      child: Column(
        children: [
          // ── Logo ──────────────────────────────────────────────────────
          Stack(
            alignment: Alignment.center,
            children: [
              // Glow
              Container(
                width: 92,
                height: 92,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      _violet.withValues(alpha: 0.28),
                      _violet.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
              // Ring
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: p.isDark ? const Color(0xFF231F48) : Colors.white,
                  border: Border.all(
                    color: _violet.withValues(alpha: 0.4),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _violet.withValues(alpha: 0.3),
                      blurRadius: 20,
                      spreadRadius: -3,
                    ),
                  ],
                ),
              ),
              // Icon
              Container(
                width: 52,
                height: 52,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_violetLight, _violet, _violetDeep],
                  ),
                ),
                child: const Icon(
                  Icons.fitness_center_rounded,
                  color: Colors.white,
                  size: 25,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ── Title ─────────────────────────────────────────────────────
          Text(
            'Welcome back',
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -1.0,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Sign in to continue your journey',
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
                label: 'Workouts',
                icon: Icons.bolt_rounded,
                color: _violet,
              ),
              const SizedBox(width: 8),
              _StatPill(
                label: 'Progress',
                icon: Icons.trending_up_rounded,
                color: _emerald,
              ),
              const SizedBox(width: 8),
              _StatPill(
                label: 'Goals',
                icon: Icons.flag_rounded,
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
        ? _violet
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
                          : _violet.withValues(alpha: 0.15),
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
                // Icon — always colored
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
                        cursorColor: _violet,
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

// ─── Sign In Button ───────────────────────────────────────────────────────────
class _SignInButton extends StatefulWidget {
  final bool loading;
  final VoidCallback? onTap;
  const _SignInButton({required this.loading, required this.onTap});
  @override
  State<_SignInButton> createState() => _SignInButtonState();
}

class _SignInButtonState extends State<_SignInButton> {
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
                  _violet.withValues(alpha: 0.4),
                  _violetDeep.withValues(alpha: 0.4),
                ]
              : [_violetLight, _violet, _violetDeep],
        ),
        boxShadow: widget.onTap == null
            ? null
            : [
                BoxShadow(
                  color: _violet.withValues(alpha: _down ? 0.2 : 0.45),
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
                  Text(
                    'Sign in',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 18,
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

// ─── Settings Card ────────────────────────────────────────────────────────────
class _SettingsCard extends StatelessWidget {
  final _Palette palette;
  final List<Widget> children;
  const _SettingsCard({required this.palette, required this.children});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      decoration: BoxDecoration(
        color: p.isDark ? const Color(0xFF12121F) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.divider, width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }
}

// ─── Icon Chip ────────────────────────────────────────────────────────────────
class _IconChip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final _Palette palette;
  const _IconChip({
    required this.icon,
    required this.color,
    required this.palette,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: 42,
    height: 42,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: color.withValues(alpha: 0.25), width: 0.8),
    ),
    child: Icon(icon, color: color, size: 21),
  );
}

// ─── Divider ──────────────────────────────────────────────────────────────────
class _Divider extends StatelessWidget {
  final _Palette palette;
  const _Divider({required this.palette});

  @override
  Widget build(BuildContext context) =>
      Divider(height: 0.5, thickness: 0.5, color: palette.divider, indent: 69);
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
