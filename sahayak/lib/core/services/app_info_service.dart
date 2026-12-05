import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

class AppVersionInfo {
  const AppVersionInfo({
    required this.appName,
    required this.version,
    required this.buildNumber,
  });

  final String appName;
  final String version;
  final String buildNumber;

  String get formatted => 'Version $version (Build $buildNumber)';
}

class AppInfoService {
  AppInfoService._();

  static Future<AppVersionInfo> load() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return AppVersionInfo(
        appName: info.appName.isEmpty ? 'SAHAYAK' : info.appName,
        version: info.version.isEmpty ? '1.0.0' : info.version,
        buildNumber: info.buildNumber.isEmpty ? '1' : info.buildNumber,
      );
    } catch (_) {
      return const AppVersionInfo(
        appName: 'SAHAYAK',
        version: '1.0.0',
        buildNumber: '1',
      );
    }
  }
}

final appVersionProvider = FutureProvider<AppVersionInfo>(
  (_) => AppInfoService.load(),
);
