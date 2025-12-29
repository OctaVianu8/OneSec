import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/video_entry.dart';

/// Service for managing video storage
class StorageService {
  static const String _storagePathKey = 'storage_path';
  static const String _defaultFolderName = 'OneSecADay';

  SharedPreferences? _prefs;

  /// Initialize the storage service
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// Get the default DCIM path
  Future<String> get _defaultPath async {
    // On Android, DCIM is typically at /storage/emulated/0/DCIM
    final externalDir = await getExternalStorageDirectory();
    if (externalDir != null) {
      // Navigate up to get to the root external storage
      final rootPath = externalDir.path.split('Android')[0];
      return '$rootPath/DCIM/$_defaultFolderName';
    }
    // Fallback to app directory
    final appDir = await getApplicationDocumentsDirectory();
    return '${appDir.path}/$_defaultFolderName';
  }

  /// Get the current storage path
  Future<String> getStoragePath() async {
    final customPath = _prefs?.getString(_storagePathKey);
    if (customPath != null && customPath.isNotEmpty) {
      return customPath;
    }
    return await _defaultPath;
  }

  /// Set a custom storage path
  Future<void> setStoragePath(String path) async {
    await _prefs?.setString(_storagePathKey, path);
  }

  /// Reset to default storage path
  Future<void> resetStoragePath() async {
    await _prefs?.remove(_storagePathKey);
  }

  /// Ensure the storage directory exists
  Future<Directory> ensureStorageDirectory() async {
    final path = await getStoragePath();
    final directory = Directory(path);
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  /// Get the full path for a new video file
  Future<String> getNewVideoPath() async {
    final directory = await ensureStorageDirectory();
    final fileName = VideoEntry.generateFileName(DateTime.now());
    return '${directory.path}/$fileName';
  }

  /// Get all recorded videos sorted by date (newest first)
  Future<List<VideoEntry>> getAllVideos() async {
    try {
      final path = await getStoragePath();
      final directory = Directory(path);

      if (!await directory.exists()) {
        return [];
      }

      final List<VideoEntry> videos = [];

      await for (final entity in directory.list()) {
        if (entity is File && entity.path.endsWith('.mp4')) {
          final entry = VideoEntry.fromFilePath(entity.path);
          if (entry != null) {
            videos.add(entry);
          }
        }
      }

      // Sort by date, newest first
      videos.sort((a, b) => b.recordedAt.compareTo(a.recordedAt));

      return videos;
    } catch (e) {
      print('Error loading videos: $e');
      return [];
    }
  }

  /// Delete a video file
  Future<bool> deleteVideo(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      print('Error deleting video: $e');
      return false;
    }
  }

  /// Check if a video was already recorded today
  Future<bool> hasRecordedToday() async {
    final videos = await getAllVideos();
    final today = DateTime.now();

    return videos.any(
      (video) =>
          video.recordedAt.year == today.year &&
          video.recordedAt.month == today.month &&
          video.recordedAt.day == today.day,
    );
  }

  /// Get the total count of videos
  Future<int> getVideoCount() async {
    final videos = await getAllVideos();
    return videos.length;
  }

  /// Get total storage used by videos (in bytes)
  Future<int> getStorageUsed() async {
    try {
      final path = await getStoragePath();
      final directory = Directory(path);

      if (!await directory.exists()) {
        return 0;
      }

      int totalSize = 0;
      await for (final entity in directory.list()) {
        if (entity is File && entity.path.endsWith('.mp4')) {
          totalSize += await entity.length();
        }
      }

      return totalSize;
    } catch (e) {
      return 0;
    }
  }

  /// Format bytes to human readable string
  String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
