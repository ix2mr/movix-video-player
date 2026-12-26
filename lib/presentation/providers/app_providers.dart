import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/database/movix_database.dart';
import '../../data/repositories/video_library_repository_impl.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/entities/video_folder.dart';
import '../../domain/entities/video_item.dart';
import '../../domain/repositories/video_library_repository.dart';

final videoLibraryRepositoryProvider = Provider<VideoLibraryRepository>((ref) {
  return VideoLibraryRepositoryImpl();
});

final databaseProvider = Provider<MovixDatabase>((ref) {
  return MovixDatabase.instance;
});

// --- App Settings ---
class SettingsNotifier extends StateNotifier<AppSettings> {
  final MovixDatabase _db;

  SettingsNotifier(this._db) : super(const AppSettings()) {
    load();
  }

  Future<void> load() async {
    try {
      state = await _db.loadSettings();
    } catch (_) {}
  }

  Future<void> update(AppSettings Function(AppSettings) updater) async {
    state = updater(state);
    try {
      await _db.saveAllSettings(state);
    } catch (_) {}
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  return SettingsNotifier(ref.watch(databaseProvider));
});

// --- Library State ---
class LibraryState {
  final bool isLoading;
  final bool hasPermission;
  final List<VideoItem> videos;
  final List<VideoFolder> folders;
  final String searchQuery;
  final VideoSortOption sortOption;
  final String qualityFilter; // all, 4k, hd, 720

  const LibraryState({
    this.isLoading = true,
    this.hasPermission = false,
    this.videos = const [],
    this.folders = const [],
    this.searchQuery = '',
    this.sortOption = VideoSortOption.dateDesc,
    this.qualityFilter = 'all',
  });

  LibraryState copyWith({
    bool? isLoading,
    bool? hasPermission,
    List<VideoItem>? videos,
    List<VideoFolder>? folders,
    String? searchQuery,
    VideoSortOption? sortOption,
    String? qualityFilter,
  }) {
    return LibraryState(
      isLoading: isLoading ?? this.isLoading,
      hasPermission: hasPermission ?? this.hasPermission,
      videos: videos ?? this.videos,
      folders: folders ?? this.folders,
      searchQuery: searchQuery ?? this.searchQuery,
      sortOption: sortOption ?? this.sortOption,
      qualityFilter: qualityFilter ?? this.qualityFilter,
    );
  }

  List<VideoItem> get filteredAndSortedVideos {
    Iterable<VideoItem> list = videos;

    if (searchQuery.trim().isNotEmpty) {
      final q = searchQuery.toLowerCase();
      list = list.where(
        (v) =>
            v.title.toLowerCase().contains(q) ||
            v.folderName.toLowerCase().contains(q),
      );
    }

    switch (qualityFilter) {
      case '4k':
        list = list.where((v) => v.width >= 3840 || v.height >= 2160);
        break;
      case 'hd':
        list = list.where((v) => v.width >= 1920 || v.height >= 1080);
        break;
      case '720':
        list = list.where(
          (v) =>
              (v.width >= 1280 || v.height >= 720) &&
              v.width < 1920 &&
              v.height < 1080,
        );
        break;
      default:
        break;
    }

    final result = list.toList();
    switch (sortOption) {
      case VideoSortOption.dateDesc:
        result.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
        break;
      case VideoSortOption.nameAsc:
        result.sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
        break;
      case VideoSortOption.durationDesc:
        result.sort((a, b) => b.durationMs.compareTo(a.durationMs));
        break;
      case VideoSortOption.sizeDesc:
        result.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
        break;
      case VideoSortOption.qualityDesc:
        result.sort((a, b) => b.qualityScore.compareTo(a.qualityScore));
        break;
    }
    return result;
  }
}

class LibraryNotifier extends StateNotifier<LibraryState> {
  final VideoLibraryRepository _repo;

  LibraryNotifier(this._repo) : super(const LibraryState()) {
    init();
  }

  Future<void> init() async {
    state = state.copyWith(isLoading: true);
    final granted = await _repo.hasPermission();
    if (!granted) {
      state = state.copyWith(isLoading: false, hasPermission: false);
      return;
    }
    await refresh();
  }

  Future<void> requestPermissionAndScan() async {
    state = state.copyWith(isLoading: true);
    final granted = await _repo.requestPermission();
    if (!granted) {
      state = state.copyWith(isLoading: false, hasPermission: false);
      return;
    }
    await refresh();
  }

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true, hasPermission: true);
    final videos = await _repo.getAllVideos();
    final folders = _repo.groupByFolders(videos);
    state = state.copyWith(
      isLoading: false,
      hasPermission: true,
      videos: videos,
      folders: folders,
    );
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setSortOption(VideoSortOption option) {
    state = state.copyWith(sortOption: option);
  }

  void setQualityFilter(String filter) {
    state = state.copyWith(qualityFilter: filter);
  }
}

final libraryProvider =
    StateNotifierProvider<LibraryNotifier, LibraryState>((ref) {
  return LibraryNotifier(ref.watch(videoLibraryRepositoryProvider));
});

// --- User Data (History, Favorites, Watch Later, Playlists) ---
class UserDataState {
  final Map<String, PlaybackProgress> progressMap;
  final Set<String> favorites;
  final Set<String> watchLater;
  final List<MovixPlaylist> playlists;
  final List<Map<String, dynamic>> recentStreams;

  const UserDataState({
    this.progressMap = const {},
    this.favorites = const {},
    this.watchLater = const {},
    this.playlists = const [],
    this.recentStreams = const [],
  });

  UserDataState copyWith({
    Map<String, PlaybackProgress>? progressMap,
    Set<String>? favorites,
    Set<String>? watchLater,
    List<MovixPlaylist>? playlists,
    List<Map<String, dynamic>>? recentStreams,
  }) {
    return UserDataState(
      progressMap: progressMap ?? this.progressMap,
      favorites: favorites ?? this.favorites,
      watchLater: watchLater ?? this.watchLater,
      playlists: playlists ?? this.playlists,
      recentStreams: recentStreams ?? this.recentStreams,
    );
  }
}

class UserDataNotifier extends StateNotifier<UserDataState> {
  final MovixDatabase _db;

  UserDataNotifier(this._db) : super(const UserDataState()) {
    loadAll();
  }

  Future<void> loadAll() async {
    try {
      final progress = await _db.getAllProgress();
      final favs = await _db.getFavorites();
      final later = await _db.getWatchLater();
      final playlists = await _db.getPlaylists();
      final streams = await _db.getNetworkStreams();
      state = UserDataState(
        progressMap: progress,
        favorites: favs,
        watchLater: later,
        playlists: playlists,
        recentStreams: streams,
      );
    } catch (_) {}
  }

  Future<void> saveProgress({
    required String videoPath,
    required int positionMs,
    required int durationMs,
  }) async {
    if (durationMs <= 0) return;
    await _db.saveProgress(
      videoPath: videoPath,
      positionMs: positionMs,
      durationMs: durationMs,
    );
    final updated = Map<String, PlaybackProgress>.from(state.progressMap);
    updated[videoPath] = PlaybackProgress(
      videoPath: videoPath,
      positionMs: positionMs,
      durationMs: durationMs,
      lastWatchedAt: DateTime.now(),
    );
    state = state.copyWith(progressMap: updated);
  }

  Future<void> removeProgress(String videoPath) async {
    await _db.removeProgress(videoPath);
    final updated = Map<String, PlaybackProgress>.from(state.progressMap)
      ..remove(videoPath);
    state = state.copyWith(progressMap: updated);
  }

  Future<void> clearHistory() async {
    await _db.clearHistory();
    state = state.copyWith(progressMap: {});
  }

  Future<bool> toggleFavorite(String videoPath) async {
    final added = await _db.toggleFavorite(videoPath);
    final updated = Set<String>.from(state.favorites);
    if (added) {
      updated.add(videoPath);
    } else {
      updated.remove(videoPath);
    }
    state = state.copyWith(favorites: updated);
    return added;
  }

  Future<bool> toggleWatchLater(String videoPath) async {
    final added = await _db.toggleWatchLater(videoPath);
    final updated = Set<String>.from(state.watchLater);
    if (added) {
      updated.add(videoPath);
    } else {
      updated.remove(videoPath);
    }
    state = state.copyWith(watchLater: updated);
    return added;
  }

  Future<int> createPlaylist(String name) async {
    final id = await _db.createPlaylist(name);
    final playlists = await _db.getPlaylists();
    state = state.copyWith(playlists: playlists);
    return id;
  }

  Future<void> renamePlaylist(int id, String newName) async {
    await _db.renamePlaylist(id, newName);
    final playlists = await _db.getPlaylists();
    state = state.copyWith(playlists: playlists);
  }

  Future<void> deletePlaylist(int id) async {
    await _db.deletePlaylist(id);
    final playlists = await _db.getPlaylists();
    state = state.copyWith(playlists: playlists);
  }

  Future<void> addVideoToPlaylist(int playlistId, String videoPath) async {
    await _db.addVideoToPlaylist(playlistId, videoPath);
    final playlists = await _db.getPlaylists();
    state = state.copyWith(playlists: playlists);
  }

  Future<void> removeVideoFromPlaylist(int playlistId, String videoPath) async {
    await _db.removeVideoFromPlaylist(playlistId, videoPath);
    final playlists = await _db.getPlaylists();
    state = state.copyWith(playlists: playlists);
  }

  Future<void> saveNetworkStream(String url, String title) async {
    await _db.saveNetworkStream(url, title);
    final streams = await _db.getNetworkStreams();
    state = state.copyWith(recentStreams: streams);
  }

  Future<void> deleteNetworkStream(String url) async {
    await _db.deleteNetworkStream(url);
    final streams = await _db.getNetworkStreams();
    state = state.copyWith(recentStreams: streams);
  }
}

final userDataProvider =
    StateNotifierProvider<UserDataNotifier, UserDataState>((ref) {
  return UserDataNotifier(ref.watch(databaseProvider));
});

// Thumbnail FutureProvider (cached in repository)
final videoThumbnailProvider =
    FutureProvider.family<String?, String>((ref, videoPath) async {
  return ref.watch(videoLibraryRepositoryProvider).loadThumbnail(videoPath);
});

// Active bottom-level navigation tab index (0..7 for all 8 sections)
final currentSectionIndexProvider = StateProvider<int>((ref) => 0);
