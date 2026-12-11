import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../network/api_client.dart';
import '../network/api_endpoints.dart';

const _channelId = 'sahayak_updates';
const _channelName = 'Sahayak updates';

@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

/// Firebase push for Android. The backend sends a `notification` payload, so the OS
/// shows alerts when the app is closed. This class covers foreground alerts and
/// keeping the device token registered for the signed-in user.
class PushService {
  PushService(this._api);

  final ApiClient _api;

  static final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static StreamSubscription<String>? _refreshSub;
  static String? _token;

  static bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Safe to call on every launch. Failures leave push disabled but never block startup.
  static Future<void> initialize() async {
    if (!_supported) return;
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_sahayak'),
        ),
      );
      await _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              _channelId,
              _channelName,
              importance: Importance.max,
              playSound: true,
              enableVibration: true,
            ),
          );
      await FirebaseMessaging.instance.requestPermission();
      FirebaseMessaging.onMessage.listen(_showForeground);
      _ready = true;
    } catch (e) {
      debugPrint('Push setup skipped: $e');
    }
  }

  static Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    await _local.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: notification.title,
      body: notification.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          importance: Importance.max,
          priority: Priority.high,
          icon: 'ic_stat_sahayak',
          largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          color: Color(0xFF0B5D2E),
        ),
      ),
    );
  }

  /// Registers this device's FCM token for the signed-in user. Best-effort.
  Future<void> registerDevice() async {
    if (!_supported) return;
    try {
      if (!_ready) await initialize();
      if (!_ready) return;
      _refreshSub ??= FirebaseMessaging.instance.onRegistered.listen((t) {
        _token = t;
        unawaited(_saveToken(t).catchError((_) {}));
      });
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        _token = token;
        await _saveToken(token);
      } else {
        await FirebaseMessaging.instance.register();
      }
    } catch (e) {
      debugPrint('Push registration failed: $e');
    }
  }
  /// Removes this device's token so a signed-out phone stops receiving alerts. Best-effort.
  Future<void> unregisterDevice() async {
    if (!_ready) return;
    try {
      final token = _token;
      if (token != null) {
        await _api.delete('${ApiEndpoints.notificationDevices}/$token');
      }
    } catch (e) {
      debugPrint('Push unregister failed: $e');
    }
  }

  Future<void> _saveToken(String token) => _api.post(
    ApiEndpoints.notificationDevices,
    body: {'token': token, 'platform': 'android'},
  );
}
