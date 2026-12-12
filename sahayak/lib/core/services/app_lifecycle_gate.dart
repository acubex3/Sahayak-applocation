import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../../data/app_data_providers.dart';
import '../../data/booking_store.dart';
import '../../data/providers.dart';
import '../l10n/l10n.dart';

/// Where the latest release is published (see `version.json` next to the APK).
const _releaseBase =
    'https://sahayak-admin-web-268489081807.s3.ap-southeast-2.amazonaws.com/app';

class AppRelease {
  AppRelease({
    required this.build,
    required this.version,
    required this.apkUrl,
    required this.force,
    required this.notes,
  });
  final int build;
  final String version;
  final String apkUrl;
  final bool force;
  final String notes;
}

class UpdateService {
  /// Returns the published release when it is newer than the installed build.
  static Future<AppRelease?> check() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      final info = await PackageInfo.fromPlatform();
      final res = await http
          .get(Uri.parse('$_releaseBase/version.json?t=${DateTime.now().millisecondsSinceEpoch}'))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return null;
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      final build = (j['build'] as num).toInt();
      if (build <= (int.tryParse(info.buildNumber) ?? 0)) return null;
      return AppRelease(
        build: build,
        version: '${j['version'] ?? ''}',
        apkUrl: (j['apk'] as String?) ?? '$_releaseBase/sahayak.apk',
        force: j['force'] == true,
        notes: '${j['notes'] ?? ''}',
      );
    } catch (_) {
      return null;
    }
  }

  static Future<String> download(
    AppRelease r,
    void Function(double) onProgress,
  ) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/sahayak-${r.build}.apk');
    final client = http.Client();
    try {
      final resp = await client.send(http.Request('GET', Uri.parse(r.apkUrl)));
      if (resp.statusCode != 200) throw HttpException('HTTP ${resp.statusCode}');
      final total = resp.contentLength ?? 0;
      var got = 0;
      final sink = file.openWrite();
      await for (final chunk in resp.stream) {
        sink.add(chunk);
        got += chunk.length;
        if (total > 0) onProgress(got / total);
      }
      await sink.close();
      return file.path;
    } finally {
      client.close();
    }
  }
}

/// Wraps the whole app: checks for a new release on start and on resume,
/// shows an in-app update prompt, and refreshes live data when the app returns
/// to the foreground.
class AppLifecycleGate extends ConsumerStatefulWidget {
  const AppLifecycleGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AppLifecycleGate> createState() => _AppLifecycleGateState();
}

class _AppLifecycleGateState extends ConsumerState<AppLifecycleGate>
    with WidgetsBindingObserver {
  AppRelease? _release;
  bool _dismissed = false;
  bool _downloading = false;
  double _progress = 0;
  String? _error;
  DateTime? _lastCheck;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _pollTick());
    unawaited(_pollTick());
  }

  Timer? _poll;
  bool _polling = false;
  bool _foreground = true;

  Future<void> _pollTick() async {
    if (!_foreground || _polling || ref.read(sessionProvider).isGuest) return;
    _polling = true;
    try {
      await ref.read(bookingStoreProvider.notifier).silentRefresh();
      ref.invalidate(notificationsProvider);
      ref.invalidate(supportTicketsProvider);
      ref.invalidate(unreadNotificationsCountProvider);
      ref.invalidate(userProfileProvider);
      ref.invalidate(sahayakProfileProvider);
      ref.invalidate(activeSubscriptionProvider);
      ref.invalidate(subscriptionPlansProvider);
      ref.invalidate(categoriesProvider);
      ref.invalidate(sahayaksProvider);
    } finally {
      _polling = false;
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final away = _pausedAt == null
          ? Duration.zero
          : DateTime.now().difference(_pausedAt!);
      if (away > const Duration(seconds: 20)) _refreshData();
      _check();
    }
  }

  void _refreshData() {
    ref.invalidate(categoriesProvider);
    ref.invalidate(sahayaksProvider);
    ref.invalidate(sahayakProvider);
    ref.invalidate(notificationsProvider);
    ref.invalidate(userProfileProvider);
    ref.invalidate(subscriptionPlansProvider);
    ref.invalidate(activeSubscriptionProvider);
    ref.invalidate(supportTicketsProvider);
    if (!ref.read(sessionProvider).isGuest) {
      unawaited(ref.read(bookingStoreProvider.notifier).refresh().catchError((Object _) {}));
    }
  }

  Future<void> _check() async {
    final last = _lastCheck;
    if (last != null &&
        DateTime.now().difference(last) < const Duration(minutes: 5)) {
      return;
    }
    _lastCheck = DateTime.now();
    final r = await UpdateService.check();
    if (!mounted || r == null) return;
    setState(() {
      _release = r;
      _dismissed = false;
    });
  }

  Future<void> _install() async {
    final r = _release;
    if (r == null) return;
    setState(() {
      _downloading = true;
      _progress = 0;
      _error = null;
    });
    try {
      final path = await UpdateService.download(r, (p) {
        if (mounted) setState(() => _progress = p);
      });
      await OpenFilex.open(path, type: 'application/vnd.android.package-archive');
    } catch (_) {
      if (mounted) setState(() => _error = 'Update failed. Please try again.');
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _release;
    ref.watch(languageProvider);
    final show = r != null && (r.force || !_dismissed);
    return Stack(
      children: [
        widget.child,
        if (show)
          Positioned.fill(
            child: Material(
              color: Colors.black54,
              child: Center(
                child: Card(
                  margin: const EdgeInsets.all(28),
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.system_update_rounded, size: 36),
                        const SizedBox(height: 12),
                        const Text(
                          'Update available',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          r.notes.isEmpty
                              ? 'A new version of Sahayak is ready. Update now for the latest features and fixes.'
                              : r.notes,
                        ),
                        if (_downloading) ...[
                          const SizedBox(height: 16),
                          LinearProgressIndicator(
                            value: _progress > 0 ? _progress : null,
                          ),
                        ],
                        if (_error != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _error!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (!r.force && !_downloading)
                              TextButton(
                                onPressed: () =>
                                    setState(() => _dismissed = true),
                                child: const Text('Later'),
                              ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: _downloading ? null : _install,
                              child: Text(
                                _downloading ? 'Downloading...' : 'Update now',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
