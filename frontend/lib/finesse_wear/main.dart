import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'FinesseWearAPI.dart';
import 'WearScreens.dart';

// نفس FinesseWatchApp في Swift
void main() {
  runApp(
    ChangeNotifierProvider(
      create: (_) => FinesseWearAPI(),
      child: const FinesseWearApp(),
    ),
  );
}

class FinesseWearApp extends StatelessWidget {
  const FinesseWearApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Finesse Wear',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F0F14),
      ),
      home: const WearMainTabView(),
    );
  }
}
