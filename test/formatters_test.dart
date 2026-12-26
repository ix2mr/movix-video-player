import 'package:flutter_test/flutter_test.dart';
import 'package:movix_player/core/utils/formatters.dart';

void main() {
  group('MovixFormatters', () {
    test('formats short and long durations accurately', () {
      expect(MovixFormatters.formatDuration(const Duration(seconds: 0)), '00:00');
      expect(MovixFormatters.formatDuration(const Duration(seconds: 65)), '01:05');
      expect(
        MovixFormatters.formatDuration(
          const Duration(hours: 2, minutes: 7, seconds: 9),
        ),
        '2:07:09',
      );
      expect(MovixFormatters.formatDurationMs(90000), '01:30');
    });

    test('formats file sizes across B, KB, MB, GB', () {
      expect(MovixFormatters.formatFileSize(0), '0 B');
      expect(MovixFormatters.formatFileSize(512), '512 B');
      expect(MovixFormatters.formatFileSize(1024 * 1024 * 5), '5.0 MB');
      expect(
        MovixFormatters.formatFileSize(1024 * 1024 * 1024 * 2),
        '2.0 GB',
      );
    });

    test('detects resolution badges accurately', () {
      expect(MovixFormatters.resolutionBadge(3840, 2160), '4K');
      expect(MovixFormatters.resolutionBadge(2560, 1440), '2K');
      expect(MovixFormatters.resolutionBadge(1920, 1080), '1080p');
      expect(MovixFormatters.resolutionBadge(1280, 720), '720p');
      expect(MovixFormatters.resolutionBadge(854, 480), '480p');
      expect(MovixFormatters.resolutionBadge(640, 360), 'SD');
      expect(MovixFormatters.resolutionBadge(0, 0), '');
    });
  });
}
