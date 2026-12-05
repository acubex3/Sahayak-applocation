import 'package:flutter/material.dart';

/// Central design tokens (colors). Values were sampled from the Stitch
/// screenshots - confirm against the Stitch export when it is available.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF004D32);
  static const Color primaryDark = Color(0xFF00381F);
  static const Color accent = Color(0xFFF5A800);
  static const Color bg = Color(0xFFF5F8EE);
  static const Color surface = Colors.white;
  static const Color border = Color(0xFFDCE5D6);
  static const Color chip = Color(0xFFE4EDDC);
  static const Color panel = Color(0xFFECF0E3);
  static const Color text = Color(0xFF1B2A1F);
  static const Color muted = Color(0xFF5F6F63);
  static const Color success = Color(0xFF2E9B3A);
  static const Color successBg = Color(0xFFDFF1DC);
  static const Color error = Color(0xFFDC2626);
  static const Color errorBg = Color(0xFFFDE4E4);
  static const Color info = Color(0xFF0E7490);
  static const Color infoBg = Color(0xFFE0F2F6);
  static const Color bannerStart = Color(0xFF0B4A1F);
  static const Color bannerEnd = Color(0xFF1F7A1A);
  static const Color bannerTitle = Color(0xFF8BD66B);

  static const LinearGradient bannerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [bannerStart, bannerEnd],
  );
}
