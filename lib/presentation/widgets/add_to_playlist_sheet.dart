import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/movix_theme.dart';
import '../../domain/entities/video_item.dart';
import '../providers/app_providers.dart';

void showAddToPlaylistSheet(
  BuildContext context,
  WidgetRef ref,
  VideoItem video,
) {
  final l10n = AppLocalizations.of(context);

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => Consumer(
      builder: (context, ref, _) {
        final playlists = ref.watch(userDataProvider).playlists;
        return SafeArea(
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.t('add_to_playlist'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        final name = await showCreatePlaylistDialog(context);
                        if (name != null && name.trim().isNotEmpty) {
                          final id = await ref
                              .read(userDataProvider.notifier)
                              .createPlaylist(name);
                          await ref
                              .read(userDataProvider.notifier)
                              .addVideoToPlaylist(id, video.path);
                          if (context.mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(l10n.t('added_to_playlist')),
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(l10n.t('new_playlist')),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (playlists.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text(
                        l10n.t('empty_playlists'),
                        style: const TextStyle(color: MovixColors.textMuted),
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 300),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: playlists.length,
                      itemBuilder: (_, i) {
                        final pl = playlists[i];
                        final contains = pl.videoPaths.contains(video.path);
                        return ListTile(
                          leading: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: MovixColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.playlist_play_rounded,
                              color: MovixColors.accentAmber,
                            ),
                          ),
                          title: Text(pl.name),
                          subtitle: Text(
                            '${pl.videoPaths.length} ${l10n.t('videos_count')}',
                            style: const TextStyle(
                              color: MovixColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                          trailing: Icon(
                            contains
                                ? Icons.check_circle_rounded
                                : Icons.add_circle_outline_rounded,
                            color: contains
                                ? MovixColors.success
                                : MovixColors.textSecondary,
                          ),
                          onTap: () async {
                            if (contains) {
                              await ref
                                  .read(userDataProvider.notifier)
                                  .removeVideoFromPlaylist(pl.id, video.path);
                            } else {
                              await ref
                                  .read(userDataProvider.notifier)
                                  .addVideoToPlaylist(pl.id, video.path);
                            }
                            if (context.mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    l10n.t(
                                      contains
                                          ? 'removed_from_playlist'
                                          : 'added_to_playlist',
                                    ),
                                  ),
                                ),
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

Future<String?> showCreatePlaylistDialog(
  BuildContext context, {
  String initialName = '',
}) async {
  final l10n = AppLocalizations.of(context);
  final controller = TextEditingController(text: initialName);

  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(
        initialName.isEmpty ? l10n.t('new_playlist') : l10n.t('rename'),
      ),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(
          hintText: l10n.t('playlist_name'),
          filled: true,
          fillColor: MovixColors.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(l10n.t('cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, controller.text.trim()),
          style: FilledButton.styleFrom(
            backgroundColor: MovixColors.accentCrimson,
          ),
          child: Text(
            initialName.isEmpty ? l10n.t('create') : l10n.t('save'),
          ),
        ),
      ],
    ),
  );
}
