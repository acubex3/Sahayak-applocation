import 'package:flutter/material.dart' hide Text;
import 'package:go_router/go_router.dart';

/// Shown when a guest tries something that needs an account.
/// Browsing never triggers it.
Future<void> showAuthPrompt(
  BuildContext context, {
  String message = 'Sign in or create an account to continue.',
}) async {
  await context.push<void>(
    '/auth-required',
    extra: message,
  );
}
