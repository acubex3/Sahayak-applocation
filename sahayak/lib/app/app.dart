import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/l10n/l10n.dart';
import '../core/services/app_lifecycle_gate.dart';
import '../core/theme/app_theme.dart';
import 'router.dart';

class SahayakApp extends ConsumerWidget {
  const SahayakApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Sahayak',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: Locale(lang),
      supportedLocales: const [Locale('en'), Locale('hi'), Locale('kn')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (context, child) {
        // Respect the user's font size but cap it so layouts stay intact.
        final scaler = MediaQuery.textScalerOf(context);
        final clamped = scaler.clamp(
          minScaleFactor: 0.9,
          maxScaleFactor: 1.4,
        );
        return L10nHost(
          code: lang,
          child: AppLifecycleGate(
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: clamped),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
    );
  }
}
