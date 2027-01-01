import 'package:shared_preferences/shared_preferences.dart';

/// Non-sensitive local preferences. Never store tokens or passwords here.
class AppPrefs {
  AppPrefs._();
  static const _onboardingKey = 'onboarding_seen_v1';
  static const _recentSearchesKey = 'recent_searches_v1';
  static const _partnerInviteDismissedKey = 'partner_invite_dismissed_v1';
  static const _languageKey = 'app_language_v1';
  static const _startupPermissionsAskedKey = 'startup_permissions_asked_v1';
  static const _savedAddressesKey = 'saved_addresses_v1';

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

  static Future<bool> startupPermissionsAsked() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getBool(_startupPermissionsAskedKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> setStartupPermissionsAsked() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_startupPermissionsAskedKey, true);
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

  static Future<Map<String, String>> savedAddresses() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(_savedAddressesKey);
      if (raw == null || raw.isEmpty) return const {};
      final decoded = Uri.splitQueryString(raw);
      return Map<String, String>.from(decoded);
    } catch (_) {
      return const {};
    }
  }

  static Future<void> saveAddress(String label, String address) async {
    try {
      final p = await SharedPreferences.getInstance();
      final existing = await savedAddresses();
      if (address.trim().isEmpty) {
        existing.remove(label);
      } else {
        existing[label] = address.trim();
      }
      await p.setString(
        _savedAddressesKey,
        Uri(queryParameters: existing).query,
      );
    } catch (_) {}
  }
}
