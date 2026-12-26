import '../../core/platform/movix_native_bridge.dart';
import '../../domain/entities/video_folder.dart';
import '../../domain/entities/video_item.dart';
import '../../domain/repositories/video_library_repository.dart';

class VideoLibraryRepositoryImpl implements VideoLibraryRepository {
  final Map<String, String?> _thumbnailCache = {};

  @override
  Future<bool> hasPermission() => MovixNativeBridge.hasStoragePermission();

  @override
  Future<bool> requestPermission() =>
      MovixNativeBridge.requestStoragePermission();

  @override
  Future<List<VideoItem>> getAllVideos() async {
    final videos = await MovixNativeBridge.scanLocalVideos();
    videos.sort((a, b) => b.dateAdded.compareTo(a.dateAdded));
    return videos;
  }

  @override
  List<VideoFolder> groupByFolders(List<VideoItem> videos) {
    final Map<String, List<VideoItem>> grouped = {};
    final Map<String, String> names = {};

    for (final video in videos) {
      final key = video.folderPath.isNotEmpty ? video.folderPath : video.folderName;
      grouped.putIfAbsent(key, () => []).add(video);
      names[key] = video.folderName;
    }

    final folders = grouped.entries
        .map(
          (e) => VideoFolder(
            name: names[e.key] ?? e.key,
            path: e.key,
            videos: e.value,
          ),
        )
        .toList();

    folders.sort((a, b) => b.videoCount.compareTo(a.videoCount));
    return folders;
  }

  @override
  Future<String?> loadThumbnail(String videoPath) async {
    if (_thumbnailCache.containsKey(videoPath)) {
      return _thumbnailCache[videoPath];
    }
    final thumb = await MovixNativeBridge.getVideoThumbnail(videoPath);
    _thumbnailCache[videoPath] = thumb;
    return thumb;
  }
}
