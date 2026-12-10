import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FootballAnalystApp());
}

class FootballAnalystApp extends StatelessWidget {
  const FootballAnalystApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '專屬足球分析',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const HomeScreen(),
    );
  }
}
