import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'features/home/home_page.dart';

class ShanyeApp extends StatelessWidget {
  const ShanyeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '定格展映',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: SColors.bg,
        colorScheme: const ColorScheme.dark(
          primary: SColors.gold,
          surface: SColors.surface,
          onSurface: SColors.text,
        ),
      ),
      home: const HomePage(),
    );
  }
}
