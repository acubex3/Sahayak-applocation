import 'dart:io';

import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/media_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/phone_verify_field.dart';
import '../../data/providers.dart';
import '../../data/signup.dart';
import '../auth/auth_widgets.dart';
import 'signup_widgets.dart';

class PersonalStepScreen extends ConsumerStatefulWidget {
  const PersonalStepScreen({super.key});

  @override
  ConsumerState<PersonalStepScreen> createState() => _PersonalStepScreenState();
}

class _PersonalStepScreenState extends ConsumerState<PersonalStepScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _mobile;
  late final TextEditingController _email;
  late final TextEditingController _dob;
  DateTime? _dobValue;
  String? _photoPath;
  bool _photoError = false;
  String? _phoneToken;
  String? _verifiedMobile;

  @override
  void initState() {
    super.initState();
    final d = ref.read(partnerSignupProvider);
    _name = TextEditingController(text: d.fullName);
    _mobile = TextEditingController(text: d.mobile);
    _email = TextEditingController(text: d.email);
    _dobValue = d.dateOfBirth;
    _dob = TextEditingController(
      text: d.dateOfBirth == null ? '' : Validators.formatDate(d.dateOfBirth!),
    );
    _photoPath = d.photoPath;
    _phoneToken = d.phoneToken;
    _verifiedMobile = d.verifiedMobile;
  }

  @override
  void dispose() {
    _name.dispose();
    _mobile.dispose();
    _email.dispose();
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

  void _save() => ref
      .read(partnerSignupProvider.notifier)
      .update(
        (d) => d.copyWith(
          fullName: _name.text.trim(),
          mobile: _mobile.text.trim(),
          email: _email.text.trim(),
          dateOfBirth: _dobValue,
          photoPath: _photoPath,
          clearPhoto: _photoPath == null,
          phoneToken: _phoneToken,
          verifiedMobile: _verifiedMobile,
          clearPhoneToken: _phoneToken == null,
        ),
      );

  Future<void> _choosePhoto() async {
    final res = await MediaService.pickCropAndPreviewProfilePhoto(
      context,
      hasExisting: _photoPath != null,
      circular: true,
    );
    if (res == null || !mounted) return;
    setState(() {
      if (res.removed) {
        _photoPath = null;
      } else if (res.filePath != null) {
        _photoPath = res.filePath;
        _photoError = false;
      }
    });
  }

  void _next() {
    final valid = _formKey.currentState!.validate();
    // A profile photo is required by the registration rules in the brief.
    final hasPhoto = _photoPath != null;
    setState(() => _photoError = !hasPhoto);
    if (!valid || !hasPhoto) return;
    _save();
    context.push('/partner-signup/professional');
  }

  @override
  Widget build(BuildContext context) {
    return SignupScaffold(
      step: 1,
      title: 'Personal Details',
      subtitle: 'Tell us who you are so customers can recognise and trust you.',
      confirmLeave: true,
      children: [
        Center(
          child: Column(
            children: [
              Semantics(
                button: true,
                label: 'Choose profile photo',
                child: GestureDetector(
                  onTap: _choosePhoto,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: AppColors.chip,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _photoError
                                ? AppColors.error
                                : AppColors.accent,
                            width: 2,
                          ),
                          image: _photoPath == null
                              ? null
                              : DecorationImage(
                                  image: FileImage(File(_photoPath!)),
                                  fit: BoxFit.cover,
                                ),
                        ),
                        child: _photoPath == null
                            ? const Icon(
                                Icons.person_outline,
                                size: 40,
                                color: AppColors.primary,
                              )
                            : null,
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: const BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.photo_camera,
                            size: 15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (_photoPath == null)
                Text(
                  _photoError
                      ? 'A profile photo is required'
                      : 'Add profile photo',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _photoError ? AppColors.error : AppColors.muted,
                  ),
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton(
                      onPressed: _choosePhoto,
                      child: const Text('Change'),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _photoPath = null),
                      child: const Text(
                        'Remove',
                        style: TextStyle(color: AppColors.error),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Form(
          key: _formKey,
          child: Column(
            children: [
              AppTextField(
                hint: 'Full name',
                icon: Icons.person_outline,
                controller: _name,
                textInputAction: TextInputAction.next,
                validator: (v) => Validators.required(v, 'Full name'),
              ),
              const SizedBox(height: 10),
              PhoneVerifyField(
                hint: 'Mobile number (e.g. 98765 43210)',
                controller: _mobile,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+\s-]')),
                  LengthLimitingTextInputFormatter(16),
                ],
                initialToken: ref.read(partnerSignupProvider).phoneToken,
                initialVerifiedMobile: ref.read(partnerSignupProvider).verifiedMobile,
                beforeSend: ref.read(authRepositoryProvider).checkMobileAvailable,
                onChanged: (token, mobile) {
                  _phoneToken = token;
                  _verifiedMobile = mobile;
                },
              ),
              const SizedBox(height: 10),
              AppTextField(
                hint: 'Email address',
                icon: Icons.mail_outline,
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: Validators.email,
              ),
              const SizedBox(height: 10),
              AppTextField(
                hint: 'Date of birth (18+ only)',
                icon: Icons.cake_outlined,
                controller: _dob,
                readOnly: true,
                onTap: _pickDob,
                validator: (_) => Validators.dateOfBirth(_dobValue),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        StepButtons(onBack: null, onContinue: _next),
      ],
    );
  }
}
