import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/movix_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../domain/entities/video_item.dart';
import '../../providers/app_providers.dart';

class PlayerMoreSheet extends ConsumerWidget {
  final VideoItem video;
  final int? sleepMinutes;
  final bool stopAtEndOfVideo;
  final Duration? loopPointA;
  final Duration? loopPointB;
  final Duration currentPosition;
  final bool cinemaMode;
  final void Function(int? minutes, bool endOfVideo) onSelectSleepTimer;
  final VoidCallback onSetPointA;
  final VoidCallback onSetPointB;
  final VoidCallback onClearLoop;
  final VoidCallback onToggleCinemaMode;
  final VoidCallback onEnterPip;
  final VoidCallback onShowInfo;
  final VoidCallback onAddToPlaylist;

  const PlayerMoreSheet({
    super.key,
    required this.video,
    required this.sleepMinutes,
    required this.stopAtEndOfVideo,
    required this.loopPointA,
    required this.loopPointB,
    required this.currentPosition,
    required this.cinemaMode,
    required this.onSelectSleepTimer,
    required this.onSetPointA,
    required this.onSetPointB,
    required this.onClearLoop,
    required this.onToggleCinemaMode,
    required this.onEnterPip,
    required this.onShowInfo,
    required this.onAddToPlaylist,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final userData = ref.watch(userDataProvider);
    final isWatchLater = userData.watchLater.contains(video.path);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // --- Sleep Timer ---
            Text(
              l10n.t('sleep_timer'),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: Text(l10n.t('timer_off')),
                  selected: sleepMinutes == null && !stopAtEndOfVideo,
                  onSelected: (_) {
                    onSelectSleepTimer(null, false);
                    Navigator.pop(context);
                  },
                ),
                for (final mins in [15, 30, 45, 60])
                  ChoiceChip(
                    label: Text('$mins ${l10n.t('minutes')}'),
                    selected: sleepMinutes == mins,
                    onSelected: (_) {
                      onSelectSleepTimer(mins, false);
                      Navigator.pop(context);
                    },
                  ),
                ChoiceChip(
                  label: Text(l10n.t('timer_end_of_video')),
                  selected: stopAtEndOfVideo,
                  onSelected: (_) {
                    onSelectSleepTimer(null, true);
                    Navigator.pop(context);
                  },
                ),
              ],
            ),

            const Divider(height: 26),

            // --- A-B Loop Repeat ---
            Text(
              l10n.t('ab_loop'),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      onSetPointA();
                      Navigator.pop(context);
                    },
                    child: Text(
                      loopPointA == null
                          ? l10n.t('set_point_a')
                          : 'A: ${MovixFormatters.formatDuration(loopPointA!)}',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: loopPointA != null
                        ? () {
                            onSetPointB();
                            Navigator.pop(context);
                          }
                        : null,
                    child: Text(
                      loopPointB == null
                          ? l10n.t('set_point_b')
                          : 'B: ${MovixFormatters.formatDuration(loopPointB!)}',
                    ),
                  ),
                ),
                if (loopPointA != null || loopPointB != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: l10n.t('clear_loop'),
                    icon: const Icon(Icons.close_rounded,
                        color: MovixColors.error),
                    onPressed: () {
                      onClearLoop();
                      Navigator.pop(context);
                    },
                  ),
                ],
              ],
            ),

            const Divider(height: 26),

            // --- Quick Actions ---
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.picture_in_picture_alt_rounded,
                  color: MovixColors.accentAmber),
              title: Text(l10n.t('pip_mode')),
              onTap: () {
                Navigator.pop(context);
                onEnterPip();
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                isWatchLater
                    ? Icons.watch_later_rounded
                    : Icons.watch_later_outlined,
                color: MovixColors.info,
              ),
              title: Text(l10n.t('watch_later')),
              onTap: () {
                ref
                    .read(userDataProvider.notifier)
                    .toggleWatchLater(video.path);
                Navigator.pop(context);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.playlist_add_rounded,
                  color: MovixColors.success),
              title: Text(l10n.t('add_to_playlist')),
              onTap: () {
                Navigator.pop(context);
                onAddToPlaylist();
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.info_outline_rounded,
                  color: MovixColors.textSecondary),
              title: Text(l10n.t('video_info')),
              onTap: () {
                Navigator.pop(context);
                onShowInfo();
              },
            ),
          ],
        ),
      ),
    );
  }
}
