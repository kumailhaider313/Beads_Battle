import 'package:flutter/material.dart';
import 'startup_page.dart';

void main() {
  runApp(const TwelveBeadsGame());
}

class TwelveBeadsGame extends StatelessWidget {
  const TwelveBeadsGame({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BEADS BATTLE',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4E342E)),
        useMaterial3: true,
      ),
      home: const StartupPage(),
    );
  }
}
