import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movix_player/core/localization/app_localizations.dart';
import 'package:movix_player/core/theme/movix_theme.dart';
import 'package:movix_player/domain/entities/video_folder.dart';
import 'package:movix_player/domain/entities/video_item.dart';
import 'package:movix_player/domain/repositories/video_library_repository.dart';
import 'package:movix_player/presentation/providers/app_providers.dart';
import 'package:movix_player/presentation/screens/main_shell_screen.dart';

class FakeVideoLibraryRepository implements VideoLibraryRepository {
  final List<VideoItem> _videos;
  FakeVideoLibraryRepository(this._videos);

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<List<VideoItem>> getAllVideos() async => _videos;

  @override
  List<VideoFolder> groupByFolders(List<VideoItem> videos) => [
        VideoFolder(
          name: 'Movies',
          path: '/storage/Movies',
          videos: videos,
        ),
      ];

  @override
  Future<String?> loadThumbnail(String videoPath) async => null;
}

void main() {
  testWidgets('MOVIX MainShell renders Home, All Videos, and Settings',
      (tester) async {
    final sampleVideo = VideoItem(
      id: '1',
      path: '/storage/Movies/Interstellar.mkv',
      title: 'Interstellar',
      folderName: 'Movies',
      folderPath: '/storage/Movies',
      durationMs: 10140000,
      sizeBytes: 5368709120,
      width: 3840,
      height: 2160,
      mimeType: 'video/x-matroska',
      dateAdded: DateTime(2026, 1, 1),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          videoLibraryRepositoryProvider.overrideWithValue(
            FakeVideoLibraryRepository([sampleVideo]),
          ),
        ],
        child: MaterialApp(
          theme: MovixTheme.darkTheme(),
          locale: const Locale('en'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const MainShellScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('MOVIX'), findsWidgets);
    expect(find.text('Interstellar'), findsWidgets);
    expect(find.text('Quick Access'), findsOneWidget);
  });
}
