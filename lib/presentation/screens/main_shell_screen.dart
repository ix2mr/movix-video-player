import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/localization/app_localizations.dart';
import '../../core/platform/movix_native_bridge.dart';
import '../../core/theme/movix_theme.dart';
import '../../domain/entities/video_item.dart';
import '../providers/app_providers.dart';
import '../widgets/movix_logo.dart';
import 'all_videos_screen.dart';
import 'continue_watching_screen.dart';
import 'favorites_screen.dart';
import 'folders_screen.dart';
import 'home_screen.dart';
import 'player/video_player_screen.dart';
import 'playlists_screen.dart';
import 'recently_added_screen.dart';
import 'settings_screen.dart';

class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({super.key});

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  StreamSubscription<VideoItem>? _intentSub;

  @override
  void initState() {
    super.initState();
    _intentSub = MovixNativeBridge.incomingVideoEvents.listen(
      (video) {
        if (!mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => VideoPlayerScreen(video: video),
          ),
        );
      },
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _intentSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final currentIndex = ref.watch(currentSectionIndexProvider);

    void selectSection(int idx) {
      ref.read(currentSectionIndexProvider.notifier).state = idx;
    }

    final screens = [
      HomeScreen(onNavigateSection: selectSection),
      const AllVideosScreen(),
      const FoldersScreen(),
      const ContinueWatchingScreen(),
      const FavoritesScreen(),
      const PlaylistsScreen(),
      const RecentlyAddedScreen(),
      const SettingsScreen(),
    ];

    int navBarIndex;
    switch (currentIndex) {
      case 0:
        navBarIndex = 0;
        break;
      case 1:
        navBarIndex = 1;
        break;
      case 2:
        navBarIndex = 2;
        break;
      case 4:
      case 5:
        navBarIndex = 3;
        break;
      case 7:
        navBarIndex = 4;
        break;
      default:
        navBarIndex = 0;
    }

    return Scaffold(
      drawer: Drawer(
        backgroundColor: MovixColors.surface,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 12),
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: MovixLogo(size: 38),
              ),
              const Divider(height: 1),
              const SizedBox(height: 8),
              _drawerItem(
                context,
                icon: Icons.home_rounded,
                label: l10n.t('home'),
                selected: currentIndex == 0,
                onTap: () {
                  Navigator.pop(context);
                  selectSection(0);
                },
              ),
              _drawerItem(
                context,
                icon: Icons.video_library_rounded,
                label: l10n.t('all_videos'),
                selected: currentIndex == 1,
                onTap: () {
                  Navigator.pop(context);
                  selectSection(1);
                },
              ),
              _drawerItem(
                context,
                icon: Icons.folder_rounded,
                label: l10n.t('folders'),
                selected: currentIndex == 2,
                onTap: () {
                  Navigator.pop(context);
                  selectSection(2);
                },
              ),
              _drawerItem(
                context,
                icon: Icons.history_rounded,
                label: l10n.t('continue_watching'),
                selected: currentIndex == 3,
                onTap: () {
                  Navigator.pop(context);
                  selectSection(3);
                },
              ),
              _drawerItem(
                context,
                icon: Icons.favorite_rounded,
                label: l10n.t('favorites'),
                selected: currentIndex == 4,
                onTap: () {
                  Navigator.pop(context);
                  selectSection(4);
                },
              ),
              _drawerItem(
                context,
                icon: Icons.playlist_play_rounded,
                label: l10n.t('playlists'),
                selected: currentIndex == 5,
                onTap: () {
                  Navigator.pop(context);
                  selectSection(5);
                },
              ),
              _drawerItem(
                context,
                icon: Icons.new_releases_rounded,
                label: l10n.t('recently_added'),
                selected: currentIndex == 6,
                onTap: () {
                  Navigator.pop(context);
                  selectSection(6);
                },
              ),
              const Divider(height: 24),
              _drawerItem(
                context,
                icon: Icons.settings_rounded,
                label: l10n.t('settings'),
                selected: currentIndex == 7,
                onTap: () {
                  Navigator.pop(context);
                  selectSection(7);
                },
              ),
            ],
          ),
        ),
      ),
      body: IndexedStack(
        index: currentIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: navBarIndex,
        height: 64,
        onDestinationSelected: (idx) {
          switch (idx) {
            case 0:
              selectSection(0);
              break;
            case 1:
              selectSection(1);
              break;
            case 2:
              selectSection(2);
              break;
            case 3:
              selectSection(currentIndex == 4 ? 5 : 4);
              break;
            case 4:
              selectSection(7);
              break;
          }
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: l10n.t('home'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.video_library_outlined),
            selectedIcon: const Icon(Icons.video_library_rounded),
            label: l10n.t('all_videos'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.folder_outlined),
            selectedIcon: const Icon(Icons.folder_rounded),
            label: l10n.t('folders'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.favorite_outline_rounded),
            selectedIcon: const Icon(Icons.favorite_rounded),
            label: l10n.t('favorites'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings_rounded),
            label: l10n.t('settings'),
          ),
        ],
      ),
    );
  }

  Widget _drawerItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        selected: selected,
        selectedTileColor: MovixColors.accentCrimson.withValues(alpha: 0.16),
        leading: Icon(
          icon,
          color: selected
              ? MovixColors.accentCrimson
              : MovixColors.textSecondary,
        ),
        title: Text(
          label,
          style: TextStyle(
            color: selected ? MovixColors.textPrimary : MovixColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}
