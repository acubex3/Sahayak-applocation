import 'package:flutter_test/flutter_test.dart';
import 'package:sahayak/core/services/phone_verification.dart';

void main() {
  test('Firebase SMS language follows the selected app language', () {
    expect(PhoneVerification.firebaseLanguageCodeFor('en'), 'en');
    expect(PhoneVerification.firebaseLanguageCodeFor('hi'), 'hi');
    expect(PhoneVerification.firebaseLanguageCodeFor('hi-Latn'), 'hi');
    expect(PhoneVerification.firebaseLanguageCodeFor('kn'), 'kn');
  });
}
