import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config/app_config.dart';
import '../../core/widgets/common.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/services/razorpay_service.dart';
import '../../data/app_data_providers.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

Future<PaymentRecord?> showRazorpayCheckout(
  BuildContext context,
  WidgetRef ref, {
  required PaymentPurpose purpose,
  required String title,
  required int amountInr,
  required String userName,
  required String userEmail,
  required String userPhone,
  double commissionRate = 0.10,
  String? referenceLabel,
}) async {
  if (!AppConfig.paymentRuntimeConfigLoaded) {
    showToast(context,
        'Online payments are unavailable until secure payment verification is configured.');
    return null;
  }
  if (!AppConfig.paymentsEnabled ||
      AppConfig.paymentMode == 'FREE' ||
      AppConfig.paymentMode == 'PAY_AFTER_SERVICE') {
    showToast(
        context, 'Online payment is not required in the current payment mode.');
    return null;
  }
  if (AppConfig.paymentMode != 'ONLINE' ||
      AppConfig.paymentGateway != 'RAZORPAY' ||
      AppConfig.runtimeRazorpayKeyId.isEmpty) {
    showToast(context,
        'Online payments are unavailable until secure payment verification is configured.');
    return null;
  }
  final purposeCode = switch (purpose) {
    PaymentPurpose.booking => 'BOOKING',
    PaymentPurpose.commissionSettlement => 'COMMISSION_SETTLEMENT',
    PaymentPurpose.subscription => 'SUBSCRIPTION',
  };

  try {
    final api = ref.read(apiClientProvider);
    final random = Random.secure();
    final idempotencyKey =
        '${DateTime.now().microsecondsSinceEpoch}-${random.nextInt(1 << 32)}';
    final orderResponse = await api.post(
      ApiEndpoints.paymentOrders,
      body: {
        'purpose': purposeCode,
        if (referenceLabel != null) 'referenceId': referenceLabel,
      },
      idempotencyKey: idempotencyKey,
    );
    final order = orderResponse['data'] as Map<String, dynamic>;
    final localOrderId = order['id'] as String;
    final gatewayOrderId = order['orderId'] as String;
    final orderAmount = (order['amountInr'] as num).toInt();
    if (orderAmount <= 0 || gatewayOrderId.isEmpty) {
      throw StateError('The payment order is invalid.');
    }

    final checkout = RazorpayCheckoutService();
    final result = await checkout.openCheckout(
      orderId: gatewayOrderId,
      amountInr: orderAmount,
      description: title,
      userName: userName,
      userEmail: userEmail,
      userPhone: userPhone,
    );
    if (result.status != PaymentStatus.paid ||
        result.paymentId == null ||
        result.signature == null) {
      if (context.mounted && result.status == PaymentStatus.failed) {
        showToast(context, result.errorMessage ?? 'Payment was not completed.');
      }
      return null;
    }

    final verification = await api.post(
      ApiEndpoints.paymentVerify,
      body: {
        'orderId': localOrderId,
        'paymentId': result.paymentId,
        'signature': result.signature,
      },
    );
    final record = PaymentRecord.fromJson(
      verification['data'] as Map<String, dynamic>,
    );
    if (record.status != PaymentStatus.paid || record.paymentId == null) {
      throw StateError('Payment verification was not confirmed.');
    }
    ref.read(paymentHistoryProvider.notifier).recordVerified(record);
    return record;
  } catch (_) {
    if (context.mounted) {
      showToast(
          context, 'Payment could not be verified. No payment was recorded.');
    }
    return null;
  }
}
