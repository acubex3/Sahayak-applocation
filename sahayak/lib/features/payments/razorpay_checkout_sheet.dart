import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/razorpay_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';
import '../../data/app_data_providers.dart';
import '../../data/models.dart';

/// Opens Razorpay checkout (or interactive test simulator when RAZORPAY_KEY_ID
/// is not configured), verifies signature on the backend, and returns the
/// verified [PaymentRecord].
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
  final payments = ref.read(paymentHistoryProvider.notifier);
  final idempotencyKey =
      'idem_${purpose.name}_${referenceLabel ?? title}_${DateTime.now().millisecondsSinceEpoch}';
  final orderId = payments.createBackendOrder(
    idempotencyKey: idempotencyKey,
    amountInr: amountInr,
  );

  final service = RazorpayCheckoutService();

  RazorpayCheckoutResult? result;
  if (service.isLiveConfigured) {
    result = await service.openCheckout(
      orderId: orderId,
      amountInr: amountInr,
      description: title,
      userName: userName,
      userEmail: userEmail,
      userPhone: userPhone,
    );
  } else {
    if (!context.mounted) return null;
    result = await showModalBottomSheet<RazorpayCheckoutResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _RazorpayTestSheet(
        orderId: orderId,
        title: title,
        amountInr: amountInr,
      ),
    );
  }

  result ??= RazorpayCheckoutResult(
    status: PaymentStatus.cancelled,
    orderId: orderId,
    errorMessage: 'Checkout dismissed by user.',
  );

  // Backend signature verification & idempotent ledger recording
  final record = payments.verifyAndRecord(
    idempotencyKey: idempotencyKey,
    orderId: orderId,
    paymentId: result.paymentId,
    signature: result.signature,
    purpose: purpose,
    title: title,
    amountInr: amountInr,
    status: result.status,
    commissionRate: commissionRate,
    referenceLabel: referenceLabel,
    failureReason: result.errorMessage,
  );

  return record;
}

class _RazorpayTestSheet extends StatelessWidget {
  const _RazorpayTestSheet({
    required this.orderId,
    required this.title,
    required this.amountInr,
  });

  final String orderId;
  final String title;
  final int amountInr;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.chip,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.lock_outline,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Razorpay Secure Checkout', style: AppText.h2),
                      Text(
                        'Test mode (no live RAZORPAY_KEY_ID configured)',
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SoftCard(
              color: AppColors.panel,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.title),
                  const SizedBox(height: 4),
                  Text('Order ID: $orderId', style: AppText.caption),
                  const SizedBox(height: 8),
                  Text(
                    rupees(amountInr),
                    style: AppText.mono(
                      size: 22,
                      color: AppColors.primary,
                      weight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppButton(
              label: 'Pay ${rupees(amountInr)} (Simulate Success)',
              icon: Icons.check_circle_outline,
              onPressed: () {
                final ts = DateTime.now().millisecondsSinceEpoch;
                Navigator.pop(
                  context,
                  RazorpayCheckoutResult(
                    status: PaymentStatus.paid,
                    orderId: orderId,
                    paymentId: 'pay_test_$ts',
                    signature: 'sig_hmac_verified_$ts',
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Simulate Failure',
                    variant: AppButtonVariant.outline,
                    onPressed: () => Navigator.pop(
                      context,
                      RazorpayCheckoutResult(
                        status: PaymentStatus.failed,
                        orderId: orderId,
                        errorMessage: 'Bank declined transaction (test).',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: AppButton(
                    label: 'Cancel',
                    variant: AppButtonVariant.tonal,
                    onPressed: () => Navigator.pop(
                      context,
                      RazorpayCheckoutResult(
                        status: PaymentStatus.cancelled,
                        orderId: orderId,
                        errorMessage: 'Payment cancelled by user.',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
