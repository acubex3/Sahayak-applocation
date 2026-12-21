import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/services/media_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/models.dart';

class EditPartnerProfileScreen extends ConsumerStatefulWidget {
  const EditPartnerProfileScreen({super.key});

  @override
  ConsumerState<EditPartnerProfileScreen> createState() =>
      _EditPartnerProfileScreenState();
}

class _EditPartnerProfileScreenState
    extends ConsumerState<EditPartnerProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  final _shopName = TextEditingController();
  final _serviceAddress = TextEditingController();
  final _location = TextEditingController();
  String? _photoPath;
  bool _clearPhoto = false;
  bool _saving = false;
  bool _locating = false;
  bool _seeded = false;
  String _originalMobile = '';
  double? _latitude;
  double? _longitude;

  void _seed(SahayakProfileData p) {
    _seeded = true;
    _originalMobile = p.mobile;
    _name.text = p.fullName;
    _mobile.text = p.mobile;
    _email.text = p.email;
    _shopName.text = p.shopName;
    _serviceAddress.text = p.serviceAddress;
    _location.text = p.locationLabel;
    _photoPath = p.photoPath;
    _latitude = p.latitude;
    _longitude = p.longitude;
  }

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    _email.dispose();
    _shopName.dispose();
    _serviceAddress.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final res = await MediaService.pickCropAndPreviewProfilePhoto(
      context,
      hasExisting: _photoPath != null && !_clearPhoto,
      circular: true,
    );
    if (res == null || !mounted) return;
    setState(() {
      if (res.removed) {
        _photoPath = null;
        _clearPhoto = true;
      } else if (res.filePath != null) {
        _photoPath = res.filePath;
        _clearPhoto = false;
      }
    });
    showToast(
      context,
      res.removed
          ? 'Profile photo removed. Save changes to apply.'
          : 'Profile photo selected. Save changes to apply.',
    );
  }

  Future<void> _detectLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    final pos = await MediaService.currentPosition(context);
    if (!mounted) return;
    setState(() => _locating = false);
    if (pos != null) {
      final address = await MediaService.addressFromPosition(pos);
      if (!mounted) return;
      _latitude = pos.latitude;
      _longitude = pos.longitude;
      _location.text = address ??
          'Current location (${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)})';
      showToast(context, 'Location captured. Save changes to apply.');
    }
  }

  Future<String?> _enterMobileOtp(String newMobile) async {
    final otpController = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Verify New Mobile Number', style: AppText.h2),
              const SizedBox(height: 6),
              Text(
                'Enter the OTP sent to ${Validators.maskIndianMobile(newMobile)} to confirm your number change.',
                style: AppText.body,
              ),
              const SizedBox(height: 12),
              AppTextField(
                hint: 'Enter OTP',
                controller: otpController,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Cancel',
                      variant: AppButtonVariant.outline,
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton(
                      label: 'Verify',
                      onPressed: () {
                        final code = otpController.text.trim();
                        if (code.isEmpty) {
                          showToast(ctx, 'Enter the OTP.');
                        } else {
                          Navigator.pop(ctx, code);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    otpController.dispose();
    return code;
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;
    final notifier = ref.read(sahayakProfileProvider.notifier);
    final mobile = _mobile.text.trim();

    final newMobileNorm = Validators.normalizeIndianMobile(mobile);
    final oldMobileNorm = Validators.normalizeIndianMobile(_originalMobile);
    if (newMobileNorm != oldMobileNorm) {
      try {
        await ref
            .read(userProfileProvider.notifier)
            .requestMobileChangeOtp(mobile);
      } on AppException catch (e) {
        if (mounted) showToast(context, e.message);
        return;
      }
      if (!mounted) return;
      final code = await _enterMobileOtp(mobile);
      if (code == null || !mounted) return;
      try {
        await ref
            .read(userProfileProvider.notifier)
            .verifyMobileChange(mobile, code);
      } on AppException catch (e) {
        if (mounted) showToast(context, e.message);
        return;
      }
    }

    setState(() => _saving = true);
    try {
      final cur = ref.read(sahayakProfileProvider).requireValue;
      await notifier.save(
        cur.copyWith(
          fullName: _name.text.trim(),
          mobile: mobile,
          email: _email.text.trim(),
          shopName: _shopName.text.trim(),
          serviceAddress: _serviceAddress.text.trim().isNotEmpty
              ? _serviceAddress.text.trim()
              : _location.text.trim(),
          locationLabel: _location.text.trim(),
          latitude: _latitude,
          longitude: _longitude,
          photoPath: _photoPath,
          clearPhoto: _clearPhoto,
        ),
      );
      if (!mounted) return;
      setState(() => _saving = false);
      await showSuccessDialog(
        context,
        title: 'Partner Profile Updated',
        message: 'Your business and personal details have been saved.',
      );
      if (mounted && context.canPop()) context.pop();
    } on AppException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showToast(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(sahayakProfileProvider);
    final profile = async.valueOrNull;
    if (profile == null) {
      return Scaffold(
        body: Center(
          child: async.hasError
              ? TextButton(
                  onPressed: () => ref.invalidate(sahayakProfileProvider),
                  child: const Text('Could not load your profile. Retry'),
                )
              : const CircularProgressIndicator(),
        ),
      );
    }
    if (!_seeded) _seed(profile);
    final name = _name.text.trim().isEmpty ? 'Sahayak' : _name.text.trim();
    return Scaffold(
      body: ScrollPage(
        children: [
          const PageHeader(title: 'Edit Partner Profile'),
          const SizedBox(height: 16),
          Center(
            child: Column(
              children: [
                GestureDetector(
                  onTap: _pickPhoto,
                  child: Stack(
                    children: [
                      AvatarCircle(
                        name: name,
                        size: 88,
                        ring: true,
                        photoPath: _clearPhoto ? null : _photoPath,
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt_outlined,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _pickPhoto,
                  child: const Text(
                    'Change or remove photo',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader('Personal Details'),
                AppTextField(
                  hint: 'Full name',
                  icon: Icons.person_outline,
                  controller: _name,
                  validator: (v) => Validators.required(v, 'Full name'),
                ),
                const SizedBox(height: 10),
                AppTextField(
                  hint: 'Mobile number (OTP required if changed)',
                  icon: Icons.phone_outlined,
                  controller: _mobile,
                  keyboardType: TextInputType.phone,
                  validator: Validators.phone,
                ),
                const SizedBox(height: 10),
                AppTextField(
                  hint: 'Email address',
                  icon: Icons.mail_outline,
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                const SectionHeader('Business & Service Details'),
                AppTextField(
                  hint: 'Shop / company name',
                  icon: Icons.storefront_outlined,
                  controller: _shopName,
                  validator: (v) => Validators.required(v, 'Shop/company name'),
                ),
                const SizedBox(height: 10),
                AppTextField(
                  hint: 'Service address',
                  icon: Icons.home_work_outlined,
                  controller: _serviceAddress,
                  maxLines: 2,
                  validator: (v) => Validators.required(v, 'Service address'),
                ),
                const SizedBox(height: 10),
                AppTextField(
                  hint: 'Service area / city',
                  icon: Icons.location_on_outlined,
                  controller: _location,
                  validator: (v) => Validators.required(v, 'Location'),
                  suffix: _locating
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      : DetectPill(onTap: _detectLocation),
                ),
                const SizedBox(height: 8),
                MenuCard(
                  children: [
                    MenuRow(
                      icon: Icons.schedule_outlined,
                      title: 'Working Hours & Availability',
                      subtitle: 'Manage weekly schedule, breaks & holidays',
                      showDivider: false,
                      onTap: () => context.push('/p/working-hours'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                AppButton(
                  label: _saving ? 'Saving...' : 'Save Partner Profile',
                  onPressed: _saving ? null : _save,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
