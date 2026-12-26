import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/movix_theme.dart';
import '../../domain/entities/video_item.dart';
import '../providers/app_providers.dart';
import '../widgets/video_card.dart';
import 'player/video_player_screen.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final library = ref.watch(libraryProvider);
    final userData = ref.watch(userDataProvider);

    final videoByPath = {for (final v in library.videos) v.path: v};
    final favVideos = userData.favorites
        .map((p) => videoByPath[p])
        .whereType<VideoItem>()
        .toList();
    final watchLaterVideos = userData.watchLater
        .map((p) => videoByPath[p])
        .whereType<VideoItem>()
        .toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.t('favorites')),
          bottom: TabBar(
            indicatorColor: MovixColors.accentCrimson,
            labelColor: MovixColors.accentCrimson,
            unselectedLabelColor: MovixColors.textSecondary,
            tabs: [
              Tab(
                icon: const Icon(Icons.favorite_rounded, size: 18),
                text: '${l10n.t('favorites')} (${favVideos.length})',
              ),
              Tab(
                icon: const Icon(Icons.watch_later_rounded, size: 18),
                text: '${l10n.t('watch_later')} (${watchLaterVideos.length})',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _VideoCollectionView(
              videos: favVideos,
              emptyIcon: Icons.favorite_border_rounded,
              emptyMessage: l10n.t('empty_favorites'),
            ),
            _VideoCollectionView(
              videos: watchLaterVideos,
              emptyIcon: Icons.watch_later_outlined,
              emptyMessage: l10n.t('empty_watch_later'),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoCollectionView extends StatelessWidget {
  final List<VideoItem> videos;
  final IconData emptyIcon;
  final String emptyMessage;

  const _VideoCollectionView({
    required this.videos,
    required this.emptyIcon,
    required this.emptyMessage,
  });

  @override
  Widget build(BuildContext context) {
    if (videos.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(emptyIcon, size: 54, color: MovixColors.textMuted),
            const SizedBox(height: 12),
            Text(
              emptyMessage,
              style: const TextStyle(color: MovixColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: videos.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => VideoListTileCard(
        video: videos[i],
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => VideoPlayerScreen(
              video: videos[i],
              playlist: videos,
              initialIndex: i,
            ),
          ),
        ),
      ),
    );
  }
}
