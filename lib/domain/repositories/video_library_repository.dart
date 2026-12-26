import '../entities/video_folder.dart';
import '../entities/video_item.dart';

abstract class VideoLibraryRepository {
  Future<bool> hasPermission();
  Future<bool> requestPermission();
  Future<List<VideoItem>> getAllVideos();
  List<VideoFolder> groupByFolders(List<VideoItem> videos);
  Future<String?> loadThumbnail(String videoPath);
}
