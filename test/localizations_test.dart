import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movix_player/core/localization/app_localizations.dart';

void main() {
  group('AppLocalizations', () {
    test('provides Arabic and English translations for all 8 sections', () {
      const ar = AppLocalizations(Locale('ar'));
      const en = AppLocalizations(Locale('en'));

      const keys = [
        'home',
        'all_videos',
        'folders',
        'continue_watching',
        'favorites',
        'playlists',
        'recently_added',
        'settings',
      ];

      for (final key in keys) {
        expect(ar.t(key), isNotEmpty);
        expect(en.t(key), isNotEmpty);
        expect(ar.t(key), isNot(equals(key)));
        expect(en.t(key), isNot(equals(key)));
      }

      expect(ar.isArabic, isTrue);
      expect(en.isArabic, isFalse);
    });
  });
}
