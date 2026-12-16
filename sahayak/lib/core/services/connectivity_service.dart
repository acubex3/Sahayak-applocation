import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../app/config/app_config.dart';
import '../../data/app_data_providers.dart';
import '../../data/providers.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import '../widgets/common.dart';

class ConnectivityState {
  const ConnectivityState({
    required this.isOnline,
    this.checking = false,
    this.justRestored = false,
  });

  final bool isOnline;
  final bool checking;
  final bool justRestored;

  ConnectivityState copyWith({
    bool? isOnline,
    bool? checking,
    bool? justRestored,
  }) =>
      ConnectivityState(
        isOnline: isOnline ?? this.isOnline,
        checking: checking ?? this.checking,
        justRestored: justRestored ?? this.justRestored,
      );
}

class ConnectivityNotifier extends Notifier<bool> {
  StreamSubscription<List<ConnectivityResult>>? _sub;
  Timer? _retryTimer;
  bool _checking = false;

  @override
  bool build() {
    _init();
    ref.onDispose(() {
      _sub?.cancel();
      _retryTimer?.cancel();
    });
    return true;
  }

  Future<void> _init() async {
    await _evaluate();
    _sub = Connectivity().onConnectivityChanged.listen((results) async {
      if (!_hasNetworkInterface(results)) {
        _setOnline(false);
      } else {
        await _evaluate();
      }
    });
  }

  bool _hasNetworkInterface(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    return results.any((r) => r != ConnectivityResult.none);
  }

  /// Checks both network interface AND reachability of our own API.
  /// Any HTTP response (even 4xx/5xx) proves the device can reach the server.
  Future<bool> _hasActualInternet() async {
    try {
      final results = await Connectivity().checkConnectivity();
      if (!_hasNetworkInterface(results)) return false;
      // dart:io lookups are unsupported on web; rely on the browser's online status there.
      if (kIsWeb) return true;
      await http
          .head(Uri.parse(AppConfig.apiBaseUrl))
          .timeout(const Duration(seconds: 5));
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _evaluate() async {
    if (_checking) return state;
    _checking = true;
    try {
      final online = await _hasActualInternet();
      _setOnline(online);
      return online;
    } finally {
      _checking = false;
    }
  }

  void _setOnline(bool online) {
    final wasOffline = !state;
    if (state != online) {
      state = online;
    }
    if (!online) {
      // Periodically probe while offline so restoration is detected automatically.
      _retryTimer ??= Timer.periodic(
        const Duration(seconds: 8),
        (_) => _evaluate(),
      );
    } else {
      _retryTimer?.cancel();
      _retryTimer = null;
      if (wasOffline) {
        _refreshAppData();
      }
    }
  }

  void _refreshAppData() {
    ref.invalidate(categoriesProvider);
    ref.invalidate(paginatedCategoriesProvider);
    ref.invalidate(sahayaksProvider(null));
  }

  Future<bool> retryCheck() => _evaluate();

  /// Exposed for testing offline UI states cleanly.
  void setSimulatedOffline(bool offline) {
    _setOnline(!offline);
  }
}

final connectivityProvider = NotifierProvider<ConnectivityNotifier, bool>(
  ConnectivityNotifier.new,
);

/// Top banner shown automatically across shells when the device has no internet.
class OfflineBanner extends ConsumerStatefulWidget {
  const OfflineBanner({super.key, this.onRetry});
  final VoidCallback? onRetry;

  @override
  ConsumerState<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends ConsumerState<OfflineBanner> {
  bool _retrying = false;

  @override
  Widget build(BuildContext context) {
    final isOnline = ref.watch(connectivityProvider);
    if (isOnline) return const SizedBox.shrink();

    return Material(
      color: AppColors.errorBg,
      child: SafeArea(
        bottom: false,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.error)),
          ),
          child: Row(
            children: [
              const Icon(Icons.wifi_off, size: 17, color: AppColors.error),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'No Internet Connection',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.error,
                      ),
                    ),
                    Text(
                      'Please check your internet connection and try again.',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: _retrying
                    ? null
                    : () async {
                        setState(() => _retrying = true);
                        final ok = await ref
                            .read(connectivityProvider.notifier)
                            .retryCheck();
                        if (!context.mounted || !mounted) return;
                        setState(() => _retrying = false);
                        if (ok && widget.onRetry != null) widget.onRetry!();
                      },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  minimumSize: const Size(0, 32),
                ),
                child: Text(
                  _retrying ? 'Checking...' : 'Retry',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Full-screen or inline No Internet Connection view with Retry button.
class NoInternetScreen extends ConsumerStatefulWidget {
  const NoInternetScreen({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  ConsumerState<NoInternetScreen> createState() => _NoInternetScreenState();
}

class _NoInternetScreenState extends ConsumerState<NoInternetScreen> {
  bool _retrying = false;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SoftCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.errorBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.wifi_off_rounded,
                  color: AppColors.error,
                  size: 30,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'No Internet Connection',
                style: AppText.h2,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              const Text(
                'Please check your internet connection and try again.',
                style: AppText.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              AppButton(
                label: _retrying ? 'Checking...' : 'Retry',
                icon: Icons.refresh,
                onPressed: _retrying
                    ? null
                    : () async {
                        setState(() => _retrying = true);
                        final ok = await ref
                            .read(connectivityProvider.notifier)
                            .retryCheck();
                        if (!context.mounted) return;
                        setState(() => _retrying = false);
                        if (ok) {
                          widget.onRetry();
                        } else {
                          showToast(
                            context,
                            'Still offline. Please check your connection.',
                          );
                        }
                      },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
