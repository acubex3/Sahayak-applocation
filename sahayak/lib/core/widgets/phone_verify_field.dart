import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter/services.dart';

import '../errors/app_exceptions.dart';
import '../services/phone_verification.dart';
import '../theme/app_colors.dart';
import '../validators/validators.dart';
import 'common.dart';
import 'otp_dialog.dart' show OtpDeliveryHint, otpLength;

/// Phone number field with the OTP entry shown right below it.
/// [onChanged] reports the Firebase token once verified, and null when the number is edited.
class PhoneVerifyField extends StatefulWidget {
  const PhoneVerifyField({
    super.key,
    required this.controller,
    required this.onChanged,
    this.beforeSend,
    this.hint = 'Phone number',
    this.inputFormatters,
    this.initialToken,
    this.initialVerifiedMobile,
    this.sessionFactory = PhoneOtpSession.new,
  });

  final TextEditingController controller;
  final void Function(String? token, String? mobile) onChanged;
  final Future<void> Function(String mobile)? beforeSend;
  final String hint;
  final List<TextInputFormatter>? inputFormatters;
  final String? initialToken;
  final String? initialVerifiedMobile;
  final PhoneOtpSessionFactory sessionFactory;

  @override
  State<PhoneVerifyField> createState() => _PhoneVerifyFieldState();
}

enum _Step { idle, sending, otpSent, confirming, verified }

class _PhoneVerifyFieldState extends State<PhoneVerifyField> {
  static const int _cooldown = 30;
  final _otp = TextEditingController();
  PhoneOtpVerificationSession? _session;
  int _operationId = 0;
  Timer? _timer;
  int _seconds = 0;
  _Step _step = _Step.idle;
  String? _error;
  String? _token;
  String? _verifiedMobile;

  @override
  void initState() {
    super.initState();
    if (widget.initialToken != null &&
        widget.initialVerifiedMobile != null &&
        widget.initialVerifiedMobile ==
            Validators.normalizeIndianMobile(widget.controller.text)) {
      _token = widget.initialToken;
      _verifiedMobile = widget.initialVerifiedMobile;
      _step = _Step.verified;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otp.dispose();
    super.dispose();
  }

  String? get _currentMobile =>
      Validators.normalizeIndianMobile(widget.controller.text);

  void _startCooldown() {
    _timer?.cancel();
    _seconds = _cooldown;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _seconds--);
      if (_seconds <= 0) t.cancel();
    });
  }

  void _onPhoneEdited(String _) {
    final changed = _currentMobile != _verifiedMobile;
    if (_step == _Step.verified && changed) {
      _token = null;
      _verifiedMobile = null;
      widget.onChanged(null, null);
    }
    if (_step != _Step.idle && changed) {
      _operationId++;
      _timer?.cancel();
      _otp.clear();
      setState(() {
        _step = _Step.idle;
        _error = null;
        _session = null;
      });
    }
  }

  Future<void> _sendOtp() async {
    final problem = Validators.phone(widget.controller.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    final mobile = _currentMobile ?? widget.controller.text.trim();
    final operationId = ++_operationId;
    setState(() {
      _step = _Step.sending;
      _error = null;
    });
    try {
      await widget.beforeSend?.call(mobile);
      if (!mounted || operationId != _operationId) return;
      final session = widget.sessionFactory(mobile);
      _session = session;
      final instant = await session.send();
      if (!mounted || operationId != _operationId) return;
      if (instant != null) {
        _markVerified(instant, mobile);
        return;
      }
      _otp.clear();
      _startCooldown();
      setState(() => _step = _Step.otpSent);
    } catch (e) {
      if (!mounted || operationId != _operationId) return;
      setState(() {
        _step = _Step.idle;
        _error = e is AppException
            ? e.message
            : 'Could not send the OTP. Please try again.';
      });
    }
  }

  Future<void> _confirm() async {
    final code = _otp.text.trim();
    if (code.length != otpLength) {
      setState(() => _error = 'Enter the $otpLength-digit OTP.');
      return;
    }
    final mobile = _currentMobile ?? widget.controller.text.trim();
    final operationId = ++_operationId;
    setState(() {
      _step = _Step.confirming;
      _error = null;
    });
    try {
      final token = await _session!.confirm(code);
      if (!mounted || operationId != _operationId) return;
      _markVerified(token, mobile);
    } catch (e) {
      if (!mounted || operationId != _operationId) return;
      setState(() {
        _step = _Step.otpSent;
        _error = e is AppException
            ? e.message
            : 'Could not verify the OTP. Please try again.';
      });
    }
  }

  void _markVerified(String token, String mobile) {
    _timer?.cancel();
    setState(() {
      _step = _Step.verified;
      _token = token;
      _verifiedMobile = Validators.normalizeIndianMobile(mobile) ?? mobile;
      _error = null;
    });
    widget.onChanged(token, _verifiedMobile);
  }

  @override
  Widget build(BuildContext context) {
    final verified = _step == _Step.verified;
    final busy = _step == _Step.sending || _step == _Step.confirming;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppTextField(
          hint: widget.hint,
          icon: Icons.phone_outlined,
          controller: widget.controller,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          inputFormatters: widget.inputFormatters,
          onChanged: _onPhoneEdited,
          validator: (v) =>
              Validators.phone(v) ??
              (_token == null ? 'Verify your mobile number with OTP' : null),
          suffix: verified
              ? const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child:
                      Icon(Icons.verified, color: AppColors.success, size: 22),
                )
              : TextButton(
                  onPressed: busy || _step == _Step.otpSent && _seconds > 0
                      ? null
                      : _sendOtp,
                  child: Text(
                    _step == _Step.sending
                        ? 'Sending...'
                        : _step == _Step.otpSent
                            ? (_seconds > 0 ? 'Resend ${_seconds}s' : 'Resend')
                            : 'Verify',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
        ),
        if (verified)
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 6, 0, 0),
            child: Text(
              'Mobile number verified',
              style: TextStyle(fontSize: 11.5, color: AppColors.success),
            ),
          ),
        if (_step == _Step.sending) ...[
          const SizedBox(height: 8),
          const LinearProgressIndicator(minHeight: 2),
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 8, 0, 0),
            child: Text(
              'Connecting to secure phone verification. If a security check appears, complete it to continue. This can take up to 90 seconds.',
              style: TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
          ),
        ],
        if (_step == _Step.otpSent || _step == _Step.confirming) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _otp,
                  keyboardType: TextInputType.number,
                  maxLength: otpLength,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(fontSize: 15, letterSpacing: 6),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'Enter $otpLength-digit OTP',
                    hintStyle:
                        const TextStyle(fontSize: 12.5, letterSpacing: 0),
                    prefixIcon: const Icon(Icons.sms_outlined, size: 18),
                    filled: true,
                    fillColor: Colors.white,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 15,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                  onSubmitted: (_) => _confirm(),
                ),
              ),
              const SizedBox(width: 8),
              AppButton(
                label: _step == _Step.confirming ? 'Checking...' : 'Confirm',
                onPressed: busy ? null : _confirm,
                isLoading: _step == _Step.confirming,
                expand: false,
                height: 46,
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 6, 0, 0),
            child: Text(
              'OTP sent by SMS. It can take up to a minute.',
              style: TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 0, 0),
            child: OtpDeliveryHint(resendAvailable: _seconds == 0),
          ),
        ],
        if (_error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 0, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _error!,
                  style:
                      const TextStyle(fontSize: 11.5, color: AppColors.error),
                ),
                if (_step == _Step.idle)
                  TextButton(
                    onPressed: _sendOtp,
                    child: const Text('Try phone verification again'),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
