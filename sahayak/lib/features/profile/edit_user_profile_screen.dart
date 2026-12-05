import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/media_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';

class EditUserProfileScreen extends ConsumerStatefulWidget {
  const EditUserProfileScreen({super.key});

  @override
  ConsumerState<EditUserProfileScreen> createState() =>
      _EditUserProfileScreenState();
}

class _EditUserProfileScreenState extends ConsumerState<EditUserProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _mobile;
  late final TextEditingController _email;
  late final TextEditingController _address;
  late final TextEditingController _location;
  String? _photoPath;
  bool _clearPhoto = false;
  bool _saving = false;
  bool _uploadingPhoto = false;
  bool _locating = false;
  late String _originalMobile;

  @override
  void initState() {
    super.initState();
    final p = ref.read(userProfileProvider);
    _originalMobile = p.mobile;
    _name = TextEditingController(text: p.fullName);
    _mobile = TextEditingController(text: p.mobile);
    _email = TextEditingController(text: p.email);
    _address = TextEditingController(text: p.address);
    _location = TextEditingController(text: p.locationLabel);
    _photoPath = p.photoPath;
  }

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    _email.dispose();
    _address.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_uploadingPhoto) return;
    final res = await MediaService.pickCropAndPreviewProfilePhoto(
      context,
      hasExisting: _photoPath != null && !_clearPhoto,
      circular: true,
    );
    if (res == null || !mounted) return;
    setState(() => _uploadingPhoto = true);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    setState(() {
      _uploadingPhoto = false;
      if (res.removed) {
        _photoPath = null;
        _clearPhoto = true;
      } else if (res.filePath != null) {
        _photoPath = res.filePath;
        _clearPhoto = false;
      }
    });
    final cur = ref.read(userProfileProvider);
    ref.read(userProfileProvider.notifier).update(
      cur.copyWith(photoPath: _photoPath, clearPhoto: _clearPhoto),
    );
    showToast(
      context,
      res.removed ? 'Profile photo removed.' : 'Profile photo updated.',
    );
  }

  Future<void> _detectLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    final pos = await MediaService.currentPosition(context);
    if (!mounted) return;
    setState(() => _locating = false);
    if (pos != null) {
      _location.text =
          'Bengaluru (${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)})';
    }
  }

  Future<bool> _verifyMobileOtp(String newMobile) async {
    final otpController = TextEditingController();
    final verified = await showDialog<bool>(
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
                'Enter the 4-digit OTP sent to $newMobile to confirm your number change.',
                style: AppText.body,
              ),
              const SizedBox(height: 12),
              AppTextField(
                hint: 'Enter 4-digit OTP (e.g. 1234)',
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
                      onPressed: () => Navigator.pop(ctx, false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton(
                      label: 'Verify',
                      onPressed: () {
                        if (otpController.text.trim().length == 4) {
                          Navigator.pop(ctx, true);
                        } else {
                          showToast(ctx, 'Enter a valid 4-digit OTP.');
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
    return verified == true;
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    final newMobileNorm = Validators.normalizeIndianMobile(_mobile.text);
    final oldMobileNorm = Validators.normalizeIndianMobile(_originalMobile);
    if (newMobileNorm != oldMobileNorm) {
      final ok = await _verifyMobileOtp(_mobile.text.trim());
      if (!ok || !mounted) return;
    }

    setState(() => _saving = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      final cur = ref.read(userProfileProvider);
      ref.read(userProfileProvider.notifier).update(
        cur.copyWith(
          fullName: _name.text.trim(),
          mobile: _mobile.text.trim(),
          email: _email.text.trim(),
          address: _address.text.trim(),
          locationLabel: _location.text.trim(),
          photoPath: _photoPath,
          clearPhoto: _clearPhoto,
          mobileVerified: true,
        ),
      );
      if (!mounted) return;
      setState(() => _saving = false);
      await showSuccessDialog(
        context,
        title: 'Profile Updated',
        message: 'Your profile details have been saved.',
      );
      if (mounted && context.canPop()) context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showToast(
        context,
        'Could not save changes. Your form data has been preserved.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _name.text.trim().isEmpty ? 'User' : _name.text.trim();
    return Scaffold(
      body: ScrollPage(
        children: [
          const PageHeader(title: 'Edit Profile'),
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
                      if (_uploadingPhoto)
                        Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.45),
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            ),
                          ),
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
          const SizedBox(height: 8),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeader('Personal Information'),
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
                const SectionHeader('Address & Location'),
                AppTextField(
                  hint: 'Full address',
                  icon: Icons.home_outlined,
                  controller: _address,
                  maxLines: 2,
                  validator: (v) => Validators.required(v, 'Address'),
                ),
                const SizedBox(height: 10),
                AppTextField(
                  hint: 'Neighbourhood / City',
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
                const SizedBox(height: 20),
                AppButton(
                  label: _saving ? 'Saving...' : 'Save Changes',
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
