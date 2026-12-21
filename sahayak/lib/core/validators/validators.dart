import 'dart:math';

enum PasswordStrength { weak, fair, good, strong }

class Validators {
  Validators._();

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? required(String? v, [String label = 'This field']) =>
      (v == null || v.trim().isEmpty) ? '$label is required' : null;

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Email is required';
    return _email.hasMatch(v.trim()) ? null : 'Enter a valid email address';
  }

  /// Normalises an Indian mobile number to its 10 digits.
  /// Accepts "98765 43210", "+91 98765 43210", "919876543210", "09876543210".
  /// Returns null when the number is not a valid Indian mobile number.
  /// The backend must repeat this validation.
  static String? normalizeIndianMobile(String? input) {
    if (input == null) return null;
    var v = input.replaceAll(RegExp(r'[\s\-()]'), '');
    if (v.startsWith('+91')) {
      v = v.substring(3);
    } else if (v.length == 12 && v.startsWith('91')) {
      v = v.substring(2);
    } else if (v.length == 11 && v.startsWith('0')) {
      v = v.substring(1);
    }
    return RegExp(r'^[6-9]\d{9}$').hasMatch(v) ? v : null;
  }

  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return 'Mobile number is required';
    if (RegExp(r'[A-Za-z]').hasMatch(v)) {
      return 'Mobile number cannot contain letters';
    }
    return normalizeIndianMobile(v) == null
        ? 'Enter a valid 10-digit Indian mobile number starting with 6, 7, 8 or 9'
        : null;
  }

  static String maskIndianMobile(String? input) {
    final mobile = normalizeIndianMobile(input);
    final digits = mobile ?? input?.replaceAll(RegExp(r'\D'), '') ?? '';
    if (digits.isEmpty) return '••••';
    final visibleDigits = digits.length < 4 ? digits.length : 4;
    final hiddenDigits =
        List<String>.filled(digits.length - visibleDigits, '•').join();
    return '$hiddenDigits'
        '${digits.substring(digits.length - visibleDigits)}';
  }

  /// Password validation applied consistently on frontend and backend:
  /// - Minimum 8 characters (allows longer passwords, no 8-digit cap)
  /// - Must contain at least one letter and one number or special character
  /// - Rejects trivially predictable repeated-character strings
  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    if (v.length < 8) {
      return 'Password must be at least 8 characters long';
    }
    if (RegExp(r'^(.)\1+$').hasMatch(v)) {
      return 'Choose a less predictable password';
    }
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(v);
    final hasDigitOrSymbol = RegExp(r'[\d\W_]').hasMatch(v);
    if (!hasLetter || !hasDigitOrSymbol) {
      return 'Include at least one letter and one number or symbol';
    }
    return null;
  }

  /// Used when resetting a forgotten password: minimum 6 characters.
  /// The backend applies the same rule.
  static String? resetPassword(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    if (v.length < 6) return 'Password must be at least 6 characters long';
    if (RegExp(r'^(.)\1+$').hasMatch(v)) {
      return 'Choose a less predictable password';
    }
    return null;
  }

  /// A random 12-character password with upper, lower, digit and symbol,
  /// avoiding look-alike characters (0/O, 1/l/I).
  static String generateStrongPassword() {
    const upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ';
    const lower = 'abcdefghijkmnopqrstuvwxyz';
    const digits = '23456789';
    const symbols = '@#\$%&*!?';
    final rnd = Random.secure();
    String pick(String set) => set[rnd.nextInt(set.length)];
    final chars = [
      pick(upper),
      pick(lower),
      pick(digits),
      pick(symbols),
      for (var i = 0; i < 8; i++) pick(upper + lower + digits + symbols),
    ]..shuffle(rnd);
    return chars.join();
  }

  static PasswordStrength passwordStrength(String v) {
    if (v.length < 8) return PasswordStrength.weak;
    var score = 0;
    if (v.length >= 10) score++;
    if (RegExp(r'[a-z]').hasMatch(v) && RegExp(r'[A-Z]').hasMatch(v)) score++;
    if (RegExp(r'\d').hasMatch(v)) score++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(v)) score++;
    if (score >= 3) return PasswordStrength.strong;
    if (score == 2) return PasswordStrength.good;
    return PasswordStrength.fair;
  }

  /// Must match PrivacyRules.MINIMUM_AGE on the backend.
  static const int minimumAge = 18;

  /// Formats a date as yyyy-MM-dd, the format the backend expects.
  static String formatDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static String? dateOfBirth(DateTime? dob, {DateTime? today}) {
    if (dob == null) return 'Date of birth is required';
    final now = today ?? DateTime.now();
    var age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age >= minimumAge
        ? null
        : 'You must be $minimumAge or older to use Sahayak';
  }

  static String? Function(String?) confirmPassword(
    String Function() original,
  ) =>
      (v) {
        if (v == null || v.isEmpty) return 'Confirm your password';
        return v == original() ? null : 'Passwords do not match';
      };
}
