import 'video_item.dart';

class VideoFolder {
  final String name;
  final String path;
  final List<VideoItem> videos;

  const VideoFolder({
    required this.name,
    required this.path,
    required this.videos,
  });

  int get videoCount => videos.length;

  int get totalSizeBytes =>
      videos.fold<int>(0, (sum, item) => sum + item.sizeBytes);

  int get totalDurationMs =>
      videos.fold<int>(0, (sum, item) => sum + item.durationMs);

  String? get coverThumbnail =>
      videos.isNotEmpty ? videos.first.thumbnailPath : null;
}

class MovixPlaylist {
  final int id;
  final String name;
  final DateTime createdAt;
  final List<String> videoPaths;

  const MovixPlaylist({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.videoPaths,
  });

  MovixPlaylist copyWith({
    int? id,
    String? name,
    DateTime? createdAt,
    List<String>? videoPaths,
  }) {
    return MovixPlaylist(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      videoPaths: videoPaths ?? this.videoPaths,
    );
  }
}

class PlaybackProgress {
  final String videoPath;
  final int positionMs;
  final int durationMs;
  final DateTime lastWatchedAt;

  const PlaybackProgress({
    required this.videoPath,
    required this.positionMs,
    required this.durationMs,
    required this.lastWatchedAt,
  });

  double get progressRatio {
    if (durationMs <= 0) return 0;
    return (positionMs / durationMs).clamp(0.0, 1.0);
  }

  int get remainingMs => (durationMs - positionMs).clamp(0, durationMs);
}
