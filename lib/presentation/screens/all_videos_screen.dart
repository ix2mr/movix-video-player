import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/theme/movix_theme.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/video_item.dart';
import '../providers/app_providers.dart';
import '../widgets/video_card.dart';
import 'player/video_player_screen.dart';

class AllVideosScreen extends ConsumerStatefulWidget {
  const AllVideosScreen({super.key});

  @override
  ConsumerState<AllVideosScreen> createState() => _AllVideosScreenState();
}

class _AllVideosScreenState extends ConsumerState<AllVideosScreen> {
  bool _isGrid = false;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openVideo(BuildContext context, VideoItem video, List<VideoItem> list) {
    final idx = list.indexOf(video);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VideoPlayerScreen(
          video: video,
          playlist: list,
          initialIndex: idx >= 0 ? idx : 0,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final library = ref.watch(libraryProvider);
    final videos = library.filteredAndSortedVideos;

    return Scaffold(
      appBar: AppBar(
        title: Text('${l10n.t('all_videos')} (${videos.length})'),
        actions: [
          IconButton(
            icon: Icon(_isGrid ? Icons.view_list_rounded : Icons.grid_view_rounded),
            onPressed: () => setState(() => _isGrid = !_isGrid),
          ),
          PopupMenuButton<VideoSortOption>(
            icon: const Icon(Icons.sort_rounded),
            initialValue: library.sortOption,
            onSelected: (opt) =>
                ref.read(libraryProvider.notifier).setSortOption(opt),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: VideoSortOption.dateDesc,
                child: Text(l10n.t('sort_date')),
              ),
              PopupMenuItem(
                value: VideoSortOption.nameAsc,
                child: Text(l10n.t('sort_name')),
              ),
              PopupMenuItem(
                value: VideoSortOption.durationDesc,
                child: Text(l10n.t('sort_duration')),
              ),
              PopupMenuItem(
                value: VideoSortOption.sizeDesc,
                child: Text(l10n.t('sort_size')),
              ),
              PopupMenuItem(
                value: VideoSortOption.qualityDesc,
                child: Text(l10n.t('sort_quality')),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (q) =>
                  ref.read(libraryProvider.notifier).setSearchQuery(q),
              decoration: InputDecoration(
                hintText: l10n.t('search'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: library.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchController.clear();
                          ref.read(libraryProvider.notifier).setSearchQuery('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: MovixColors.surface,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0x14FFFFFF)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0x14FFFFFF)),
                ),
              ),
            ),
          ),

          // Quality Filter Chips
          SizedBox(
            height: 38,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                for (final entry in [
                  ('all', l10n.t('filter_all')),
                  ('4k', l10n.t('filter_4k')),
                  ('hd', l10n.t('filter_hd')),
                  ('720', l10n.t('filter_720')),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(entry.$2),
                      selected: library.qualityFilter == entry.$1,
                      selectedColor: MovixColors.accentCrimson,
                      onSelected: (_) => ref
                          .read(libraryProvider.notifier)
                          .setQualityFilter(entry.$1),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Videos List / Grid
          Expanded(
            child: videos.isEmpty
                ? Center(
                    child: Text(
                      l10n.t('no_videos_found'),
                      style: const TextStyle(color: MovixColors.textMuted),
                    ),
                  )
                : RefreshIndicator(
                    color: MovixColors.accentCrimson,
                    onRefresh: () =>
                        ref.read(libraryProvider.notifier).refresh(),
                    child: _isGrid
                        ? GridView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 1.05,
                            ),
                            itemCount: videos.length,
                            itemBuilder: (_, i) => VideoGridCard(
                              video: videos[i],
                              onTap: () =>
                                  _openVideo(context, videos[i], videos),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                            itemCount: videos.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, i) => VideoListTileCard(
                              video: videos[i],
                              onTap: () =>
                                  _openVideo(context, videos[i], videos),
                            ),
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}
