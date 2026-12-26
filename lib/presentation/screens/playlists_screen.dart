import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/movix_theme.dart';
import '../../domain/entities/video_folder.dart';
import '../../domain/entities/video_item.dart';
import '../providers/app_providers.dart';
import '../widgets/add_to_playlist_sheet.dart';
import '../widgets/video_card.dart';
import 'player/video_player_screen.dart';

class PlaylistsScreen extends ConsumerWidget {
  const PlaylistsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final playlists = ref.watch(userDataProvider).playlists;

    return Scaffold(
      appBar: AppBar(
        title: Text('${l10n.t('playlists')} (${playlists.length})'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: MovixColors.accentCrimson,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.playlist_add_rounded),
        label: Text(l10n.t('new_playlist')),
        onPressed: () async {
          final name = await showCreatePlaylistDialog(context);
          if (name != null && name.isNotEmpty) {
            await ref.read(userDataProvider.notifier).createPlaylist(name);
          }
        },
      ),
      body: playlists.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.playlist_play_rounded,
                      size: 58, color: MovixColors.textMuted),
                  const SizedBox(height: 12),
                  Text(
                    l10n.t('empty_playlists'),
                    style: const TextStyle(color: MovixColors.textSecondary),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 90),
              itemCount: playlists.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final pl = playlists[i];
                return InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PlaylistDetailScreen(playlistId: pl.id),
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
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            gradient: MovixColors.brandGradient,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.playlist_play_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pl.name,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${pl.videoPaths.length} ${l10n.t('videos_count')}',
                                style: const TextStyle(
                                  color: MovixColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (action) async {
                            if (action == 'rename') {
                              final newName = await showCreatePlaylistDialog(
                                context,
                                initialName: pl.name,
                              );
                              if (newName != null && newName.isNotEmpty) {
                                await ref
                                    .read(userDataProvider.notifier)
                                    .renamePlaylist(pl.id, newName);
                              }
                            } else if (action == 'delete') {
                              await ref
                                  .read(userDataProvider.notifier)
                                  .deletePlaylist(pl.id);
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'rename',
                              child: Text(l10n.t('rename')),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text(
                                l10n.t('delete'),
                                style:
                                    const TextStyle(color: MovixColors.error),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class PlaylistDetailScreen extends ConsumerWidget {
  final int playlistId;

  const PlaylistDetailScreen({super.key, required this.playlistId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final playlists = ref.watch(userDataProvider).playlists;
    final MovixPlaylist? playlist = playlists
        .where((p) => p.id == playlistId)
        .cast<MovixPlaylist?>()
        .firstOrNull;

    if (playlist == null) {
      return const Scaffold(body: Center(child: Text('Playlist not found')));
    }

    final library = ref.watch(libraryProvider);
    final videoByPath = {for (final v in library.videos) v.path: v};
    final videos = playlist.videoPaths
        .map((p) => videoByPath[p])
        .whereType<VideoItem>()
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(playlist.name),
      ),
      body: videos.isEmpty
          ? Center(
              child: Text(
                l10n.t('no_videos_found'),
                style: const TextStyle(color: MovixColors.textMuted),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
              itemCount: videos.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final v = videos[i];
                return VideoListTileCard(
                  video: v,
                  trailingExtra: IconButton(
                    icon: const Icon(
                      Icons.remove_circle_outline_rounded,
                      size: 18,
                      color: MovixColors.textMuted,
                    ),
                    onPressed: () => ref
                        .read(userDataProvider.notifier)
                        .removeVideoFromPlaylist(playlist.id, v.path),
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => VideoPlayerScreen(
                        video: v,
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
