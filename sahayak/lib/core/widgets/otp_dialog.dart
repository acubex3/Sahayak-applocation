
import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter/services.dart';

import '../errors/app_exceptions.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../validators/validators.dart';

const int otpLength = 6;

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
  final _focusNode = FocusNode();

  Timer? _timer;

  int _seconds = _cooldownSeconds;
  bool _resending = false;
  String? _error;

  bool get _ready => _code.text.length == otpLength;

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
    _focusNode.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();

    setState(() => _seconds = _cooldownSeconds);

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (_seconds <= 1) {
          timer.cancel();
          setState(() => _seconds = 0);
        } else {
          setState(() => _seconds--);
        }
      },
    );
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
      if (mounted) {
        setState(() => _error = e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _resending = false);
      }
    }
  }

  void _verify() {
    if (!_ready) return;
    Navigator.pop(context, _code.text);
  }

  @override
  Widget build(BuildContext context) {
    final number =
        Validators.normalizeIndianMobile(widget.mobile) ?? widget.mobile;

    final maskedNumber = Validators.maskIndianMobile(number);

    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      contentPadding: const EdgeInsets.fromLTRB(22, 12, 22, 8),
      titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 0),

      title: Column(
        children: [
          Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(
              color: AppColors.successBg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.verified_user_outlined,
              color: AppColors.primary,
              size: 29,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Verify mobile number',
            textAlign: TextAlign.center,
            style: AppText.h2,
          ),
        ],
      ),

      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Enter the 6-digit verification code sent to',
            textAlign: TextAlign.center,
            style: AppText.caption.copyWith(
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 5),

          Text(
            '+91 $maskedNumber',
            textAlign: TextAlign.center,
            style: AppText.title.copyWith(
              fontSize: 15,
              color: AppColors.primary,
            ),
          ),

          const SizedBox(height: 22),

          // OTP input
          TextField(
            controller: _code,
            focusNode: _focusNode,
            autofocus: true,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: otpLength,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
            ],
            onChanged: (_) {
              setState(() => _error = null);
            },
            onSubmitted: (_) {
              if (_ready) _verify();
            },
            style: const TextStyle(
              fontSize: 25,
              letterSpacing: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: '------',
              hintStyle: TextStyle(
                color: AppColors.muted.withValues(alpha: 0.45),
                letterSpacing: 11,
                fontSize: 23,
              ),
              filled: true,
              fillColor: AppColors.panel,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 17,
              ),
              errorText: _error,
              errorMaxLines: 3,
              errorStyle: const TextStyle(
                fontSize: 11,
                height: 1.3,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: const BorderSide(
                  color: AppColors.border,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.5,
                ),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: const BorderSide(
                  color: AppColors.error,
                ),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: const BorderSide(
                  color: AppColors.error,
                  width: 1.5,
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          OtpDeliveryHint(
            resendAvailable: _seconds == 0,
          ),

          const SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_resending) ...[
                const SizedBox(
                  height: 15,
                  width: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Sending OTP...',
                  style: AppText.caption,
                ),
              ] else ...[
                Text(
                  _seconds > 0
                      ? 'Resend available in ${_seconds}s'
                      : 'Didn’t receive the code?',
                  style: AppText.caption,
                ),
                TextButton(
                  onPressed: _seconds > 0 ? null : _resend,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    'Resend OTP',
                    style: TextStyle(
                      color: _seconds > 0
                          ? AppColors.muted
                          : AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),

      actionsPadding: const EdgeInsets.fromLTRB(22, 10, 22, 20),

      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _resending
                    ? null
                    : () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.text,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
                child: const Text('Cancel'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: _ready ? _verify : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  disabledBackgroundColor: AppColors.border,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
                child: const Text(
                  'Verify',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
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
        ? AppColors.text
        : AppColors.muted;

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              email
                  ? 'Check your Spam or Junk folder if you cannot find the email.'
                  : 'Check your messages and blocked messages if the OTP has not arrived.',
              style: TextStyle(
                fontSize: 11.5,
                height: 1.4,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
