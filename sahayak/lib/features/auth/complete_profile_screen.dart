import 'dart:io';

import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/routes/route_names.dart';
import '../../core/errors/app_exceptions.dart';
import '../../core/services/media_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/otp_dialog.dart' show OtpDeliveryHint;
import '../../data/models.dart';
import '../../data/providers.dart';
import 'auth_widgets.dart';

/// Shown once after a Google sign-in creates an account that still needs its
/// mobile number and the remaining details.
class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  ConsumerState<CompleteProfileScreen> createState() =>
      _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends ConsumerState<CompleteProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mobile = TextEditingController();
  final _otp = TextEditingController();
  final _shop = TextEditingController();
  final _address = TextEditingController();
  final _location = TextEditingController();
  final _dob = TextEditingController();
  DateTime? _dobValue;

  String? _categoryId;
  double? _lat;
  double? _lng;
  String? _idPath;
  String? _idName;
  bool _terms = false;
  bool _termsError = false;
  bool _idError = false;
  bool _otpSent = false;
  bool _sendingOtp = false;
  bool _locating = false;
  bool _submitting = false;

  bool get _isPartner => ref.read(sessionProvider).role == UserRole.partner;

  @override
  void dispose() {
    _mobile.dispose();
    _otp.dispose();
    _shop.dispose();
    _address.dispose();
    _location.dispose();
    _dob.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final picked = await pickDateOfBirth(context, _dobValue);
    if (picked == null || !mounted) return;
    setState(() {
      _dobValue = picked;
      _dob.text = Validators.formatDate(picked);
    });
  }

  Future<void> _sendOtp() async {
    final mobile = Validators.normalizeIndianMobile(_mobile.text);
    if (mobile == null) {
      showToast(context, 'Enter a valid 10-digit mobile number.');
      return;
    }
    if (_sendingOtp) return;
    setState(() => _sendingOtp = true);
    try {
      await ref.read(authRepositoryProvider).sendMobileOtp(mobile);
      if (!mounted) return;
      setState(() => _otpSent = true);
      showToast(
          context, 'OTP sent to +91 ${Validators.maskIndianMobile(mobile)}');
    } on AppException catch (e) {
      if (mounted) showToast(context, e.message);
    } finally {
      if (mounted) setState(() => _sendingOtp = false);
    }
  }

  Future<void> _detect() async {
    if (_locating) return;
    setState(() => _locating = true);
    final pos = await MediaService.currentPosition(context);
    if (!mounted) return;
    if (pos == null) {
      setState(() => _locating = false);
      return;
    }
    final addr = await MediaService.addressFromPosition(pos);
    if (!mounted) return;
    setState(() {
      _locating = false;
      _lat = pos.latitude;
      _lng = pos.longitude;
      _location.text = addr ??
          'Current location (${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)})';
    });
  }

  Future<void> _pickDocument() async {
    final doc = await MediaService.pickDocument(context);
    if (doc == null || !mounted) return;
    setState(() {
      _idPath = doc.path;
      _idName = doc.name;
      _idError = false;
    });
  }

  Future<void> _captureDocument() async {
    final file = await MediaService.pickImage(context, ImageSource.camera);
    if (file == null || !mounted) return;
    final size = await File(file.path).length();
    if (size > MediaService.maxDocumentBytes) {
      if (mounted) showToast(context, 'Photo is larger than 5 MB. Try again.');
      return;
    }
    setState(() {
      _idPath = file.path;
      _idName = file.name;
      _idError = false;
    });
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final isPartner = _isPartner;
    final valid = _formKey.currentState!.validate();
    setState(() {
      _idError = isPartner && _idPath == null;
      _termsError = !_terms;
    });
    if (!valid) return;
    if (isPartner && (_lat == null || _lng == null)) {
      showToast(context, 'Detect your current location to continue.');
      return;
    }

    if (_idError || _termsError) return;

    setState(() => _submitting = true);
    final repo = ref.read(authRepositoryProvider);
    try {
      final idProofUrl = isPartner && _idPath != null
          ? await repo.uploadIdProof(_idPath!)
          : null;
      final session = await repo.completeProfile(
        role: isPartner ? UserRole.partner : UserRole.customer,
        mobile: Validators.normalizeIndianMobile(_mobile.text)!,
        otp: _otp.text.trim(),
        dateOfBirth: Validators.formatDate(_dobValue!),
        address: _address.text.trim().isEmpty
            ? _location.text.trim()
            : _address.text.trim(),
        latitude: _lat,
        longitude: _lng,
        categoryId: isPartner ? _categoryId : null,
        shopName: isPartner ? _shop.text.trim() : null,
        idProofUrl: idProofUrl,
        termsAccepted: _terms,
      );
      if (!mounted) return;
      ref.read(sessionProvider.notifier).applyAccountStatus(session);
      context.go(
        session.role == UserRole.partner
            ? RouteNames.partnerHome
            : RouteNames.customerHome,
      );
    } on AppException catch (e) {
      if (mounted) showToast(context, e.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _logout() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Log out?',
      message: 'You will return to the login screen.',
      confirmLabel: 'Log out',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await ref.read(sessionProvider.notifier).signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final isPartner = _isPartner;
    return AuthScaffold(
      fallback: RouteNames.completeProfile,
      children: [
        const SizedBox(height: 16),
        AuthTitle(
          isPartner ? 'Complete your Sahayak profile' : 'Complete your profile',
          isPartner
              ? 'Add your mobile, service and ID proof. Your account goes live after admin approval.'
              : 'Add your mobile number to finish setting up your account.',
        ),
        const SizedBox(height: 20),
        Form(
          key: _formKey,
          child: Column(
            children: [
              AppTextField(
                hint: 'Mobile number',
                icon: Icons.phone_outlined,
                controller: _mobile,
                keyboardType: TextInputType.phone,
                validator: Validators.phone,
                textInputAction: TextInputAction.next,
                suffix: _sendingOtp
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : TextButton(
                        onPressed: _sendOtp,
                        child: Text(_otpSent ? 'Resend' : 'Send OTP'),
                      ),
              ),
              const SizedBox(height: 10),
              AppTextField(
                hint: 'Enter OTP',
                icon: Icons.password_outlined,
                controller: _otp,
                keyboardType: TextInputType.number,
                maxLength: 6,
                validator: (v) => Validators.required(v, 'OTP'),
              ),
              if (_otpSent) ...[
                const SizedBox(height: 6),
                const OtpDeliveryHint(resendAvailable: true),
              ],
              const SizedBox(height: 10),
              AppTextField(
                hint: 'Date of birth (18+ only)',
                icon: Icons.cake_outlined,
                controller: _dob,
                readOnly: true,
                onTap: _pickDob,
                validator: (_) => Validators.dateOfBirth(_dobValue),
              ),
              if (isPartner) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _categoryId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    hintText: 'Service you offer',
                    prefixIcon: Icon(Icons.handyman_outlined),
                  ),
                  items: [
                    for (final c in ref.watch(categoriesProvider).value ??
                        const <ServiceCategory>[])
                      DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  validator: (v) =>
                      v == null ? 'Choose the service you offer' : null,
                  onChanged: (v) => setState(() => _categoryId = v),
                ),
                const SizedBox(height: 10),
                AppTextField(
                  hint: 'Shop name / company name (optional)',
                  icon: Icons.storefront_outlined,
                  controller: _shop,
                  textInputAction: TextInputAction.next,
                ),
              ],
              const SizedBox(height: 10),
              AppTextField(
                hint: isPartner
                    ? 'Business address (optional)'
                    : 'Address (optional)',
                icon: Icons.business_outlined,
                controller: _address,
                maxLines: 2,
              ),
              const SizedBox(height: 10),
              AppTextField(
                hint: isPartner
                    ? 'Current location (detect or type)'
                    : 'Location (optional, detect)',
                icon: Icons.location_on_outlined,
                controller: _location,
                suffix: _locating
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : DetectPill(onTap: _detect),
              ),
            ],
          ),
        ),
        if (isPartner) ...[
          const SectionHeader('ID proof'),
          SoftCard(
            borderColor: _idError ? AppColors.error : AppColors.border,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _idName ??
                      'Upload Aadhaar, PAN or a government ID (max 5 MB)',
                  style: const TextStyle(fontSize: 11.5, height: 1.4),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Upload file',
                        variant: AppButtonVariant.outline,
                        icon: Icons.upload_file_outlined,
                        onPressed: _pickDocument,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton(
                        label: 'Camera',
                        variant: AppButtonVariant.outline,
                        icon: Icons.photo_camera_outlined,
                        onPressed: _captureDocument,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        TermsCheckbox(
          value: _terms,
          showError: _termsError,
          onChanged: (v) => setState(() {
            _terms = v;
            _termsError = false;
          }),
        ),
        const SizedBox(height: 16),
        AppButton(
          label: _submitting ? 'Saving...' : 'Continue',
          onPressed: _submitting ? null : _submit,
          isLoading: _submitting,
        ),
        const SizedBox(height: 12),
        AppButton(
          label: 'Log Out',
          icon: Icons.logout,
          variant: AppButtonVariant.outline,
          onPressed: _logout,
        ),
      ],
    );
  }
}
