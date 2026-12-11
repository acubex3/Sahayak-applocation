import 'package:shared_preferences/shared_preferences.dart';

/// Non-sensitive local preferences. Never store tokens or passwords here.
class AppPrefs {
  AppPrefs._();
  static const _onboardingKey = 'onboarding_seen_v1';
  static const _recentSearchesKey = 'recent_searches_v1';
  static const _partnerInviteDismissedKey = 'partner_invite_dismissed_v1';
  static const _languageKey = 'app_language_v1';

  static Future<String?> language() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getString(_languageKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> setLanguage(String code) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_languageKey, code);
    } catch (_) {}
  }

  static Future<bool> onboardingSeen() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getBool(_onboardingKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setOnboardingSeen() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_onboardingKey, true);
    } catch (_) {}
  }

  static Future<List<String>> recentSearches() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getStringList(_recentSearchesKey) ?? const [];
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveRecentSearches(List<String> items) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setStringList(_recentSearchesKey, items.take(8).toList());
    } catch (_) {}
  }

  static Future<bool> partnerInviteDismissed() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getBool(_partnerInviteDismissedKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setPartnerInviteDismissed() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_partnerInviteDismissedKey, true);
    } catch (_) {}
  }
}
