import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/movix_theme.dart';
import '../../core/utils/formatters.dart';
import '../providers/app_providers.dart';
import '../widgets/video_card.dart';
import 'player/video_player_screen.dart';

class RecentlyAddedScreen extends ConsumerWidget {
  const RecentlyAddedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final library = ref.watch(libraryProvider);
    final videos = List.of(library.videos)
      ..sort((a, b) => b.dateAdded.compareTo(a.dateAdded));

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('recently_added')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.read(libraryProvider.notifier).refresh(),
          ),
        ],
      ),
      body: videos.isEmpty
          ? Center(
              child: Text(
                l10n.t('no_videos_found'),
                style: const TextStyle(color: MovixColors.textMuted),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: videos.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final video = videos[i];
                return VideoListTileCard(
                  video: video,
                  trailingExtra: Text(
                    MovixFormatters.formatRelativeDate(
                      video.dateAdded,
                      isArabic: l10n.isArabic,
                    ),
                    style: const TextStyle(
                      color: MovixColors.accentAmber,
                      fontSize: 10.5,
                    ),
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => VideoPlayerScreen(
                        video: video,
                        playlist: videos,
                        initialIndex: i,
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
