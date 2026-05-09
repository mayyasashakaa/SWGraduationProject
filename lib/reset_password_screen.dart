import 'package:flutter/material.dart';
import 'dart:convert' show jsonEncode, jsonDecode;
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../theme/finesse_brand.dart';
import '../theme/finesse_theme.dart';
import '../widgets/finesse_navy_backdrop.dart';
import 'login_screen.dart';

final String baseUrl = kIsWeb
    ? "http://localhost:5000"
    : "http://10.0.2.2:5000";

class ResetPasswordScreen extends StatefulWidget {
  final String email;
  final String resetToken;

  const ResetPasswordScreen({
    super.key,
    required this.email,
    required this.resetToken,
  });

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final TextEditingController codeController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  bool isSubmitting = false;

  @override
  void dispose() {
    codeController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitReset() async {
    final code = codeController.text.trim();
    final newPassword = passwordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();

    if (code.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill in all fields.")),
      );
      return;
    }

    if (newPassword != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Passwords do not match."),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      final response = await http.post(
        Uri.parse("$baseUrl/api/auth/reset-password"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": widget.email,
          "resetToken": widget.resetToken,
          "code": code,
          "newPassword": newPassword,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(data["message"] ?? "Password reset successfully."),
            backgroundColor: const Color.fromARGB(255, 5, 136, 46),
          ),
        );

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const LoginScreen()),
          (route) => false,
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(data["message"] ?? "Could not reset password."),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Something went wrong. Please try again."),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSubmitting = false;
        });
      }
    }
  }

  InputDecoration _fieldDecoration(BuildContext context, String hint) {
    final au = AuthFormTokens.of(context);
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: au.textHint, fontSize: 14),
      filled: true,
      fillColor: au.fieldBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: au.fieldBorderIdle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: FinesseBrand.accent, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final au = AuthFormTokens.of(context);
    return Scaffold(
      backgroundColor: FinesseTheme.pageCanvas(context),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const FinesseNavyBackdrop(),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 32,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(28, 32, 28, 28),
                    decoration: BoxDecoration(
                      color: au.card,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: au.border, width: 0.5),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: FinesseBrand.accent.withValues(
                                    alpha: 0.25,
                                  ),
                                ),
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.lock_reset_rounded,
                                  size: 32,
                                  color: FinesseBrand.accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          "Reset your password",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: au.text,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "We sent a 6-digit code to ${widget.email}. Enter the code below, then choose a new password.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: au.textMuted,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          "RESET CODE",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: au.textMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: codeController,
                          keyboardType: TextInputType.number,
                          style: TextStyle(color: au.text),
                          cursorColor: FinesseBrand.accent,
                          decoration: _fieldDecoration(context, "123456"),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          "NEW PASSWORD",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: au.textMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: passwordController,
                          obscureText: true,
                          style: TextStyle(color: au.text),
                          cursorColor: FinesseBrand.accent,
                          decoration: _fieldDecoration(
                            context,
                            "Create a strong password",
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Use at least 8 characters with uppercase, numbers and symbols.",
                          style: TextStyle(fontSize: 11, color: au.textMuted),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          "CONFIRM PASSWORD",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: au.textMuted,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: confirmPasswordController,
                          obscureText: true,
                          style: TextStyle(color: au.text),
                          cursorColor: FinesseBrand.accent,
                          decoration: _fieldDecoration(
                            context,
                            "Repeat new password",
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: FinesseBrand.accent,
                              foregroundColor: const Color(0xFF042F2E),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: isSubmitting ? null : _submitReset,
                            child: isSubmitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Color(0xFF042F2E),
                                      ),
                                    ),
                                  )
                                : const Text(
                                    "Change password",
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(
                            "Back to login",
                            style: TextStyle(
                              fontSize: 13,
                              color: FinesseBrand.accent.withValues(
                                alpha: 0.95,
                              ),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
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
}
