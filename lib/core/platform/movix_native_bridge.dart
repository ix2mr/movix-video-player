import 'package:flutter/services.dart';

import '../../domain/entities/video_item.dart';

class MovixNativeBridge {
  static const MethodChannel _channel = MethodChannel('com.movix.player/native');
  static const EventChannel _headsetChannel =
      EventChannel('com.movix.player/headset');
  static const EventChannel _intentChannel =
      EventChannel('com.movix.player/intents');

  static Future<VideoItem?> getInitialOpenedVideo() async {
    try {
      final raw =
          await _channel.invokeMethod<dynamic>('getInitialOpenedVideo');
      if (raw is Map<dynamic, dynamic>) {
        final item = VideoItem.fromNativeMap(raw);
        if (item.path.isNotEmpty) return item;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Stream<VideoItem> get incomingVideoEvents {
    return _intentChannel
        .receiveBroadcastStream()
        .where((event) => event is Map<dynamic, dynamic>)
        .map((event) => VideoItem.fromNativeMap(event as Map<dynamic, dynamic>))
        .where((item) => item.path.isNotEmpty);
  }

  static Future<bool> hasStoragePermission() async {
    try {
      final result = await _channel.invokeMethod<bool>('hasStoragePermission');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestStoragePermission() async {
    try {
      final result =
          await _channel.invokeMethod<bool>('requestStoragePermission');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<List<VideoItem>> scanLocalVideos() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('scanVideos');
      if (raw == null) return [];
      return raw
          .whereType<Map<dynamic, dynamic>>()
          .map(VideoItem.fromNativeMap)
          .where((v) => v.path.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<String?> getVideoThumbnail(String videoPath) async {
    try {
      return await _channel.invokeMethod<String>(
        'getThumbnail',
        {'path': videoPath},
      );
    } catch (_) {
      return null;
    }
  }

  static Future<bool> enterPictureInPicture() async {
    try {
      final result = await _channel.invokeMethod<bool>('enterPip');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<double> getSystemVolume() async {
    try {
      final result = await _channel.invokeMethod<double>('getVolume');
      return (result ?? 0.5).clamp(0.0, 1.0);
    } catch (_) {
      return 0.5;
    }
  }

  static Future<void> setSystemVolume(double volume) async {
    try {
      await _channel.invokeMethod('setVolume', {'volume': volume.clamp(0.0, 1.0)});
    } catch (_) {}
  }

  static Future<double> getWindowBrightness() async {
    try {
      final result = await _channel.invokeMethod<double>('getBrightness');
      return (result ?? 0.5).clamp(0.01, 1.0);
    } catch (_) {
      return 0.5;
    }
  }

  static Future<void> setWindowBrightness(double brightness) async {
    try {
      await _channel.invokeMethod(
        'setBrightness',
        {'brightness': brightness.clamp(0.01, 1.0)},
      );
    } catch (_) {}
  }

  static Future<void> resetWindowBrightness() async {
    try {
      await _channel.invokeMethod('resetBrightness');
    } catch (_) {}
  }

  static Future<bool> openCastSettings() async {
    try {
      final result = await _channel.invokeMethod<bool>('openCastSettings');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  static Stream<String> get headsetEvents {
    return _headsetChannel
        .receiveBroadcastStream()
        .map((event) => event.toString());
  }
}
