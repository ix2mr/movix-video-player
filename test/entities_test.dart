import 'package:flutter_test/flutter_test.dart';
import 'package:movix_player/domain/entities/app_settings.dart';
import 'package:movix_player/domain/entities/video_folder.dart';
import 'package:movix_player/domain/entities/video_item.dart';

void main() {
  group('Domain entities', () {
    test('VideoItem parses native map and extracts extension', () {
      final item = VideoItem.fromNativeMap({
        'id': '101',
        'path': '/storage/emulated/0/Movies/Inception.4K.mkv',
        'title': 'Inception 4K',
        'folderName': 'Movies',
        'folderPath': '/storage/emulated/0/Movies',
        'duration': 8880000,
        'size': 4294967296,
        'width': 3840,
        'height': 2160,
        'mimeType': 'video/x-matroska',
        'dateAdded': 1700000000,
      });

      expect(item.title, 'Inception 4K');
      expect(item.extension, 'MKV');
      expect(item.qualityScore, 3840 * 2160);
      expect(item.duration, const Duration(milliseconds: 8880000));
    });

    test('PlaybackProgress calculates progressRatio and remainingMs', () {
      final p = PlaybackProgress(
        videoPath: '/movies/a.mp4',
        positionMs: 30000,
        durationMs: 120000,
        lastWatchedAt: DateTime.now(),
      );

      expect(p.progressRatio, closeTo(0.25, 0.001));
      expect(p.remainingMs, 90000);
    });

    test('EqualizerSettings returns 5 bands for every preset', () {
      for (final preset in EqualizerPreset.values) {
        final bands = EqualizerSettings.presetBands(preset);
        expect(bands.length, 5);
      }
    });

    test('SubtitleSettings round-trips through map', () {
      const original = SubtitleSettings(
        fontSize: 28,
        textColorValue: 0xFFFFE066,
        backgroundOpacity: 0.7,
        delaySeconds: 1.5,
        bold: true,
      );
      final parsed = SubtitleSettings.fromMap(original.toMap());
      expect(parsed.fontSize, 28);
      expect(parsed.textColorValue, 0xFFFFE066);
      expect(parsed.backgroundOpacity, 0.7);
      expect(parsed.delaySeconds, 1.5);
      expect(parsed.bold, isTrue);
    });
  });
}
