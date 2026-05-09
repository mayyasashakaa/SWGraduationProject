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
import 'dart:ui';
import '../services/auth_prefs.dart';

final String baseUrl = finesseApiBase();

// ── Brand accents (CTA / links) ───────────────────────────────────────────
const _kEmerald = Color(0xFF10B981);
const _kEmeraldEnd = Color(0xFF059669);

// ── Feature pill data ───────────────────────────────────────────────────────
class _Pill {
  final String label;
  final Color bg;
  final Color border;
  final Color text;
  const _Pill(this.label, this.bg, this.border, this.text);
}

const _pills = [
  _Pill('Workouts', Color(0x1A10B981), Color(0x4010B981), Color(0xFF6EE7B7)),
  _Pill('Nutrition', Color(0x1A3B82F6), Color(0x403B82F6), Color(0xFF93C5FD)),
  _Pill('Progress', Color(0x1A8B5CF6), Color(0x408B5CF6), Color(0xFFC4B5FD)),
];

// ── Main widget ─────────────────────────────────────────────────────────────
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  bool _rememberEmail = true;
  String? _emailError;
  String? _passwordError;

  // Subtle card entrance animation
  late final AnimationController _cardCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  )..forward();
  late final Animation<double> _cardOpacity = CurvedAnimation(
    parent: _cardCtrl,
    curve: Curves.easeOut,
  );
  late final Animation<Offset> _cardSlide = Tween<Offset>(
    begin: const Offset(0, 0.08),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOut));

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final p = await SharedPreferences.getInstance();
    final remember = p.getBool(AuthPrefs.rememberEmailKey) ?? true;
    final saved = p.getString(AuthPrefs.savedEmailKey);
    if (!mounted) return;
    setState(() {
      _rememberEmail = remember;
      if (saved != null && saved.isNotEmpty) {
        _emailCtrl.text = saved;
      }
    });
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _cardCtrl.dispose();
    super.dispose();
  }

  // ── Auth ─────────────────────────────────────────────────────────────────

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
        // يدعو مدير كلمات المرور (Google / النظام) لعرض "حفظ كلمة المرور" بأمان.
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
        backgroundColor: isError ? const Color(0xFFE24B4A) : _kEmerald,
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
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/healthy6.jpg',
              fit: BoxFit.cover,
              alignment: Alignment(-0.5, 0), // إزاحة الصورة لليسار لإظهار الأكل
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [
                    Colors.black.withOpacity(0.88),
                    Colors.black.withOpacity(0.75),
                    Colors.black.withOpacity(0.55),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.centerRight,
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(right: 60),
                child: ClipRRect(
                  // إضافة غباش خفيف خلف الكارد فقط
                  borderRadius: BorderRadius.circular(40),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: FadeTransition(
                        opacity: _cardOpacity,
                        child: SlideTransition(
                          position: _cardSlide,
                          child: _buildCard(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPillRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: _pills.map((p) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: p.bg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.border, width: 0.8),
            ),
            child: Text(
              p.label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: p.text,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCard() {
    final au = AuthFormTokens.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      decoration: BoxDecoration(
        color: au.card,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: au.border, width: 0.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildLogo(),
          const SizedBox(height: 18),
          Text(
            "Welcome back",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: au.text,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "Sign in to continue your journey",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: au.textMuted, height: 1.45),
          ),
          const SizedBox(height: 28),

          AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildFieldLabel("Email"),
                const SizedBox(height: 6),
                _buildTextField(
                  controller: _emailCtrl,
                  hint: "you@example.com",
                  icon: Icons.email_outlined,
                  error: _emailError,
                  keyboardType: TextInputType.emailAddress,
                  isActive: _emailCtrl.text.isNotEmpty,
                  autofillHints: const [AutofillHints.email],
                  textInputAction: TextInputAction.next,
                  onEditingComplete: () => FocusScope.of(context).nextFocus(),
                ),
                const SizedBox(height: 16),
                _buildFieldLabel("Password"),
                const SizedBox(height: 6),
                _buildTextField(
                  controller: _passwordCtrl,
                  hint: "••••••••",
                  icon: Icons.lock_outline_rounded,
                  error: _passwordError,
                  obscure: _obscure,
                  isActive: _passwordCtrl.text.isNotEmpty,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  onEditingComplete: _validate,
                  suffix: IconButton(
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                      color: AuthFormTokens.of(context).textHint,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          Align(
            alignment: Alignment.centerRight,
            child: GestureDetector(
              onTap: _forgotPassword,
              child: const Text(
                "Forgot password?",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: _kEmerald,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                height: 24,
                width: 24,
                child: Checkbox(
                  value: _rememberEmail,
                  onChanged: (v) => setState(() => _rememberEmail = v ?? true),
                  activeColor: _kEmerald,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _rememberEmail = !_rememberEmail),
                  child: Text(
                    "Remember me",
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.3,
                      color: AuthFormTokens.of(context).textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          _buildSignInButton(),
          const SizedBox(height: 20),

          _buildDivider(),
          const SizedBox(height: 14),

          _buildSocialRow(),
          const SizedBox(height: 22),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "Don't have an account? ",
                style: TextStyle(
                  fontSize: 12,
                  color: AuthFormTokens.of(context).textMuted,
                ),
              ),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => SignupScreen()),
                ),
                child: const Text(
                  "Register",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _kEmerald,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Center(
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: _kEmerald.withValues(alpha: 0.2), width: 1),
        ),
        child: Center(
          child: Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_kEmerald, _kEmeraldEnd],
              ),
            ),
            child: const Icon(
              Icons.fitness_center_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String text) {
    final au = AuthFormTokens.of(context);
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: au.textMuted,
        letterSpacing: 0.8,
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    String? error,
    bool obscure = false,
    bool isActive = false,
    Widget? suffix,
    TextInputType keyboardType = TextInputType.text,
    Iterable<String>? autofillHints,
    TextInputAction textInputAction = TextInputAction.next,
    VoidCallback? onEditingComplete,
  }) {
    final au = AuthFormTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: isActive ? au.fieldActive : au.fieldBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isActive
                  ? _kEmerald.withValues(alpha: 0.45)
                  : au.fieldBorderIdle,
              width: isActive ? 1.2 : 0.5,
            ),
          ),
          child: TextField(
            controller: controller,
            obscureText: obscure,
            keyboardType: keyboardType,
            autofillHints: autofillHints,
            textInputAction: textInputAction,
            onEditingComplete: onEditingComplete,
            style: TextStyle(
              fontSize: 14,
              color: au.text,
              fontWeight: FontWeight.w400,
            ),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: au.textHint, fontSize: 14),
              border: InputBorder.none,
              prefixIcon: Icon(
                icon,
                color: isActive ? _kEmerald : au.textMuted,
                size: 18,
              ),
              suffixIcon: suffix,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.error_outline,
                size: 13,
                color: Color(0xFFFC8181),
              ),
              const SizedBox(width: 5),
              Text(
                error,
                style: const TextStyle(fontSize: 11, color: Color(0xFFFC8181)),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildSignInButton() {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: _loading ? null : _validate,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_kEmerald, _kEmeraldEnd],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            alignment: Alignment.center,
            child: _loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        "Sign in",
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: 0.4,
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
      ),
    );
  }

  Widget _buildDivider() {
    final au = AuthFormTokens.of(context);
    return Row(
      children: [
        Expanded(child: Container(height: 0.5, color: au.dividerLine)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            "or continue with",
            style: TextStyle(fontSize: 11, color: au.textMuted),
          ),
        ),
        Expanded(child: Container(height: 0.5, color: au.dividerLine)),
      ],
    );
  }

  Widget _buildSocialRow() {
    return Row(
      children: [
        Expanded(
          child: _SocialButton(
            label: "Google",
            icon: Icons.g_mobiledata_rounded,
            onTap: () => _handleSocialLogin(context, provider: "Google"),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SocialButton(
            label: "Apple",
            icon: Icons.apple,
            onTap: () => _handleSocialLogin(context, provider: "Apple"),
          ),
        ),
      ],
    );
  }
}

// ── Social button ────────────────────────────────────────────────────────────
class _SocialButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _SocialButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final au = AuthFormTokens.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        decoration: BoxDecoration(
          color: au.socialButtonFill,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: au.socialButtonBorder, width: 0.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: au.socialButtonFg),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: au.socialButtonFg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Social login placeholder ─────────────────────────────────────────────────
Future<void> _handleSocialLogin(
  BuildContext context, {
  required String provider,
}) async {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        "$provider sign-in is coming soon. Please use email and password.",
        style: const TextStyle(fontSize: 13),
      ),
      backgroundColor: const Color(0xFFD97706),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      duration: const Duration(seconds: 3),
    ),
  );
}
