import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/common.dart';
import '../../data/models.dart';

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
  showToast(
    context,
    'Online payments are unavailable until secure payment verification is configured.',
  );
  return null;
}
