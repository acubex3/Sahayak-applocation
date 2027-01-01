import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'dart:convert';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sahayak_live_jobs/features/live_jobs/data/live_jobs_repository.dart';
import 'package:sahayak_live_jobs/features/live_jobs/domain/live_jobs_models.dart';
import 'package:sahayak_live_jobs/features/live_jobs/presentation/providers/live_jobs_providers.dart';

import 'app/app.dart';
import 'core/l10n/l10n.dart';
import 'data/app_data_providers.dart' show userProfileProvider;
import 'data/models.dart' show UserRole;
import 'data/live_jobs_api_adapter.dart';
import 'data/providers.dart'
    show apiClientProvider, sessionProvider, viewerLocationProvider;
import 'core/utils/city_label.dart';
import 'app/config/app_config.dart';
import 'core/network/api_client.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    await Firebase.initializeApp();
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
      kReleaseMode,
    );
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
    await FirebaseAnalytics.instance.logAppOpen();
  }
  if (kReleaseMode) {
    debugPrint = (String? message, {int? wrapWidth}) {};
  }
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await _loadCachedRuntimeConfig();
  try {
    await L10n.instance.load();
  } catch (_) {}
  // Release builds paint an exception as a blank gray box; show a readable message instead.
  ErrorWidget.builder = (details) => Material(
    color: const Color(0xFFF4F7F1),
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Text(
          'This section could not be shown. Please go back and try again.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.grey.shade700,
            fontSize: 14,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    ),
  );
  runApp(
    ProviderScope(
      overrides: [
        liveJobPostingAccessProvider.overrideWith((scopeRef) async {
          final response = await scopeRef
              .read(apiClientProvider)
              .get('/app/config');
          final data = response['data'] as Map<String, dynamic>?;
          final liveJobs = data?['liveJobs'];
          if (liveJobs is! Map<String, dynamic>) {
            throw const FormatException(
              'App configuration is missing Live Work access settings.',
            );
          }
          return LiveJobPostingAccess.fromJson(liveJobs);
        }),
        liveJobsRepositoryProvider.overrideWith(
          (scopeRef) => ApiLiveJobsRepository(
            SahayakLiveJobsApiClient(scopeRef.watch(apiClientProvider)),
          ),
        ),
        liveJobsAuthenticatedProvider.overrideWith(
          (scopeRef) => !scopeRef.watch(
            sessionProvider.select((session) => session.isGuest),
          ),
        ),
        liveJobsIsSahayakProvider.overrideWith(
          (scopeRef) => scopeRef.watch(
            sessionProvider.select(
              (session) => session.role == UserRole.partner,
            ),
          ),
        ),
        liveJobsViewerNameProvider.overrideWith((scopeRef) {
          final name = scopeRef.watch(
            sessionProvider.select((session) => session.name),
          );
          return name == 'Guest' ? null : name;
        }),
        liveJobsViewerLocationProvider.overrideWith((scopeRef) async {
          if (scopeRef.watch(
            sessionProvider.select((session) => session.isGuest),
          )) {
            return null;
          }

          final coordinates = await scopeRef.watch(
            viewerLocationProvider.future,
          );
          if (coordinates == null) return null;
          final profile = scopeRef.watch(userProfileProvider).valueOrNull;
          final rawLabel = profile?.locationLabel.trim();
          final label = rawLabel == null || rawLabel.isEmpty
              ? null
              : cityFromAddress(rawLabel);
          return LiveJobsViewerLocation(
            latitude: coordinates.lat,
            longitude: coordinates.lng,
            label: label == null || label.isEmpty
                ? 'Saved location'
                : label.toLowerCase().startsWith('current location')
                ? 'Current location'
                : label,
          );
        }),
      ],
      child: const SahayakApp(),
    ),
  );
  _RuntimeConfigRefresher.instance.start();
}

Future<void> _loadCachedRuntimeConfig() async {
  final prefs = await SharedPreferences.getInstance();
  final cached = prefs.getString('app_runtime_config');
  if (cached != null && cached.isNotEmpty) {
    try {
      AppConfig.applyRuntimeConfig(jsonDecode(cached) as Map<String, dynamic>);
    } on FormatException catch (error) {
      debugPrint('Cached app configuration is invalid: $error');
    } on TypeError catch (error) {
      debugPrint('Cached app configuration has an unexpected shape: $error');
    }
  }
}

class _RuntimeConfigRefresher with WidgetsBindingObserver {
  _RuntimeConfigRefresher._();

  static final _RuntimeConfigRefresher instance = _RuntimeConfigRefresher._();
  static const _refreshInterval = Duration(minutes: 15);

  bool _started = false;
  bool _refreshing = false;
  DateTime? _lastSuccessfulRefresh;
  final ApiClient _apiClient = ApiClient(tokenManager: AuthTokenManager());

  void start() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    unawaited(refresh(force: true));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(refresh());
  }

  Future<void> refresh({bool force = false}) async {
    if (_refreshing) return;
    final lastRefresh = _lastSuccessfulRefresh;
    if (!force &&
        lastRefresh != null &&
        DateTime.now().difference(lastRefresh) < _refreshInterval) {
      return;
    }
    _refreshing = true;
    try {
      final response = await _apiClient.get('/app/config');
      final data = response['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw const FormatException(
          'App configuration response is missing data',
        );
      }
      AppConfig.applyRuntimeConfig(data);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_runtime_config', jsonEncode(data));
      _lastSuccessfulRefresh = DateTime.now();
    } catch (error) {
      debugPrint(
        'Could not refresh app configuration; using cached values: $error',
      );
    } finally {
      _refreshing = false;
    }
  }
}
