import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/movix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/video_item.dart';

void showVideoInfoSheet(BuildContext context, VideoItem video) {
  final l10n = AppLocalizations.of(context);
  final resBadge = MovixFormatters.resolutionBadge(video.width, video.height);

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: Padding(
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
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: MovixColors.brandGradient,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.movie_filter_rounded,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.t('video_info'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: MovixColors.accentAmber,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        video.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _infoRow(
              l10n.t('resolution'),
              '${MovixFormatters.formatResolution(video.width, video.height)}'
              '${resBadge.isNotEmpty ? ' ($resBadge)' : ''}',
            ),
            _infoRow(
              l10n.t('duration'),
              MovixFormatters.formatDurationMs(video.durationMs),
            ),
            _infoRow(
              l10n.t('file_size'),
              MovixFormatters.formatFileSize(video.sizeBytes),
            ),
            _infoRow(
              l10n.t('format'),
              '${video.extension.isNotEmpty ? video.extension : 'VIDEO'} (${video.mimeType})',
            ),
            _infoRow(l10n.t('folder'), video.folderName),
            _infoRow(
              l10n.t('date_added'),
              MovixFormatters.formatRelativeDate(
                video.dateAdded,
                isArabic: l10n.isArabic,
              ),
            ),
            _infoRow(l10n.t('file_path'), video.path),
          ],
        ),
      ),
    ),
  );
}

Widget _infoRow(String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 105,
          child: Text(
            label,
            style: const TextStyle(
              color: MovixColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: MovixColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}
