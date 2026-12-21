import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter/services.dart';

import '../errors/app_exceptions.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../validators/validators.dart';

const int otpLength = 6;

/// Asks for the 6-digit OTP sent to [mobile]. Returns the code, or null if dismissed.
/// [onResend] requests a fresh OTP; its errors are shown inside the dialog.
Future<String?> showOtpDialog(
  BuildContext context, {
  required String mobile,
  required Future<void> Function() onResend,
  String? initialError,
}) {
  return showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _OtpDialog(
      mobile: mobile,
      onResend: onResend,
      initialError: initialError,
    ),
  );
}

class _OtpDialog extends StatefulWidget {
  const _OtpDialog({
    required this.mobile,
    required this.onResend,
    this.initialError,
  });

  final String mobile;
  final Future<void> Function() onResend;
  final String? initialError;

  @override
  State<_OtpDialog> createState() => _OtpDialogState();
}

class _OtpDialogState extends State<_OtpDialog> {
  static const int _cooldownSeconds = 30;
  final _code = TextEditingController();
  Timer? _timer;
  int _seconds = _cooldownSeconds;
  bool _resending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _error = widget.initialError;
    _startCooldown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _seconds = _cooldownSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_seconds <= 1) {
        t.cancel();
      }
      setState(() => _seconds--);
    });
  }

  Future<void> _resend() async {
    if (_resending || _seconds > 0) return;
    setState(() {
      _resending = true;
      _error = null;
    });
    try {
      await widget.onResend();
      if (!mounted) return;
      _code.clear();
      _startCooldown();
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final number =
        Validators.normalizeIndianMobile(widget.mobile) ?? widget.mobile;
    final ready = _code.text.length == otpLength;
    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      title: const Text('Verify mobile number', style: AppText.h2),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enter the $otpLength-digit OTP sent to +91 ${Validators.maskIndianMobile(number)}.',
            style: AppText.caption,
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _code,
            autofocus: true,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: otpLength,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() => _error = null),
            style: const TextStyle(
              fontSize: 26,
              letterSpacing: 14,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: '••••••',
              errorText: _error,
              errorMaxLines: 3,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ),
          ),
          const SizedBox(height: 8),
          OtpDeliveryHint(resendAvailable: _seconds == 0),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _seconds > 0 || _resending ? null : _resend,
              child: Text(
                _seconds > 0 ? 'Resend in ${_seconds}s' : 'Resend OTP',
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: ready ? () => Navigator.pop(context, _code.text) : null,
          child: const Text('Verify'),
        ),
      ],
    );
  }
}

class OtpDeliveryHint extends StatelessWidget {
  const OtpDeliveryHint({
    super.key,
    required this.resendAvailable,
    this.email = false,
  });

  final bool resendAvailable;
  final bool email;

  @override
  Widget build(BuildContext context) {
    final color = resendAvailable
        ? Theme.of(context).colorScheme.onSurface
        : AppColors.muted;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(Icons.info_outline, size: 14, color: color),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            email
                ? 'Did not receive the email? Please check your Spam or Junk folder, then tap Resend.'
                : 'Did not receive the OTP? Please check the Spam or Blocked folder in your Messages app, or check your other messaging apps. Then tap Resend.',
            style: TextStyle(fontSize: 11.5, height: 1.35, color: color),
          ),
        ),
      ],
    );
  }
}
