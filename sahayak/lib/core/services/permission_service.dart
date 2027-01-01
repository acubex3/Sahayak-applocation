import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../widgets/app_dialogs.dart';

enum AppPermission { camera, location, notifications, notificationPolicy }

/// Central runtime-permission flow:
/// explain why -> request -> handle denied / permanently denied (open settings).
///
/// Internet needs no runtime permission (manifest only). Gallery selection uses
/// the system photo picker via image_picker, so no storage permission is requested.
class PermissionService {
  PermissionService._();

  static Permission _perm(AppPermission p) => switch (p) {
    AppPermission.camera => Permission.camera,
    AppPermission.location => Permission.locationWhenInUse,
    AppPermission.notifications => Permission.notification,
    AppPermission.notificationPolicy => Permission.accessNotificationPolicy,
  };

  static String _title(AppPermission p) => switch (p) {
    AppPermission.camera => 'Allow camera access?',
    AppPermission.location => 'Allow location access?',
    AppPermission.notifications => 'Allow notifications?',
    AppPermission.notificationPolicy => 'Allow vibration in silent mode?',
  };

  static String _why(AppPermission p) => switch (p) {
    AppPermission.camera =>
      'Sahayak needs the camera to take your photo or capture a document. Photos are only used for what you choose.',
    AppPermission.location =>
      'Sahayak uses your location to find nearby Sahayaks and set the service location. You can also type an address manually.',
    AppPermission.notifications =>
      'Get alerts when a Sahayak accepts, arrives or completes your booking.',
    AppPermission.notificationPolicy =>
      'Allow SAHAYAK to vibrate for booking requests even when the phone sound is set to silent.',
  };

  static String _name(AppPermission p) => switch (p) {
    AppPermission.camera => 'Camera',
    AppPermission.location => 'Location',
    AppPermission.notifications => 'Notification',
    AppPermission.notificationPolicy => 'Silent/Do Not Disturb',
  };

  /// Returns true only when the permission is granted.
  static Future<bool> ensure(BuildContext context, AppPermission p) async {
    final perm = _perm(p);
    var status = await perm.status;
    if (status.isGranted || status.isLimited) return true;
    if (!context.mounted) return false;

    if (status.isPermanentlyDenied) {
      await _openSettingsDialog(context, p);
      return false;
    }

    final proceed = await showConfirmDialog(
      context,
      title: _title(p),
      message: _why(p),
      confirmLabel: 'Continue',
    );
    if (!proceed) return false;

    status = await perm.request();
    if (status.isGranted || status.isLimited) return true;
    if (status.isPermanentlyDenied && context.mounted) {
      await _openSettingsDialog(context, p);
    }
    return false;
  }

  static Future<void> _openSettingsDialog(
    BuildContext context,
    AppPermission p,
  ) async {
    final open = await showConfirmDialog(
      context,
      title: '${_name(p)} permission is off',
      message:
          'Turn it on in your phone settings to use this feature. You can still continue without it where a manual option is available.',
      confirmLabel: 'Open Settings',
    );
    if (open) await openAppSettings();
  }
}
