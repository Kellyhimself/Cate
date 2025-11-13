import 'package:flutter/material.dart';
import 'package:tr_cate_ecd_academy/features/onboarding/view/onboarding_screen.dart';
import 'package:tr_cate_ecd_academy/theme/theme.dart';

class TrCateApp extends StatelessWidget {
  const TrCateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tr Cate ECD Academy',
      theme: buildAppTheme(),
      debugShowCheckedModeBanner: false,
      home: const OnboardingScreen(),
    );
  }
}
