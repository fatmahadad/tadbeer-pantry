import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

void main() {
  runApp(const TadbeerApp());
}

class TadbeerApp extends StatelessWidget {
  const TadbeerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تدبير',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF15803D)),
        useMaterial3: true,
      ),
      builder: (BuildContext context, Widget? child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const HomeScreen(),
    );
  }
}
