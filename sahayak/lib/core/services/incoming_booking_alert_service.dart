import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';

class IncomingBookingAlertService {
  IncomingBookingAlertService._();

  static final _player = AudioPlayer();
  static bool _active = false;

  static bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> start() async {
    if (_active || !_supported) return;
    _active = true;
    try {
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(1.0);
      await _player.play(AssetSource('audio/incoming_booking.mp3'));
      await Vibration.vibrate(
        pattern: [0, 800, 400, 800, 400, 800],
        intensities: [0, 255, 0, 255, 0, 255],
        repeat: 0,
      );
    } catch (error, stackTrace) {
      debugPrint('Incoming booking alert could not start: $error\n$stackTrace');
      await stop();
    }
  }

  static Future<void> stop() async {
    if (!_active) return;
    _active = false;
    try {
      await _player.stop();
    } catch (error, stackTrace) {
      debugPrint('Incoming booking sound could not stop: $error\n$stackTrace');
    }
    try {
      await Vibration.cancel();
    } catch (error, stackTrace) {
      debugPrint(
        'Incoming booking vibration could not stop: $error\n$stackTrace',
      );
    }
  }
}
