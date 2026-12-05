import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../app/config/app_config.dart';
import '../../data/models.dart';

/// Public Razorpay Key ID from centralized [AppConfig].

class RazorpayCheckoutResult {
  const RazorpayCheckoutResult({
    required this.status,
    this.paymentId,
    this.orderId,
    this.signature,
    this.errorMessage,
  });

  final PaymentStatus status;
  final String? paymentId;
  final String? orderId;
  final String? signature;
  final String? errorMessage;
}

/// Wraps [Razorpay] SDK checkout.
/// Orders MUST be generated on the backend and signatures MUST be verified
/// on the backend before activating subscriptions or marking bookings paid.
class RazorpayCheckoutService {
  Razorpay? _razorpay;

  bool get isLiveConfigured => AppConfig.razorpayKeyId.isNotEmpty;

  Future<RazorpayCheckoutResult> openCheckout({
    required String orderId,
    required int amountInr,
    required String description,
    required String userName,
    required String userEmail,
    required String userPhone,
  }) async {
    if (!isLiveConfigured) {
      throw StateError(
        'RAZORPAY_KEY_ID is not configured. Use --dart-define=RAZORPAY_KEY_ID=rzp_... for live checkout.',
      );
    }

    final completer = Completer<RazorpayCheckoutResult>();
    _razorpay = Razorpay();

    _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS, (
      PaymentSuccessResponse res,
    ) {
      if (!completer.isCompleted) {
        completer.complete(
          RazorpayCheckoutResult(
            status: PaymentStatus.paid,
            paymentId: res.paymentId,
            orderId: res.orderId ?? orderId,
            signature: res.signature,
          ),
        );
      }
      dispose();
    });

    _razorpay!.on(Razorpay.EVENT_PAYMENT_ERROR, (
      PaymentFailureResponse res,
    ) {
      if (!completer.isCompleted) {
        final cancelled = res.code == Razorpay.PAYMENT_CANCELLED;
        completer.complete(
          RazorpayCheckoutResult(
            status: cancelled ? PaymentStatus.cancelled : PaymentStatus.failed,
            orderId: orderId,
            errorMessage: res.message ?? 'Payment failed or cancelled.',
          ),
        );
      }
      dispose();
    });

    _razorpay!.on(Razorpay.EVENT_EXTERNAL_WALLET, (
      ExternalWalletResponse res,
    ) {
      debugPrint('External wallet selected: ${res.walletName}');
    });

    final options = {
      'key': AppConfig.razorpayKeyId,
      'amount': amountInr * 100, // paise
      'name': 'SAHAYAK',
      'order_id': orderId,
      'description': description,
      'prefill': {
        'name': userName,
        'email': userEmail,
        'contact': userPhone,
      },
      'theme': {'color': '#004D32'},
    };

    try {
      _razorpay!.open(options);
    } catch (e) {
      dispose();
      return RazorpayCheckoutResult(
        status: PaymentStatus.failed,
        orderId: orderId,
        errorMessage: e.toString(),
      );
    }

    return completer.future;
  }

  void dispose() {
    _razorpay?.clear();
    _razorpay = null;
  }
}
