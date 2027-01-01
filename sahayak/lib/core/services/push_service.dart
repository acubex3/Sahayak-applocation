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
const _bookingAlertChannelId = 'sahayak_booking_alerts_v3';
const _bookingAlertChannelName = 'New booking requests';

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
      final androidNotifications = _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await androidNotifications?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );
      await androidNotifications?.createNotificationChannel(
        AndroidNotificationChannel(
          _bookingAlertChannelId,
          _bookingAlertChannelName,
          description: 'Sound and vibration for booking updates',
          importance: Importance.max,
          playSound: true,
          sound: const RawResourceAndroidNotificationSound(
            'incoming_booking',
          ),
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 800, 400, 800, 400, 800]),
          audioAttributesUsage: AudioAttributesUsage.notification,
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
    final kind = message.data['kind'];
    final bookingId = message.data['bookingId'];
    final isBookingAlert =
        kind == 'JOB_ALERT' || kind == 'jobAlert' || bookingId != null;
    if (notification == null && !isBookingAlert) return;
    final title = notification?.title ?? 'New booking request';
    final body = notification?.body ?? 'Open SAHAYAK to review the request.';
    await _local.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          isBookingAlert ? _bookingAlertChannelId : _channelId,
          isBookingAlert ? _bookingAlertChannelName : _channelName,
          importance: Importance.max,
          priority: Priority.high,
          icon: 'ic_stat_sahayak',
          largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
          color: const Color(0xFF0B5D2E),
          category: AndroidNotificationCategory.message,
          enableVibration: true,
          vibrationPattern: isBookingAlert
              ? Int64List.fromList([0, 800, 400, 800, 400, 800])
              : null,
          audioAttributesUsage: AudioAttributesUsage.notification,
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
