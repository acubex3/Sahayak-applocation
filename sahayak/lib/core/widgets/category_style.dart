import 'package:flutter/material.dart';

/// Soft tint + strong icon colour per service category.
/// Tints are light and icon colours are dark enough for good contrast.
class CategoryStyle {
  const CategoryStyle(this.tint, this.color);
  final Color tint;
  final Color color;

  static const CategoryStyle _fallback = CategoryStyle(
    Color(0xFFE4EDDC),
    Color(0xFF004D32),
  );

  static const Map<String, CategoryStyle> _byId = {
    'ac-repair': CategoryStyle(Color(0xFFE0F2FE), Color(0xFF0369A1)), // sky
    'appliances': CategoryStyle(Color(0xFFE0E7FF), Color(0xFF3730A3)), // indigo
    'babysitter': CategoryStyle(Color(0xFFFCE7F3), Color(0xFFBE185D)), // pink
    'carpenter': CategoryStyle(Color(0xFFF5E6D3), Color(0xFF92400E)), // wood
    'cleaner': CategoryStyle(Color(0xFFCCFBF1), Color(0xFF0F766E)), // teal
    'driver': CategoryStyle(Color(0xFFFFEDD5), Color(0xFFC2410C)), // orange
    'electrician': CategoryStyle(Color(0xFFFEF3C7), Color(0xFFB45309)), // amber
    'gardener': CategoryStyle(Color(0xFFECFCCB), Color(0xFF3F6212)), // lime
    'mechanic': CategoryStyle(Color(0xFFE7E5E4), Color(0xFF44403C)), // stone
    'painter': CategoryStyle(Color(0xFFEDE9FE), Color(0xFF6D28D9)), // violet
    'pest-control': CategoryStyle(Color(0xFFFEE2E2), Color(0xFFB91C1C)), // red
    'plumber': CategoryStyle(Color(0xFFDBEAFE), Color(0xFF1D4ED8)), // blue
    'security': CategoryStyle(Color(0xFFD1FAE5), Color(0xFF047857)), // emerald
    'tailor': CategoryStyle(Color(0xFFFAE8FF), Color(0xFFA21CAF)), // fuchsia
    'tutor': CategoryStyle(Color(0xFFF3E8FF), Color(0xFF7E22CE)), // purple
  };

  static CategoryStyle of(String id) => _byId[id] ?? _fallback;
}
