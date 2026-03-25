import 'package:flutter/material.dart';
import 'splash_page.dart';
import 'landing_page.dart';
import 'login_screen.dart';
import 'signup_screen.dart';
import 'user_info_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(debugShowCheckedModeBanner: false, home: LandingPage());
  }
}
