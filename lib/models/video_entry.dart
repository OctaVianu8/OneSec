/// Video entry model representing a recorded video
class VideoEntry {
  final String filePath;
  final DateTime recordedAt;
  final String? thumbnailPath;

  VideoEntry({
    required this.filePath,
    required this.recordedAt,
    this.thumbnailPath,
  });

  /// Get filename from path
  String get fileName => filePath.split('/').last;

  /// Create VideoEntry from a file path with timestamp in filename
  /// Expected format: onesec_YYYYMMDD_HHmmss.mp4
  static VideoEntry? fromFilePath(String filePath) {
    final fileName = filePath.split('/').last;
    final regex = RegExp(r'onesec_(\d{8})_(\d{6})\.mp4');
    final match = regex.firstMatch(fileName);

    if (match == null) return null;

    try {
      final dateStr = match.group(1)!;
      final timeStr = match.group(2)!;

      final year = int.parse(dateStr.substring(0, 4));
      final month = int.parse(dateStr.substring(4, 6));
      final day = int.parse(dateStr.substring(6, 8));
      final hour = int.parse(timeStr.substring(0, 2));
      final minute = int.parse(timeStr.substring(2, 4));
      final second = int.parse(timeStr.substring(4, 6));

      return VideoEntry(
        filePath: filePath,
        recordedAt: DateTime(year, month, day, hour, minute, second),
      );
    } catch (e) {
      return null;
    }
  }

  /// Generate filename for a new recording
  static String generateFileName(DateTime dateTime) {
    final date =
        '${dateTime.year}${dateTime.month.toString().padLeft(2, '0')}${dateTime.day.toString().padLeft(2, '0')}';
    final time =
        '${dateTime.hour.toString().padLeft(2, '0')}${dateTime.minute.toString().padLeft(2, '0')}${dateTime.second.toString().padLeft(2, '0')}';
    return 'onesec_${date}_$time.mp4';
  }
}
