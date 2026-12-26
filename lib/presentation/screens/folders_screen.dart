import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/movix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/video_folder.dart';
import '../providers/app_providers.dart';
import '../widgets/video_card.dart';
import 'player/video_player_screen.dart';

class FoldersScreen extends ConsumerWidget {
  const FoldersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final library = ref.watch(libraryProvider);
    final folders = library.folders;

    return Scaffold(
      appBar: AppBar(
        title: Text('${l10n.t('folders')} (${folders.length})'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.read(libraryProvider.notifier).refresh(),
          ),
        ],
      ),
      body: folders.isEmpty
          ? Center(
              child: Text(
                l10n.t('no_videos_found'),
                style: const TextStyle(color: MovixColors.textMuted),
              ),
            )
          : RefreshIndicator(
              color: MovixColors.accentCrimson,
              onRefresh: () => ref.read(libraryProvider.notifier).refresh(),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: folders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final folder = folders[i];
                  return InkWell(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FolderDetailScreen(folder: folder),
                      ),
                    ),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: MovixColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0x14FFFFFF)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  MovixColors.accentAmber.withValues(alpha: 0.25),
                                  MovixColors.accentCrimson
                                      .withValues(alpha: 0.15),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.folder_rounded,
                              color: MovixColors.accentAmber,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  folder.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${folder.videoCount} ${l10n.t('videos_count')} • '
                                  '${MovixFormatters.formatFileSize(folder.totalSizeBytes)} • '
                                  '${MovixFormatters.formatDurationMs(folder.totalDurationMs)}',
                                  style: const TextStyle(
                                    color: MovixColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: MovixColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class FolderDetailScreen extends StatelessWidget {
  final VideoFolder folder;

  const FolderDetailScreen({super.key, required this.folder});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(folder.name, style: const TextStyle(fontSize: 18)),
            Text(
              '${folder.videoCount} ${l10n.t('videos_count')}',
              style: const TextStyle(
                color: MovixColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        itemCount: folder.videos.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final video = folder.videos[i];
          return VideoListTileCard(
            video: video,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => VideoPlayerScreen(
                  video: video,
                  playlist: folder.videos,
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
