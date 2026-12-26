class MovixFormatters {
  MovixFormatters._();

  static String formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds;
    if (totalSeconds < 0) return '00:00';
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$mm:$ss';
    }
    return '$mm:$ss';
  }

  static String formatDurationMs(int milliseconds) {
    return formatDuration(Duration(milliseconds: milliseconds));
  }

  static String formatFileSize(int bytes) {
    if (bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    double size = bytes.toDouble();
    int unitIndex = 0;
    while (size >= 1024 && unitIndex < units.length - 1) {
      size /= 1024;
      unitIndex++;
    }
    return '${size.toStringAsFixed(unitIndex >= 2 ? 1 : 0)} ${units[unitIndex]}';
  }

  static String resolutionBadge(int width, int height) {
    final maxDim = width > height ? width : height;
    final minDim = width < height ? width : height;
    if (maxDim >= 3840 || minDim >= 2160) return '4K';
    if (maxDim >= 2560 || minDim >= 1440) return '2K';
    if (maxDim >= 1920 || minDim >= 1080) return '1080p';
    if (maxDim >= 1280 || minDim >= 720) return '720p';
    if (maxDim >= 854 || minDim >= 480) return '480p';
    if (maxDim > 0) return 'SD';
    return '';
  }

  static String formatResolution(int width, int height) {
    if (width <= 0 || height <= 0) return '—';
    return '${width}x$height';
  }

  static String formatRelativeDate(DateTime date, {required bool isArabic}) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return isArabic ? 'الآن' : 'Just now';
    if (diff.inHours < 1) {
      return isArabic ? 'منذ ${diff.inMinutes} د' : '${diff.inMinutes}m ago';
    }
    if (diff.inDays < 1) {
      return isArabic ? 'منذ ${diff.inHours} س' : '${diff.inHours}h ago';
    }
    if (diff.inDays < 7) {
      return isArabic ? 'منذ ${diff.inDays} أيام' : '${diff.inDays}d ago';
    }
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}
