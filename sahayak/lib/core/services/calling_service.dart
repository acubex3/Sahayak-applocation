import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../validators/validators.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/common.dart';

class CallingService {
  CallingService._();

  /// Opens the device's native phone dialer after optional confirmation.
  /// Never exposes raw phone numbers before permitted booking stages.
  static Future<void> callPhone(
    BuildContext context, {
    required String rawPhone,
    required String recipientName,
    bool confirmFirst = true,
  }) async {
    final normalized = Validators.normalizeIndianMobile(rawPhone);
    final dialNumber = normalized != null
        ? '+91$normalized'
        : rawPhone.replaceAll(RegExp(r'[\s\-()]'), '');

    if (dialNumber.isEmpty) {
      showToast(context, 'Phone number is not available.');
      return;
    }

    if (confirmFirst) {
      final ok = await showConfirmDialog(
        context,
        title: 'Call $recipientName?',
        message: 'This will open your phone dialer to call $recipientName.',
        confirmLabel: 'Call Now',
      );
      if (!ok || !context.mounted) return;
    }

    final uri = Uri(scheme: 'tel', path: dialNumber);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        showToast(context, 'Could not open the phone dialer on this device.');
      }
    } catch (_) {
      if (context.mounted) {
        showToast(context, 'Phone calling is unavailable on this device.');
      }
    }
  }
}
