import 'package:flutter/material.dart';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../theme/finesse_theme.dart';

final String baseUrl = kIsWeb
    ? "http://localhost:5000"
    : "http://10.0.2.2:5000";

const _kEmerald = Color(0xFF10B981);
const _kEmeraldEnd = Color(0xFF059669);

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  bool obscure = true;

  String? nameError;
  String? emailError;
  String? passwordError;

  late final AnimationController _cardCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..forward();

  late final Animation<double> _cardOpacity = CurvedAnimation(
    parent: _cardCtrl,
    curve: Curves.easeOut,
  );

  late final Animation<Offset> _cardSlide = Tween<Offset>(
    begin: const Offset(0, 0.1),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOut));

  Future<void> register() async {
    setState(() {
      nameError = null;
      emailError = null;
      passwordError = null;
    });

    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    try {
      final response = await http.post(
        Uri.parse("$baseUrl/api/auth/register"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "name": nameController.text.trim(),
          "email": emailController.text.trim(),
          "password": passwordController.text.trim(),
        }),
      );

      final data = jsonDecode(response.body);
      setState(() => isLoading = false);

      if (response.statusCode == 201) {
        if (!mounted) return;
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Account created successfully! Please sign in."),
            backgroundColor: _kEmerald,
          ),
        );
      } else {
        setState(() {
          final msg = data["message"] ?? "Registration failed";
          if (data["field"] == "name")
            nameError = msg;
          else if (data["field"] == "email")
            emailError = msg;
          else if (data["field"] == "password")
            passwordError = msg;
          else
            emailError = msg;
        });
      }
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Connection error")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final au = AuthFormTokens.of(context); // ← هذا هو الثيم المشترك

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/healthy6.jpg',
              fit: BoxFit.cover,
              alignment: const Alignment(-0.5, 0),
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
                  borderRadius: BorderRadius.circular(40),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: FadeTransition(
                      opacity: _cardOpacity,
                      child: SlideTransition(
                        position: _cardSlide,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(28, 32, 28, 32),
                            decoration: BoxDecoration(
                              color: au.card ?? const Color(0xFF1A1A1A),
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(
                                color:
                                    au.border ?? Colors.white.withOpacity(0.08),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.6),
                                  blurRadius: 40,
                                  offset: const Offset(0, 25),
                                ),
                              ],
                            ),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildLogo(au),
                                  const SizedBox(height: 24),

                                  Text(
                                    "Create account",
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700,
                                      color: au.text ?? Colors.white,
                                      letterSpacing: -0.4,
                                    ),
                                  ),

                                  const SizedBox(height: 8),

                                  Text(
                                    "Start your fitness journey",
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: au.textMuted ?? Colors.grey[400],
                                    ),
                                  ),

                                  const SizedBox(height: 32),

                                  _buildFieldLabel("Full Name", au),
                                  const SizedBox(height: 6),
                                  _buildTextField(
                                    controller: nameController,
                                    hint: "Your full name",
                                    icon: Icons.person_outline,
                                    error: nameError,
                                    au: au,
                                  ),

                                  const SizedBox(height: 20),

                                  _buildFieldLabel("Email", au),
                                  const SizedBox(height: 6),
                                  _buildTextField(
                                    controller: emailController,
                                    hint: "you@example.com",
                                    icon: Icons.email_outlined,
                                    error: emailError,
                                    au: au,
                                  ),

                                  const SizedBox(height: 20),

                                  _buildFieldLabel("Password", au),
                                  const SizedBox(height: 6),
                                  _buildTextField(
                                    controller: passwordController,
                                    hint: "Create a strong password",
                                    icon: Icons.lock_outline,
                                    error: passwordError,
                                    obscure: obscure,
                                    au: au,
                                    suffix: IconButton(
                                      icon: Icon(
                                        obscure
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined,
                                        color: au.textMuted ?? Colors.grey[400],
                                      ),
                                      onPressed: () =>
                                          setState(() => obscure = !obscure),
                                    ),
                                  ),

                                  const SizedBox(height: 28),

                                  _buildSignupButton(au),

                                  const SizedBox(height: 24),

                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        "Already have an account? ",
                                        style: TextStyle(
                                          color:
                                              au.textMuted ?? Colors.grey[400],
                                          fontSize: 13,
                                        ),
                                      ),
                                      GestureDetector(
                                        onTap: () => Navigator.pop(context),
                                        child: Text(
                                          "Sign in",
                                          style: TextStyle(
                                            color: _kEmerald,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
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

  Widget _buildLogo(AuthFormTokens au) {
    return Container(
      width: 78,
      height: 78,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: _kEmerald.withOpacity(0.25), width: 2),
      ),
      child: Center(
        child: Container(
          width: 58,
          height: 58,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [_kEmerald, _kEmeraldEnd]),
          ),
          child: const Icon(
            Icons.fitness_center_rounded,
            color: Colors.white,
            size: 32,
          ),
        ),
      ),
    );
  }

  Widget _buildFieldLabel(String text, AuthFormTokens au) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: au.textMuted ?? const Color(0xFFAAAAAA),
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    String? error,
    bool obscure = false,
    Widget? suffix,
    required AuthFormTokens au,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: au.fieldBg ?? const Color(0xFF252525),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: au.fieldBorderIdle ?? const Color(0xFF333333),
              width: 1,
            ),
          ),
          child: TextFormField(
            controller: controller,
            obscureText: obscure,
            style: TextStyle(color: au.text ?? Colors.white, fontSize: 15),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(
                color: au.textHint ?? Colors.grey[500],
                fontSize: 15,
              ),
              border: InputBorder.none,
              prefixIcon: Icon(
                icon,
                color: au.textMuted ?? Colors.grey[400],
                size: 20,
              ),
              suffixIcon: suffix,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              error,
              style: const TextStyle(color: Colors.redAccent, fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _buildSignupButton(AuthFormTokens au) {
    return SizedBox(
      height: 54,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isLoading ? null : register,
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
            gradient: const LinearGradient(colors: [_kEmerald, _kEmeraldEnd]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.5,
                    ),
                  )
                : const Text(
                    "Create account",
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
