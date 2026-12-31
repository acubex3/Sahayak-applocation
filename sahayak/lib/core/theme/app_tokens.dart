import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppSpacing {
  AppSpacing._();
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
}

class AppRadius {
  AppRadius._();
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double pill = 28;
}

class AppText {
  AppText._();

  static const TextStyle h1 = TextStyle(
    fontFamily: 'Roboto',
    fontSize: 21,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
    height: 1.25,
  );
  static const TextStyle h2 = TextStyle(
    fontFamily: 'Roboto',
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
    height: 1.3,
  );
  static const TextStyle title = TextStyle(
    fontFamily: 'Roboto',
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
    height: 1.3,
  );
  static const TextStyle body = TextStyle(
    fontFamily: 'Roboto',
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.muted,
    height: 1.45,
  );
  static const TextStyle caption = TextStyle(
    fontFamily: 'Roboto',
    fontSize: 11.5,
    fontWeight: FontWeight.w400,
    color: AppColors.muted,
    height: 1.35,
  );
  static const TextStyle label = TextStyle(
    fontFamily: 'Roboto',
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
  );

  /// Tabular numeric style used for amounts and OTPs.
  static TextStyle mono({
    double size = 14,
    Color color = AppColors.text,
    FontWeight weight = FontWeight.w700,
  }) => TextStyle(
    fontFamily: 'Roboto',
    fontFeatures: const [FontFeature.tabularFigures()],
    fontSize: size,
    color: color,
    fontWeight: weight,
  );
}
