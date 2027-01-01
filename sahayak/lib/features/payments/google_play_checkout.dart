import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/network/api_endpoints.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import 'google_play_billing_service.dart';

Future<bool> showGooglePlayPlanCheckout(
  BuildContext context,
  WidgetRef ref, {
  required String purpose,
  required String planType,
  required String productId,
}) async {
  try {
    final purchase = await ref
        .read(googlePlayBillingServiceProvider)
        .purchaseProduct(productId);
    if (purchase == null) {
      if (context.mounted) showToast(context, 'Purchase cancelled.');
      return false;
    }
    final response = await ref
        .read(apiClientProvider)
        .post(
          ApiEndpoints.googlePlayPurchaseVerify,
          body: {
            'purpose': purpose,
            'referenceId': planType,
            'productId': productId,
            'purchaseToken': purchase.verificationData.serverVerificationData,
          },
        );
    final data = response['data'];
    if (data is! Map<String, dynamic> || data['status'] != 'PAID') {
      throw const FormatException(
        'Google Play did not return a verified purchase status.',
      );
    }
    if (data['consumptionPending'] == true) {
      if (context.mounted) {
        await showAppAlertDialog(
          context,
          title: 'Plan access activated',
          message:
              'Your plan is active, but Google Play is still finalizing '
              'the purchase. Do not purchase again; check your access status '
              'or contact support.',
          primaryLabel: 'OK',
          onPrimary: () {},
        );
      }
    }
    return true;
  } on PlayBillingException catch (error) {
    if (context.mounted) {
      await showAppAlertDialog(
        context,
        title: 'Google Play purchase unavailable',
        message: error.message,
        primaryLabel: 'OK',
        onPrimary: () {},
      );
    }
    return false;
  } on AppException catch (error) {
    if (context.mounted) {
      await showAppAlertDialog(
        context,
        title: 'Purchase is being confirmed',
        message:
            '${error.message} Do not purchase again. Check your access status before retrying.',
        primaryLabel: 'OK',
        onPrimary: () {},
      );
    }
    return false;
  }
}
