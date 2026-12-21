import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/language_picker.dart';
import '../../data/providers.dart';
import 'auth_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  int _role = 0; // 0 = user, 1 = Sahayak
  bool _busy = false;
  StreamSubscription<String>? _webGoogleSub;
  Widget? _webGoogleButton;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      final google = ref.read(googleSignInServiceProvider);
      _webGoogleButton = google.webButton();
      _webGoogleSub = google.webIdTokens().listen(
        _completeGoogleSignIn,
        onError: (Object error) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Google sign-in failed: $error')),
          );
        },
      );
    }
  }

  @override
  void dispose() {
    _webGoogleSub?.cancel();
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (!_formKey.currentState!.validate()) return;
    final isSahayak = _role == 1;
    setState(() => _busy = true);
    try {
      final session = await ref.read(authRepositoryProvider).login(
            email: _identifier.text.trim(),
            password: _password.text,
            isSahayak: isSahayak,
          );
      if (!mounted) return;
      ref.read(sessionProvider.notifier).setSession(session);
      context.go(isSahayak ? '/p/home' : '/home');
    } on AppException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not sign in: $error')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _completeGoogleSignIn(String idToken) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await _finishGoogleSignIn(idToken);
    } on AppException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Google sign-in failed: $error')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finishGoogleSignIn(String idToken) async {
    final isSahayak = _role == 1;
    final session = await ref
        .read(authRepositoryProvider)
        .signInWithGoogle(idToken: idToken, isSahayak: isSahayak);
    if (!mounted) return;
    ref.read(sessionProvider.notifier).setSession(session);
    context.go(isSahayak ? '/p/home' : '/home');
  }

  Future<void> _signInWithGoogle() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final idToken =
          await ref.read(googleSignInServiceProvider).signInForIdToken();
      if (idToken == null) return;
      await _finishGoogleSignIn(idToken);
    } on AppException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Google sign-in failed: $error')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      children: [
        const SizedBox(height: 44),
        Align(
          alignment: Alignment.centerRight,
          child: Consumer(
            builder: (context, ref, _) => TextButton.icon(
              onPressed: () => showLanguageSheet(context, ref),
              icon: const Icon(Icons.translate, size: 16),
              label: const Text('Language'),
            ),
          ),
        ),
        const AuthTitle(
          'Log In',
          'Sign in with your email address or mobile number and password.',
        ),
        const SizedBox(height: 16),
        SegmentTabs(
          labels: const ['Login as User', 'Login as Sahayak'],
          index: _role,
          onChanged: (i) => setState(() {
            _role = i;
            _password.clear();
            _formKey.currentState?.reset();
          }),
        ),
        const SizedBox(height: 16),
        Form(
          key: _formKey,
          child: Column(
            children: [
              AppTextField(
                hint: 'Email address or phone number',
                icon: Icons.alternate_email,
                controller: _identifier,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: (value) {
                  if (Validators.email(value) == null ||
                      Validators.phone(value) == null) {
                    return null;
                  }
                  return 'Enter a valid email address or mobile number';
                },
              ),
              const SizedBox(height: 12),
              PasswordField(
                key: ValueKey('pw$_role'),
                hint: 'Password (min 8 characters)',
                controller: _password,
                validator: Validators.password,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            const Spacer(),
            GestureDetector(
              onTap: () => context.push('/forgot-password'),
              child: const Text(
                'Forgot Password?',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        AppButton(
          label: _busy ? 'Signing in...' : 'Login',
          onPressed: _busy ? null : _submit,
          isLoading: _busy,
          height: 46,
        ),
        const SizedBox(height: 14),
        SwitchAuthLine(
          prompt: "Don't have an account?",
          action: 'Sign Up here',
          onTap: () => context.push(
            _role == 1 ? '/partner-signup/personal' : '/register',
          ),
        ),
        const SizedBox(height: 14),
        const OrDivider(),
        const SizedBox(height: 14),
        if (kIsWeb && _webGoogleButton != null)
          Center(child: _webGoogleButton)
        else
          SocialButtons(onGoogle: _signInWithGoogle, isLoading: _busy),
      ],
    );
  }
}
