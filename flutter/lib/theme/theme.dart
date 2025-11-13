import 'package:flutter/material.dart';

import 'package:tr_cate_ecd_academy/theme/colors.dart';

ThemeData buildAppTheme() {
  final base = ThemeData.light();

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.creamWhite,
    primaryColor: AppColors.sunshineYellow,
    colorScheme: base.colorScheme.copyWith(
      primary: AppColors.sunshineYellow,
      secondary: AppColors.coralPink,
    ),
    textTheme: base.textTheme.apply(
      fontFamily: 'Mulish',
      bodyColor: AppColors.midnightBlue,
      displayColor: AppColors.midnightBlue,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.sunshineYellow,
      foregroundColor: AppColors.midnightBlue,
      elevation: 0,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.coralPink,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
      ),
    ),
  );
}
