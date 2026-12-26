import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/movix_theme.dart';
import '../../domain/entities/video_item.dart';
import '../providers/app_providers.dart';
import 'player/video_player_screen.dart';

class NetworkStreamScreen extends ConsumerStatefulWidget {
  const NetworkStreamScreen({super.key});

  @override
  ConsumerState<NetworkStreamScreen> createState() =>
      _NetworkStreamScreenState();
}

class _NetworkStreamScreenState extends ConsumerState<NetworkStreamScreen> {
  final _urlController = TextEditingController();

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _playUrl(String rawUrl) async {
    final l10n = AppLocalizations.of(context);
    final url = rawUrl.trim();
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasScheme || url.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.t('invalid_url'))),
      );
      return;
    }

    final title = uri.pathSegments.isNotEmpty && uri.pathSegments.last.isNotEmpty
        ? uri.pathSegments.last
        : uri.host;

    await ref.read(userDataProvider.notifier).saveNetworkStream(url, title);

    if (!mounted) return;
    final video = VideoItem(
      id: url,
      path: url,
      title: title,
      folderName: 'Local Network',
      folderPath: uri.host,
      durationMs: 0,
      sizeBytes: 0,
      width: 0,
      height: 0,
      mimeType: 'video/network',
      dateAdded: DateTime.now(),
      isNetworkStream: true,
    );

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => VideoPlayerScreen(video: video)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final recent = ref.watch(userDataProvider).recentStreams;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('network_stream'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: MovixColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0x14FFFFFF)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('network_stream_desc'),
                  style: const TextStyle(
                    color: MovixColors.textSecondary,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _urlController,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    hintText: l10n.t('network_url_hint'),
                    prefixIcon: const Icon(Icons.link_rounded),
                    filled: true,
                    fillColor: MovixColors.surfaceElevated,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => _playUrl(_urlController.text),
                    style: FilledButton.styleFrom(
                      backgroundColor: MovixColors.accentCrimson,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(l10n.t('play_stream')),
                  ),
                ),
              ],
            ),
          ),
          if (recent.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              l10n.t('recent_streams'),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            ...recent.map((row) {
              final url = (row['url'] ?? '').toString();
              final title = (row['title'] ?? url).toString();
              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(Icons.wifi_tethering_rounded,
                      color: MovixColors.info),
                  title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(
                    url,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: MovixColors.textMuted, fontSize: 12),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: MovixColors.textMuted),
                    onPressed: () => ref
                        .read(userDataProvider.notifier)
                        .deleteNetworkStream(url),
                  ),
                  onTap: () => _playUrl(url),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
