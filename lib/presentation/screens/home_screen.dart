import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/movix_theme.dart';
import '../../core/utils/formatters.dart';
import '../../domain/entities/video_item.dart';
import '../providers/app_providers.dart';
import '../widgets/movix_logo.dart';
import '../widgets/video_card.dart';
import 'folders_screen.dart';
import 'network_stream_screen.dart';
import 'player/video_player_screen.dart';

class HomeScreen extends ConsumerWidget {
  final ValueChanged<int> onNavigateSection;

  const HomeScreen({
    super.key,
    required this.onNavigateSection,
  });

  void _openVideo(
    BuildContext context,
    VideoItem video, [
    List<VideoItem> playlist = const [],
  ]) {
    final idx = playlist.indexWhere((v) => v.path == video.path);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VideoPlayerScreen(
          video: video,
          playlist: playlist,
          initialIndex: idx >= 0 ? idx : 0,
        ),
      ),
    );
  }

  Future<void> _pickAndPlayLocalFile(BuildContext context) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.video);
    final file = result?.files.single;
    if (file == null || file.path == null || !context.mounted) return;
    final video = VideoItem(
      id: file.path!,
      path: file.path!,
      title: file.name,
      folderName: 'Picked File',
      folderPath: '',
      durationMs: 0,
      sizeBytes: file.size,
      width: 0,
      height: 0,
      mimeType: 'video/*',
      dateAdded: DateTime.now(),
    );
    _openVideo(context, video);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final library = ref.watch(libraryProvider);
    final userData = ref.watch(userDataProvider);

    final videoByPath = {for (final v in library.videos) v.path: v};
    final continueItems = userData.progressMap.values
        .map((p) => videoByPath[p.videoPath])
        .whereType<VideoItem>()
        .toList();
    final heroVideo = continueItems.isNotEmpty
        ? continueItems.first
        : (library.videos.isNotEmpty ? library.videos.first : null);
    final recentlyAdded = library.videos.take(10).toList();
    final favoriteVideos = userData.favorites
        .map((p) => videoByPath[p])
        .whereType<VideoItem>()
        .take(8)
        .toList();

    return RefreshIndicator(
      color: MovixColors.accentCrimson,
      onRefresh: () => ref.read(libraryProvider.notifier).refresh(),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverAppBar(
            floating: true,
            backgroundColor: MovixColors.background.withValues(alpha: 0.92),
            title: const MovixLogo(size: 32),
            actions: [
              IconButton(
                tooltip: l10n.t('open_file'),
                icon: const Icon(Icons.folder_open_rounded),
                onPressed: () => _pickAndPlayLocalFile(context),
              ),
              IconButton(
                tooltip: l10n.t('network_stream'),
                icon: const Icon(Icons.wifi_tethering_rounded),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const NetworkStreamScreen(),
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.t('refresh'),
                icon: const Icon(Icons.refresh_rounded),
                onPressed: () => ref.read(libraryProvider.notifier).refresh(),
              ),
            ],
          ),

          if (!library.hasPermission && !library.isLoading)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _PermissionCard(
                onGrant: () => ref
                    .read(libraryProvider.notifier)
                    .requestPermissionAndScan(),
                onOpenFile: () => _pickAndPlayLocalFile(context),
              ),
            )
          else if (library.isLoading && library.videos.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(
                  color: MovixColors.accentCrimson,
                ),
              ),
            )
          else ...[
            // 1. Hero Cinema Banner
            if (heroVideo != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                  child: _HeroVideoBanner(
                    video: heroVideo,
                    progress: userData.progressMap[heroVideo.path],
                    isContinue: continueItems.isNotEmpty,
                    onPlay: () => _openVideo(context, heroVideo, library.videos),
                  ),
                ),
              )
            else
              SliverToBoxAdapter(
                child: _EmptyLibraryBanner(
                  onOpenFile: () => _pickAndPlayLocalFile(context),
                  onOpenNetwork: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NetworkStreamScreen(),
                    ),
                  ),
                ),
              ),

            // 2. Quick Access Hub to all 8 Sections
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.t('quick_access'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    GridView.count(
                      crossAxisCount: 4,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 0.96,
                      children: [
                        _QuickTile(
                          icon: Icons.video_library_rounded,
                          label: l10n.t('all_videos'),
                          count: '${library.videos.length}',
                          color: MovixColors.accentCrimson,
                          onTap: () => onNavigateSection(1),
                        ),
                        _QuickTile(
                          icon: Icons.folder_rounded,
                          label: l10n.t('folders'),
                          count: '${library.folders.length}',
                          color: MovixColors.accentAmber,
                          onTap: () => onNavigateSection(2),
                        ),
                        _QuickTile(
                          icon: Icons.history_rounded,
                          label: l10n.t('continue_watching'),
                          count: '${continueItems.length}',
                          color: MovixColors.info,
                          onTap: () => onNavigateSection(3),
                        ),
                        _QuickTile(
                          icon: Icons.favorite_rounded,
                          label: l10n.t('favorites'),
                          count: '${userData.favorites.length}',
                          color: const Color(0xFFFF5E7E),
                          onTap: () => onNavigateSection(4),
                        ),
                        _QuickTile(
                          icon: Icons.playlist_play_rounded,
                          label: l10n.t('playlists'),
                          count: '${userData.playlists.length}',
                          color: MovixColors.success,
                          onTap: () => onNavigateSection(5),
                        ),
                        _QuickTile(
                          icon: Icons.new_releases_rounded,
                          label: l10n.t('recently_added'),
                          count: '${recentlyAdded.length}',
                          color: const Color(0xFFA78BFA),
                          onTap: () => onNavigateSection(6),
                        ),
                        _QuickTile(
                          icon: Icons.wifi_tethering_rounded,
                          label: l10n.t('network_stream').split('/').first,
                          count: '${userData.recentStreams.length}',
                          color: const Color(0xFF2DD4BF),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const NetworkStreamScreen(),
                            ),
                          ),
                        ),
                        _QuickTile(
                          icon: Icons.settings_rounded,
                          label: l10n.t('settings'),
                          count: '',
                          color: MovixColors.textSecondary,
                          onTap: () => onNavigateSection(7),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // 3. Continue Watching Row
            if (continueItems.isNotEmpty) ...[
              _SectionHeader(
                title: l10n.t('continue_watching'),
                onSeeAll: () => onNavigateSection(3),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 168,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: continueItems.take(8).length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) {
                      final v = continueItems[i];
                      return SizedBox(
                        width: 210,
                        child: VideoGridCard(
                          video: v,
                          onTap: () => _openVideo(context, v, continueItems),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],

            // 4. Recently Added Row
            if (recentlyAdded.isNotEmpty) ...[
              _SectionHeader(
                title: l10n.t('recently_added'),
                onSeeAll: () => onNavigateSection(6),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 168,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: recentlyAdded.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) {
                      final v = recentlyAdded[i];
                      return SizedBox(
                        width: 210,
                        child: VideoGridCard(
                          video: v,
                          onTap: () => _openVideo(context, v, recentlyAdded),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],

            // 5. Folders Preview
            if (library.folders.isNotEmpty) ...[
              _SectionHeader(
                title: l10n.t('folders'),
                onSeeAll: () => onNavigateSection(2),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 92,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: library.folders.take(8).length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final folder = library.folders[i];
                      return InkWell(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => FolderDetailScreen(folder: folder),
                          ),
                        ),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          width: 160,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: MovixColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0x14FFFFFF)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.folder_rounded,
                                color: MovixColors.accentAmber,
                                size: 24,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                folder.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '${folder.videoCount} ${l10n.t('videos_count')}',
                                style: const TextStyle(
                                  color: MovixColors.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],

            // 6. Favorites Preview
            if (favoriteVideos.isNotEmpty) ...[
              _SectionHeader(
                title: l10n.t('favorites'),
                onSeeAll: () => onNavigateSection(4),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 168,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: favoriteVideos.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) {
                      final v = favoriteVideos[i];
                      return SizedBox(
                        width: 210,
                        child: VideoGridCard(
                          video: v,
                          onTap: () => _openVideo(context, v, favoriteVideos),
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ],
        ],
      ),
    );
  }
}

class _HeroVideoBanner extends StatelessWidget {
  final VideoItem video;
  final dynamic progress;
  final bool isContinue;
  final VoidCallback onPlay;

  const _HeroVideoBanner({
    required this.video,
    required this.progress,
    required this.isContinue,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GestureDetector(
      onTap: onPlay,
      child: Container(
        height: 205,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0x1FFFFFFF)),
          boxShadow: [
            BoxShadow(
              color: MovixColors.accentCrimson.withValues(alpha: 0.14),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            VideoThumbnailBox(
              video: video,
              borderRadius: BorderRadius.zero,
              showBadges: false,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(gradient: MovixColors.heroScrim),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      gradient: MovixColors.brandGradient,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isContinue
                          ? l10n.t('continue_watching')
                          : l10n.t('recently_added'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    video.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${video.folderName} • ${MovixFormatters.formatDurationMs(video.durationMs)}'
                          '${video.width > 0 ? ' • ${MovixFormatters.resolutionBadge(video.width, video.height)}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: MovixColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: MovixColors.brandGradient,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.play_arrow_rounded,
                                color: Colors.white, size: 18),
                            const SizedBox(width: 4),
                            Text(
                              l10n.t(isContinue ? 'resume' : 'play'),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String count;
  final Color color;
  final VoidCallback onTap;

  const _QuickTile({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: MovixColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x12FFFFFF)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (count.isNotEmpty)
              Text(
                count,
                style: const TextStyle(
                  color: MovixColors.textMuted,
                  fontSize: 10,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback onSeeAll;

  const _SectionHeader({required this.title, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            TextButton(
              onPressed: onSeeAll,
              child: Text(
                l10n.t('see_all'),
                style: const TextStyle(
                  color: MovixColors.accentAmber,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  final VoidCallback onGrant;
  final VoidCallback onOpenFile;

  const _PermissionCard({required this.onGrant, required this.onOpenFile});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: MovixColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0x1AFFFFFF)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MovixLogo(size: 58, showWordmark: false),
              const SizedBox(height: 16),
              Text(
                l10n.t('permission_title'),
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.t('permission_desc'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: MovixColors.textSecondary,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onGrant,
                  style: FilledButton.styleFrom(
                    backgroundColor: MovixColors.accentCrimson,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.folder_special_rounded),
                  label: Text(l10n.t('grant_permission')),
                ),
              ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: onOpenFile,
                icon: const Icon(Icons.video_file_rounded),
                label: Text(l10n.t('open_file')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyLibraryBanner extends StatelessWidget {
  final VoidCallback onOpenFile;
  final VoidCallback onOpenNetwork;

  const _EmptyLibraryBanner({
    required this.onOpenFile,
    required this.onOpenNetwork,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: MovixColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x14FFFFFF)),
      ),
      child: Column(
        children: [
          const Icon(Icons.local_movies_rounded,
              color: MovixColors.accentAmber, size: 42),
          const SizedBox(height: 10),
          Text(
            l10n.t('no_videos_found'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.t('no_videos_hint'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: MovixColors.textSecondary,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: onOpenFile,
                style: FilledButton.styleFrom(
                  backgroundColor: MovixColors.accentCrimson,
                ),
                icon: const Icon(Icons.file_open_rounded, size: 18),
                label: Text(l10n.t('open_file')),
              ),
              const SizedBox(width: 10),
              OutlinedButton.icon(
                onPressed: onOpenNetwork,
                icon: const Icon(Icons.wifi_tethering_rounded, size: 18),
                label: Text(l10n.t('open_url')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
