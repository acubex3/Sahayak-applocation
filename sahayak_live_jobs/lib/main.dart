import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/router/app_router.dart';
import 'features/live_jobs/presentation/theme/live_jobs_theme.dart';

void main() {
  runApp(const ProviderScope(child: SahayakLiveJobsApp()));
}

class SahayakLiveJobsApp extends StatelessWidget {
  const SahayakLiveJobsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'SAHAYAK Live Work',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: LiveJobsColors.scaffoldBg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: LiveJobsColors.primaryDarkGreen,
          primary: LiveJobsColors.primaryDarkGreen,
          surface: LiveJobsColors.cardWhite,
        ),
      ),
      routerConfig: appRouter,
    );
  }
}
