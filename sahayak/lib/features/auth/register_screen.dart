import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/services/media_service.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/phone_verify_field.dart';
import '../../data/providers.dart';
import 'auth_widgets.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _location = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _dob = TextEditingController();
  DateTime? _dobValue;
  bool _terms = false;
  bool _termsError = false;
  int _tab = 0; // 0 = customer, 1 = partner
  double? _lat;
  double? _lng;
  bool _locating = false;
  bool _busy = false;
  String? _phoneToken;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    _location.dispose();
    _password.dispose();
    _confirm.dispose();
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

  Future<void> _submit() async {
    final valid = _formKey.currentState!.validate();
    setState(() => _termsError = !_terms);
    if (_busy) return;
    if (!valid || !_terms || _dobValue == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            !valid
                ? 'Please fix the highlighted fields. Tap "Detect" to capture your location.'
                : _dobValue == null
                    ? 'Please select your date of birth.'
                    : 'Please accept the Terms & Conditions.',
          ),
        ),
      );
      return;
    }
    final repo = ref.read(authRepositoryProvider);
    final mobile = _phone.text.trim();
    setState(() => _busy = true);
    try {
      await repo.checkMobileAvailable(mobile);
      if (!mounted) return;
      final phoneToken = _phoneToken;
      if (phoneToken == null) {
        throw const AppException('Please verify your mobile number with OTP.');
      }
      final session = await repo.registerCustomer(
        name: _name.text.trim(),
        mobile: mobile,
        email: _email.text.trim(),
        password: _password.text,
        dateOfBirth: Validators.formatDate(_dobValue!),
        termsAccepted: _terms,
        phoneToken: phoneToken,
        address: _location.text.trim(),
        latitude: _lat,
        longitude: _lng,
      );
      if (!mounted) return;
      ref.read(sessionProvider.notifier).setSession(session);
      context.go('/home');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is AppException
                ? e.message
                : 'We could not complete your registration. Please try again.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final idToken = await ref
          .read(googleSignInServiceProvider)
          .signInForIdToken();
      if (idToken == null) return;
      final session = await ref
          .read(authRepositoryProvider)
          .signInWithGoogle(idToken: idToken, isSahayak: false);
      if (!mounted) return;
      ref.read(sessionProvider.notifier).setSession(session);
      context.go('/home');
    } on AppException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Google sign-in failed: $error')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      children: [
        const SizedBox(height: 14),
        const AuthTitle(
          'Create Account',
          'Create a new account to get started and enjoy seamless access to our features.',
        ),
        const SizedBox(height: 16),
        SegmentTabs(
          labels: const ['Customer', 'Sign Up as Partner'],
          index: _tab,
          onChanged: (i) {
            if (i == 1) {
              // Sahayak registration is a dedicated 3-step flow.
              context.push('/partner-signup/personal');
              return;
            }
            setState(() => _tab = i);
          },
        ),
        const SizedBox(height: 14),
        Form(
          key: _formKey,
          child: Column(
            children: [
              AppTextField(
                hint: 'Name',
                icon: Icons.person_outline,
                controller: _name,
                textInputAction: TextInputAction.next,
                validator: (v) => Validators.required(v, 'Name'),
              ),
              const SizedBox(height: 10),
              AppTextField(
                hint: 'Email address',
                icon: Icons.mail_outline,
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: Validators.email,
              ),
              const SizedBox(height: 10),
              PhoneVerifyField(
                controller: _phone,
                beforeSend:
                    ref.read(authRepositoryProvider).checkMobileAvailable,
                onChanged: (token, _) => _phoneToken = token,
              ),
              const SizedBox(height: 10),
              AppTextField(
                hint: 'Current location (tap detect)',
                icon: Icons.location_on_outlined,
                controller: _location,
                textInputAction: TextInputAction.next,
                validator: (v) =>
                    Validators.required(v, 'Location') ??
                    (_lat == null
                        ? 'Tap detect to capture your location'
                        : null),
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
              const SizedBox(height: 10),
              PasswordField(
                hint: 'Password',
                controller: _password,
                validator: Validators.password,
              ),
              const SizedBox(height: 10),
              PasswordField(
                hint: 'Confirm Password',
                controller: _confirm,
                validator: Validators.confirmPassword(() => _password.text),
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
              const SizedBox(height: 12),
              TermsCheckbox(
                value: _terms,
                showError: _termsError,
                onChanged: (v) => setState(() {
                  _terms = v;
                  _termsError = false;
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppButton(
          label: _busy ? 'Please wait...' : 'Create Account',
          onPressed: _busy ? null : _submit,
          isLoading: _busy,
          height: 46,
        ),
        const SizedBox(height: 14),
        SwitchAuthLine(
          prompt: 'Already have an account?',
          action: 'Sign in here',
          onTap: () => context.go('/login'),
        ),
        const SizedBox(height: 14),
        const OrDivider(),
        const SizedBox(height: 14),
        SocialButtons(onGoogle: _signInWithGoogle, isLoading: _busy),
      ],
    );
  }
}
