import 'dart:math';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/config/app_config.dart';
import '../../app/routes/route_names.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/errors/app_exceptions.dart';
import '../../core/services/razorpay_service.dart';
import '../../core/services/analytics_service.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/common.dart';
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
  Future<void> showPaymentAlert(String title, String message) async {
    if (!context.mounted) return;
    await showAppAlertDialog(
      context,
      title: title,
      message: message,
      primaryLabel: 'View payment history',
      onPrimary: () => context.go(RouteNames.payments),
    );
  }

  final isSubscription = switch (purpose) {
    PaymentPurpose.subscription ||
    PaymentPurpose.liveWorkPostSubscription ||
    PaymentPurpose.liveWorkAcceptSubscription => true,
    PaymentPurpose.booking || PaymentPurpose.commissionSettlement => false,
  };

  Future<void> cancelPendingPayment(PaymentRecord pending) async {
    try {
      await ref
          .read(apiClientProvider)
          .post(ApiEndpoints.paymentOrderCancel(pending.id));
    } on AppException catch (error) {
      if (context.mounted) {
        await showPaymentAlert(
          'Could not cancel pending payment',
          error.message,
        );
      }
      return;
    }

    if (!context.mounted) return;
    try {
      await ref.read(paymentHistoryProvider.notifier).refresh();
    } on AppException catch (error) {
      if (context.mounted) {
        showToast(
          context,
          'Payment cancelled, but history could not refresh: ${error.message}',
        );
      }
      return;
    }

    if (context.mounted) {
      showToast(context, 'Pending payment cancelled. You can now try again.');
    }
  }

  Future<PaymentRecord?> findPendingSubscriptionPayment() async {
    await ref.read(paymentHistoryProvider.notifier).refresh();
    for (final payment in ref.read(paymentHistoryProvider)) {
      if (payment.status == PaymentStatus.created &&
          payment.purpose == purpose &&
          payment.referenceLabel == referenceLabel) {
        return payment;
      }
    }
    return null;
  }

  Future<void> showPendingPaymentAlert(PaymentRecord pending) async {
    if (!context.mounted) return;
    await showAppAlertDialog(
      context,
      title: 'Pending payment',
      message:
          'A payment for this plan is still pending. Cancel it to start a new purchase.',
      primaryLabel: 'Cancel pending payment',
      onPrimary: () {
        unawaited(cancelPendingPayment(pending));
      },
    );
  }

  if (!AppConfig.paymentRuntimeConfigLoaded) {
    await showPaymentAlert(
      'Payment gateway not configured',
      'Online payments are unavailable until secure payment verification is configured.',
    );
    return null;
  }
  if (!AppConfig.paymentsEnabled ||
      AppConfig.paymentMode == 'FREE' ||
      AppConfig.paymentMode == 'PAY_AFTER_SERVICE') {
    showToast(
      context,
      'Online payment is not required in the current payment mode.',
    );
    return null;
  }
  if (AppConfig.paymentMode != 'ONLINE' ||
      AppConfig.paymentGateway != 'RAZORPAY' ||
      AppConfig.runtimeRazorpayKeyId.isEmpty) {
    await showPaymentAlert(
      'Payment gateway not configured',
      'Online payments are unavailable until secure payment verification is configured.',
    );
    return null;
  }
  final purposeCode = switch (purpose) {
    PaymentPurpose.booking => 'BOOKING',
    PaymentPurpose.commissionSettlement => 'COMMISSION_SETTLEMENT',
    PaymentPurpose.subscription => 'SUBSCRIPTION',
    PaymentPurpose.liveWorkPostSubscription => 'LIVE_WORK_POST_SUBSCRIPTION',
    PaymentPurpose.liveWorkAcceptSubscription =>
      'LIVE_WORK_ACCEPT_SUBSCRIPTION',
  };
  var paymentSubmitted = false;
  String? localOrderId;
  PaymentRecord? fallbackRecord;

  Future<PaymentRecord?> resolveAfterSubmission() async {
    final latest = await _refreshPaymentStatus(ref, localOrderId);
    final record = latest ?? fallbackRecord;
    if (record?.status == PaymentStatus.paid) {
      ref.read(paymentHistoryProvider.notifier).recordVerified(record!);
      return record;
    }
    if (record?.status == PaymentStatus.failed) {
      await showPaymentAlert(
        'Payment failed',
        'Payment could not be completed. No subscription was activated.',
      );
      return record;
    }
    final isSubscription =
        purpose == PaymentPurpose.subscription ||
        purpose == PaymentPurpose.liveWorkPostSubscription ||
        purpose == PaymentPurpose.liveWorkAcceptSubscription;
    await showPaymentAlert(
      isSubscription
          ? 'Payment received, activating your plan'
          : 'Payment received, confirming it',
      isSubscription
          ? 'Your payment was received. We are confirming it with Razorpay and refreshing your subscription status.'
          : 'Your payment was received. We are confirming it with Razorpay. Check payment history before trying again.',
    );
    return record;
  }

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
    final orderId = order['id'] as String;
    localOrderId = orderId;
    final gatewayOrderId = order['orderId'] as String;
    final orderAmount = (order['amountInr'] as num).toInt();
    final publicKeyId = order['publicKeyId'] as String?;
    if (publicKeyId == null ||
        publicKeyId.isEmpty ||
        publicKeyId != AppConfig.runtimeRazorpayKeyId) {
      throw StateError(
        'The payment order key does not match the configured gateway.',
      );
    }
    fallbackRecord = PaymentRecord.fromJson(order);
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
      onExternalWallet: (walletName) {
        if (context.mounted) {
          showToast(
            context,
            '$walletName selected. Complete the payment in your wallet.',
          );
        }
      },
    );
    if (result.status == PaymentStatus.cancelled ||
        result.status == PaymentStatus.failed) {
      try {
        await api.post(ApiEndpoints.paymentOrderCancel(orderId));
        await ref.read(paymentHistoryProvider.notifier).refresh();
      } on AppException catch (error) {
        if (context.mounted) {
          await showPaymentAlert(
            'Could not close payment order',
            error.message,
          );
        }
        return null;
      }
      if (context.mounted && result.status == PaymentStatus.cancelled) {
        showToast(context, 'Payment cancelled. No payment was recorded.');
      } else if (context.mounted) {
        await showPaymentAlert(
          'Payment failed',
          'Payment could not be completed. No subscription was activated.',
        );
      }
      return null;
    }
    if (result.status != PaymentStatus.paid) return null;
    paymentSubmitted = true;
    final paymentId = result.paymentId;
    final signature = result.signature;
    if (paymentId == null ||
        paymentId.isEmpty ||
        signature == null ||
        signature.isEmpty) {
      throw StateError('Payment confirmation details are incomplete.');
    }

    final verification = await api.post(
      ApiEndpoints.paymentVerify,
      body: {
        'orderId': localOrderId,
        'paymentId': paymentId,
        'signature': signature,
      },
    );
    final record = PaymentRecord.fromJson(
      verification['data'] as Map<String, dynamic>,
    );
    if (record.status == PaymentStatus.failed) {
      await showPaymentAlert(
        'Payment failed',
        'Payment verification failed. No subscription was activated.',
      );
      return null;
    }
    if (record.status != PaymentStatus.paid || record.paymentId == null) {
      return resolveAfterSubmission();
    }
    unawaited(AnalyticsService.logPayment(purposeCode, record.amountInr));
    ref.read(paymentHistoryProvider.notifier).recordVerified(record);
    return record;
  } on AppException catch (error) {
    if (context.mounted && paymentSubmitted) {
      return resolveAfterSubmission();
    } else if (context.mounted) {
      final statusCode = error.statusCode;
      if (statusCode != null && statusCode >= 500) {
        await showAppAlertDialog(
          context,
          title: 'Payment service is busy',
          message: 'Please try again.',
          primaryLabel: 'Try again',
          onPrimary: () {
            showRazorpayCheckout(
              context,
              ref,
              purpose: purpose,
              title: title,
              amountInr: amountInr,
              userName: userName,
              userEmail: userEmail,
              userPhone: userPhone,
              commissionRate: commissionRate,
              referenceLabel: referenceLabel,
            );
          },
        );
      } else {
        if (statusCode == 409 && isSubscription) {
          try {
            final pending = await findPendingSubscriptionPayment();
            if (pending != null) {
              await showPendingPaymentAlert(pending);
            } else if (context.mounted) {
              await showPaymentAlert('Unable to start payment', error.message);
            }
          } on AppException catch (historyError) {
            if (context.mounted) {
              await showPaymentAlert(
                'Could not check pending payment',
                historyError.message,
              );
            }
          }
        } else {
          await showPaymentAlert('Unable to start payment', error.message);
        }
      }
    }
    return null;
  } on StateError {
    if (context.mounted && paymentSubmitted) {
      return resolveAfterSubmission();
    } else if (context.mounted) {
      await showPaymentAlert(
        'Payment failed',
        'Payment could not be completed. Please try again.',
      );
    }
    return null;
  }
}

Future<PaymentRecord?> _refreshPaymentStatus(
  WidgetRef ref,
  String? localOrderId,
) async {
  if (localOrderId == null) return null;
  PaymentRecord? latest;
  for (var attempt = 0; attempt < 5; attempt++) {
    try {
      final response = await ref
          .read(apiClientProvider)
          .get(ApiEndpoints.paymentHistory);
      final rows = response['data'];
      if (rows is List) {
        for (final item in rows) {
          if (item is Map<String, dynamic> && item['id'] == localOrderId) {
            latest = PaymentRecord.fromJson(item);
            if (latest.status == PaymentStatus.paid ||
                latest.status == PaymentStatus.failed ||
                latest.status == PaymentStatus.refundPending ||
                latest.status == PaymentStatus.refunded ||
                latest.status == PaymentStatus.refundFailed) {
              return latest;
            }
            break;
          }
        }
      }
    } on AppException {
      // Payment history may be briefly unavailable while the provider webhook is pending.
    }
    if (attempt < 4) {
      await Future<void>.delayed(const Duration(seconds: 2));
    }
  }
  return latest;
}
