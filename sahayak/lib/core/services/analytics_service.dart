import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';

class AnalyticsService {
  AnalyticsService._();

  static Future<void> logLogin(String method) async {
    if (kIsWeb) return;
    await FirebaseAnalytics.instance.logLogin(loginMethod: method);
  }

  static Future<void> logSignUp(String method) async {
    if (kIsWeb) return;
    await FirebaseAnalytics.instance.logSignUp(signUpMethod: method);
  }

  static Future<void> logBookingCreated(String bookingId) async {
    if (kIsWeb) return;
    await FirebaseAnalytics.instance.logEvent(
      name: 'booking_created',
      parameters: {'booking_id': bookingId},
    );
  }

  static Future<void> logPayment(String purpose, int amountInr) async {
    if (kIsWeb) return;
    await FirebaseAnalytics.instance.logPurchase(
      currency: 'INR',
      value: amountInr.toDouble(),
      parameters: {'payment_purpose': purpose},
    );
  }
}
