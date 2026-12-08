import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import 'auth_widgets.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _remember = false;
  int _role = 0; // 0 = user, 1 = Sahayak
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
        onError: (_) {},
      );
    }
  }

  @override
  void dispose() {
    _webGoogleSub?.cancel();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final isSahayak = _role == 1;
    try {
      final session = await ref
          .read(authRepositoryProvider)
          .login(
            email: _email.text.trim(),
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
    }
  }

  Future<void> _completeGoogleSignIn(String idToken) async {
    final isSahayak = _role == 1;
    try {
      final session = await ref
          .read(authRepositoryProvider)
          .signInWithGoogle(idToken: idToken, isSahayak: isSahayak);
      if (!mounted) return;
      ref.read(sessionProvider.notifier).setSession(session);
      context.go(isSahayak ? '/p/home' : '/home');
    } on AppException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _signInWithGoogle() async {
    try {
      final idToken = await ref
          .read(googleSignInServiceProvider)
          .signInForIdToken();
      if (idToken == null) return;
      await _completeGoogleSignIn(idToken);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Google sign-in was cancelled or failed.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScaffold(
      children: [
        const SizedBox(height: 44),
        const AuthTitle(
          'Log In',
          'Enter your email and password to securely access your account and manage your services.',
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
                hint: 'Email address',
                icon: Icons.mail_outline,
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                validator: Validators.email,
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
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _remember = !_remember),
              child: Row(
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: _remember ? AppColors.primary : Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _remember ? AppColors.primary : AppColors.border,
                      ),
                    ),
                    child: _remember
                        ? const Icon(Icons.check, size: 11, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Remember me',
                    style: TextStyle(fontSize: 10.5, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => context.push('/forgot-password'),
              child: const Text(
                'Forgot Password',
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
        AppButton(label: 'Login', onPressed: _submit, height: 46),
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
          SocialButtons(onGoogle: _signInWithGoogle),
      ],
    );
  }
}
