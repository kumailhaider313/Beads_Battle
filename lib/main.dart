import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'startup_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Supabase.initialize(
      url: 'https://gtywjwrwiouahulnjker.supabase.co',
      publishableKey: 'sb_publishable_W9cQmZV4G7AZ_lCUS8NUww_ykLX46Kp',
    );
  } catch (e) {
    debugPrint('Supabase init error: $e');
  }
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
