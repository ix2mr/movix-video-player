class VideoItem {
  final String id;
  final String path;
  final String title;
  final String folderName;
  final String folderPath;
  final int durationMs;
  final int sizeBytes;
  final int width;
  final int height;
  final String mimeType;
  final DateTime dateAdded;
  final String? thumbnailPath;
  final bool isNetworkStream;

  const VideoItem({
    required this.id,
    required this.path,
    required this.title,
    required this.folderName,
    required this.folderPath,
    required this.durationMs,
    required this.sizeBytes,
    required this.width,
    required this.height,
    required this.mimeType,
    required this.dateAdded,
    this.thumbnailPath,
    this.isNetworkStream = false,
  });

  Duration get duration => Duration(milliseconds: durationMs);

  int get qualityScore => width * height;

  String get extension {
    final idx = path.lastIndexOf('.');
    if (idx == -1 || idx == path.length - 1) return '';
    return path.substring(idx + 1).toUpperCase();
  }

  VideoItem copyWith({
    String? id,
    String? path,
    String? title,
    String? folderName,
    String? folderPath,
    int? durationMs,
    int? sizeBytes,
    int? width,
    int? height,
    String? mimeType,
    DateTime? dateAdded,
    String? thumbnailPath,
    bool? isNetworkStream,
  }) {
    return VideoItem(
      id: id ?? this.id,
      path: path ?? this.path,
      title: title ?? this.title,
      folderName: folderName ?? this.folderName,
      folderPath: folderPath ?? this.folderPath,
      durationMs: durationMs ?? this.durationMs,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      width: width ?? this.width,
      height: height ?? this.height,
      mimeType: mimeType ?? this.mimeType,
      dateAdded: dateAdded ?? this.dateAdded,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      isNetworkStream: isNetworkStream ?? this.isNetworkStream,
    );
  }

  factory VideoItem.fromNativeMap(Map<dynamic, dynamic> map) {
    final rawPath = (map['path'] ?? '').toString();
    final rawTitle = (map['title'] ?? '').toString();
    final dateAddedSec = (map['dateAdded'] as num?)?.toInt() ?? 0;
    final folderPath = (map['folderPath'] ?? '').toString();
    final folderName = (map['folderName'] ?? 'Internal Storage').toString();

    return VideoItem(
      id: (map['id'] ?? rawPath).toString(),
      path: rawPath,
      title: rawTitle.isNotEmpty ? rawTitle : _extractTitle(rawPath),
      folderName: folderName.isNotEmpty ? folderName : 'Storage',
      folderPath: folderPath,
      durationMs: (map['duration'] as num?)?.toInt() ?? 0,
      sizeBytes: (map['size'] as num?)?.toInt() ?? 0,
      width: (map['width'] as num?)?.toInt() ?? 0,
      height: (map['height'] as num?)?.toInt() ?? 0,
      mimeType: (map['mimeType'] ?? 'video/mp4').toString(),
      dateAdded: dateAddedSec > 0
          ? DateTime.fromMillisecondsSinceEpoch(dateAddedSec * 1000)
          : DateTime.now(),
      thumbnailPath: map['thumbnailPath']?.toString(),
      isNetworkStream: map['isNetworkStream'] == true,
    );
  }

  static String _extractTitle(String path) {
    final normalized = path.replaceAll('\\', '/');
    final name = normalized.split('/').last;
    final dot = name.lastIndexOf('.');
    return dot > 0 ? name.substring(0, dot) : name;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VideoItem && runtimeType == other.runtimeType && path == other.path;

  @override
  int get hashCode => path.hashCode;
}
