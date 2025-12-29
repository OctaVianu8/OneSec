import 'package:intl/intl.dart';

/// Utility functions for time formatting
class TimeUtils {
  /// Format time for display (e.g., "2:30 PM")
  static String formatTime(DateTime dateTime) {
    return DateFormat.jm().format(dateTime);
  }

  /// Format date for display (e.g., "Dec 28, 2025")
  static String formatDate(DateTime dateTime) {
    return DateFormat.yMMMd().format(dateTime);
  }

  /// Format date and time for display (e.g., "Dec 28, 2025 at 2:30 PM")
  static String formatDateTime(DateTime dateTime) {
    return '${formatDate(dateTime)} at ${formatTime(dateTime)}';
  }

  /// Get relative time description (e.g., "Today", "Yesterday", "2 days ago")
  static String getRelativeDay(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dateTime.year, dateTime.month, dateTime.day);

    final difference = today.difference(date).inDays;

    if (difference == 0) return 'Today';
    if (difference == 1) return 'Yesterday';
    if (difference < 7) return '$difference days ago';
    if (difference < 30) return '${difference ~/ 7} weeks ago';
    if (difference < 365) return '${difference ~/ 30} months ago';
    return '${difference ~/ 365} years ago';
  }

  /// Format for video filename (e.g., "20251228_143052")
  static String formatForFilename(DateTime dateTime) {
    final date =
        '${dateTime.year}${dateTime.month.toString().padLeft(2, '0')}${dateTime.day.toString().padLeft(2, '0')}';
    final time =
        '${dateTime.hour.toString().padLeft(2, '0')}${dateTime.minute.toString().padLeft(2, '0')}${dateTime.second.toString().padLeft(2, '0')}';
    return '${date}_$time';
  }

  /// Format duration (e.g., "1 second", "5 minutes")
  static String formatDuration(Duration duration) {
    if (duration.inSeconds < 60) {
      return '${duration.inSeconds} second${duration.inSeconds == 1 ? '' : 's'}';
    }
    if (duration.inMinutes < 60) {
      return '${duration.inMinutes} minute${duration.inMinutes == 1 ? '' : 's'}';
    }
    return '${duration.inHours} hour${duration.inHours == 1 ? '' : 's'}';
  }

  /// Get day of week name
  static String getDayOfWeek(DateTime dateTime) {
    return DateFormat.EEEE().format(dateTime);
  }

  /// Check if two dates are the same day
  static bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
