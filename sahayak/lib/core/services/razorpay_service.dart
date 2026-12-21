import 'dart:async';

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

  bool get isLiveConfigured =>
      AppConfig.paymentRuntimeConfigLoaded &&
      AppConfig.paymentsEnabled &&
      AppConfig.paymentMode == 'ONLINE' &&
      AppConfig.paymentGateway == 'RAZORPAY' &&
      AppConfig.runtimeRazorpayKeyId.isNotEmpty;

  Future<RazorpayCheckoutResult> openCheckout({
    required String orderId,
    required int amountInr,
    required String description,
    required String userName,
    required String userEmail,
    required String userPhone,
    required void Function(String walletName) onExternalWallet,
  }) async {
    if (!isLiveConfigured) {
      throw StateError(
        'Runtime Razorpay configuration is not available for online checkout.',
      );
    }

    final completer = Completer<RazorpayCheckoutResult>();
    _razorpay = Razorpay();

    _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse res) {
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

    _razorpay!.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse res) {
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

    _razorpay!.on(Razorpay.EVENT_EXTERNAL_WALLET, (ExternalWalletResponse res) {
      onExternalWallet(
        res.walletName?.trim().isNotEmpty == true
            ? res.walletName!.trim()
            : 'External wallet',
      );
    });

    final options = {
      'key': AppConfig.runtimeRazorpayKeyId,
      'amount': amountInr * 100, // paise
      'name': 'SAHAYAK',
      'order_id': orderId,
      'description': description,
      'prefill': {'name': userName, 'email': userEmail, 'contact': userPhone},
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
