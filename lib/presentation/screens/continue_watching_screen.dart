import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/movix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/video_item.dart';
import '../providers/app_providers.dart';
import '../widgets/video_card.dart';
import 'player/video_player_screen.dart';

class ContinueWatchingScreen extends ConsumerWidget {
  const ContinueWatchingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final library = ref.watch(libraryProvider);
    final userData = ref.watch(userDataProvider);

    final videoByPath = {for (final v in library.videos) v.path: v};
    final entries = userData.progressMap.values.toList()
      ..sort((a, b) => b.lastWatchedAt.compareTo(a.lastWatchedAt));

    final items = entries
        .map((p) => (p, videoByPath[p.videoPath]))
        .where((e) => e.$2 != null)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('continue_watching')),
        actions: [
          if (items.isNotEmpty)
            IconButton(
              tooltip: l10n.t('clear_history'),
              icon: const Icon(Icons.delete_sweep_rounded),
              onPressed: () async {
                await ref.read(userDataProvider.notifier).clearHistory();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.t('history_cleared'))),
                  );
                }
              },
            ),
        ],
      ),
      body: items.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.history_rounded,
                      size: 54, color: MovixColors.textMuted),
                  const SizedBox(height: 12),
                  Text(
                    l10n.t('empty_continue'),
                    style: const TextStyle(color: MovixColors.textSecondary),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final progress = items[i].$1;
                final VideoItem video = items[i].$2!;
                return VideoListTileCard(
                  video: video,
                  trailingExtra: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${MovixFormatters.formatDurationMs(progress.remainingMs)} ${l10n.t('remaining')}',
                        style: const TextStyle(
                          color: MovixColors.accentAmber,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded,
                            size: 16, color: MovixColors.textMuted),
                        onPressed: () => ref
                            .read(userDataProvider.notifier)
                            .removeProgress(video.path),
                      ),
                    ],
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => VideoPlayerScreen(
                        video: video,
                        playlist: items.map((e) => e.$2!).toList(),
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
