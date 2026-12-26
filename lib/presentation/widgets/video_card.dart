import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/movix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/video_folder.dart';
import '../../domain/entities/video_item.dart';
import '../providers/app_providers.dart';
import 'add_to_playlist_sheet.dart';
import 'video_info_sheet.dart';

class VideoThumbnailBox extends ConsumerWidget {
  final VideoItem video;
  final double? width;
  final double? height;
  final BorderRadius borderRadius;
  final PlaybackProgress? progress;
  final bool showBadges;

  const VideoThumbnailBox({
    super.key,
    required this.video,
    this.width,
    this.height,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
    this.progress,
    this.showBadges = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final thumbAsync = video.isNetworkStream
        ? const AsyncValue<String?>.data(null)
        : ref.watch(videoThumbnailProvider(video.path));
    final resBadge = MovixFormatters.resolutionBadge(video.width, video.height);

    return ClipRRect(
      borderRadius: borderRadius,
      child: Container(
        width: width,
        height: height,
        color: MovixColors.surfaceElevated,
        child: Stack(
          fit: StackFit.expand,
          children: [
            thumbAsync.when(
              data: (path) {
                if (path != null && File(path).existsSync()) {
                  return Image.file(
                    File(path),
                    fit: BoxFit.cover,
                    cacheWidth: 480,
                    errorBuilder: (_, __, ___) => _placeholder(),
                  );
                }
                return _placeholder();
              },
              loading: () => _placeholder(),
              error: (_, __) => _placeholder(),
            ),
            // Subtle bottom gradient for badge legibility
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.1),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.72),
                    ],
                  ),
                ),
              ),
            ),
            if (showBadges && resBadge.isNotEmpty)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                  decoration: BoxDecoration(
                    gradient: resBadge == '4K' || resBadge == '2K'
                        ? MovixColors.brandGradient
                        : null,
                    color: resBadge == '4K' || resBadge == '2K'
                        ? null
                        : Colors.black.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    resBadge,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
            if (showBadges && video.durationMs > 0)
              Positioned(
                bottom: progress != null ? 10 : 8,
                right: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    MovixFormatters.formatDurationMs(video.durationMs),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            if (progress != null && progress!.progressRatio > 0.01)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: LinearProgressIndicator(
                  value: progress!.progressRatio,
                  minHeight: 3.5,
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    MovixColors.accentCrimson,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF151B28), Color(0xFF0E121C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Icon(
          video.isNetworkStream
              ? Icons.wifi_tethering_rounded
              : Icons.movie_creation_outlined,
          color: MovixColors.textMuted.withValues(alpha: 0.5),
          size: 32,
        ),
      ),
    );
  }
}

class VideoListTileCard extends ConsumerWidget {
  final VideoItem video;
  final VoidCallback onTap;
  final Widget? trailingExtra;

  const VideoListTileCard({
    super.key,
    required this.video,
    required this.onTap,
    this.trailingExtra,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userData = ref.watch(userDataProvider);
    final progress = userData.progressMap[video.path];
    final isFav = userData.favorites.contains(video.path);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: MovixColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x12FFFFFF)),
          ),
          child: Row(
            children: [
              VideoThumbnailBox(
                video: video,
                width: 132,
                height: 78,
                progress: progress,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      video.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: MovixColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        _metaChip(
                          Icons.folder_outlined,
                          video.folderName,
                        ),
                        if (video.sizeBytes > 0)
                          _metaChip(
                            Icons.storage_rounded,
                            MovixFormatters.formatFileSize(video.sizeBytes),
                          ),
                        if (video.extension.isNotEmpty)
                          _metaChip(Icons.subtitles_outlined, video.extension),
                      ],
                    ),
                  ],
                ),
              ),
              if (trailingExtra != null) trailingExtra!,
              IconButton(
                icon: Icon(
                  isFav ? Icons.favorite_rounded : Icons.more_vert_rounded,
                  color: isFav
                      ? MovixColors.accentCrimson
                      : MovixColors.textSecondary,
                  size: 20,
                ),
                onPressed: () => showVideoActionsSheet(context, ref, video),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metaChip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: MovixColors.textMuted),
        const SizedBox(width: 3),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 110),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: MovixColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }
}

class VideoGridCard extends ConsumerWidget {
  final VideoItem video;
  final VoidCallback onTap;

  const VideoGridCard({
    super.key,
    required this.video,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userData = ref.watch(userDataProvider);
    final progress = userData.progressMap[video.path];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        onLongPress: () => showVideoActionsSheet(context, ref, video),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: MovixColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x12FFFFFF)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 10,
                child: VideoThumbnailBox(
                  video: video,
                  borderRadius: BorderRadius.zero,
                  progress: progress,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            video.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: MovixColors.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${video.folderName} • ${MovixFormatters.formatFileSize(video.sizeBytes)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: MovixColors.textMuted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    InkWell(
                      onTap: () => showVideoActionsSheet(context, ref, video),
                      borderRadius: BorderRadius.circular(20),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.more_vert_rounded,
                          size: 18,
                          color: MovixColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void showVideoActionsSheet(
  BuildContext context,
  WidgetRef ref,
  VideoItem video,
) {
  final l10n = AppLocalizations.of(context);
  final userData = ref.read(userDataProvider);
  final isFav = userData.favorites.contains(video.path);
  final isWatchLater = userData.watchLater.contains(video.path);

  showModalBottomSheet(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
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
            const SizedBox(height: 14),
            Text(
              video.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: Icon(
                isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: MovixColors.accentCrimson,
              ),
              title: Text(l10n.t('favorites')),
              onTap: () async {
                Navigator.pop(ctx);
                final added = await ref
                    .read(userDataProvider.notifier)
                    .toggleFavorite(video.path);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        l10n.t(
                          added
                              ? 'added_to_favorites'
                              : 'removed_from_favorites',
                        ),
                      ),
                    ),
                  );
                }
              },
            ),
            ListTile(
              leading: Icon(
                isWatchLater
                    ? Icons.watch_later_rounded
                    : Icons.watch_later_outlined,
                color: MovixColors.accentAmber,
              ),
              title: Text(l10n.t('watch_later')),
              onTap: () async {
                Navigator.pop(ctx);
                final added = await ref
                    .read(userDataProvider.notifier)
                    .toggleWatchLater(video.path);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        l10n.t(
                          added
                              ? 'added_to_watch_later'
                              : 'removed_from_watch_later',
                        ),
                      ),
                    ),
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.playlist_add_rounded,
                color: MovixColors.info,
              ),
              title: Text(l10n.t('add_to_playlist')),
              onTap: () {
                Navigator.pop(ctx);
                showAddToPlaylistSheet(context, ref, video);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.info_outline_rounded,
                color: MovixColors.textSecondary,
              ),
              title: Text(l10n.t('video_info')),
              onTap: () {
                Navigator.pop(ctx);
                showVideoInfoSheet(context, video);
              },
            ),
          ],
        ),
      ),
    ),
  );
}
