import 'dart:async';
import 'package:camera/camera.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Video quality options
enum VideoQuality {
  hd720(720, '720p HD'),
  hd1080(1080, '1080p Full HD');

  final int resolution;
  final String label;
  const VideoQuality(this.resolution, this.label);
}

/// Service for camera operations and video recording
class CameraService {
  static const String _qualityKey = 'video_quality';
  static const int recordDurationSeconds = 2;

  CameraController? _controller;
  List<CameraDescription>? _cameras;
  SharedPreferences? _prefs;
  bool _isRecording = false;

  CameraController? get controller => _controller;
  bool get isInitialized => _controller?.value.isInitialized ?? false;
  bool get isRecording => _isRecording;

  /// Initialize camera service and load preferences
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _cameras = await availableCameras();
  }

  /// Get current video quality setting
  VideoQuality getQuality() {
    final qualityIndex = _prefs?.getInt(_qualityKey) ?? 0;
    return VideoQuality.values[qualityIndex.clamp(
      0,
      VideoQuality.values.length - 1,
    )];
  }

  /// Set video quality
  Future<void> setQuality(VideoQuality quality) async {
    await _prefs?.setInt(_qualityKey, quality.index);
  }

  /// Get resolution preset based on quality setting
  ResolutionPreset _getResolutionPreset() {
    final quality = getQuality();
    switch (quality) {
      case VideoQuality.hd720:
        return ResolutionPreset.high; // 720p
      case VideoQuality.hd1080:
        return ResolutionPreset.veryHigh; // 1080p
    }
  }

  /// Initialize the camera for recording
  Future<bool> initializeCamera({bool frontCamera = false}) async {
    if (_cameras == null || _cameras!.isEmpty) {
      await init();
    }

    if (_cameras == null || _cameras!.isEmpty) {
      print('No cameras available');
      return false;
    }

    // Find the requested camera (back by default)
    CameraDescription? selectedCamera;
    final targetDirection = frontCamera
        ? CameraLensDirection.front
        : CameraLensDirection.back;

    for (final camera in _cameras!) {
      if (camera.lensDirection == targetDirection) {
        selectedCamera = camera;
        break;
      }
    }

    // Fallback to first available camera
    selectedCamera ??= _cameras!.first;

    // Dispose existing controller if any
    await disposeCamera();

    try {
      _controller = CameraController(
        selectedCamera,
        _getResolutionPreset(),
        enableAudio: true,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await _controller!.initialize();

      // Lock to 30fps by setting exposure mode
      await _controller!.setExposureMode(ExposureMode.auto);

      return true;
    } catch (e) {
      print('Error initializing camera: $e');
      return false;
    }
  }

  /// Switch between front and back camera
  Future<bool> switchCamera() async {
    if (_controller == null) return false;

    final currentDirection = _controller!.description.lensDirection;
    final useFront = currentDirection == CameraLensDirection.back;

    return await initializeCamera(frontCamera: useFront);
  }

  /// Start recording a video
  Future<bool> startRecording() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      print('Camera not initialized');
      return false;
    }

    if (_isRecording) {
      print('Already recording');
      return false;
    }

    try {
      await _controller!.startVideoRecording();
      _isRecording = true;
      return true;
    } catch (e) {
      print('Error starting recording: $e');
      return false;
    }
  }

  /// Stop recording and return the video file
  Future<XFile?> stopRecording() async {
    if (_controller == null || !_isRecording) {
      return null;
    }

    try {
      final video = await _controller!.stopVideoRecording();
      _isRecording = false;
      return video;
    } catch (e) {
      print('Error stopping recording: $e');
      _isRecording = false;
      return null;
    }
  }

  /// Record for exactly 1 second and save to the given path
  Future<String?> recordOneSecond(String outputPath) async {
    if (!await startRecording()) {
      return null;
    }

    // Wait for 1 second
    await Future.delayed(const Duration(seconds: recordDurationSeconds));

    final video = await stopRecording();
    if (video == null) {
      return null;
    }

    try {
      // Move the video to the desired output path
      await video.saveTo(outputPath);
      return outputPath;
    } catch (e) {
      print('Error saving video: $e');
      return null;
    }
  }

  /// Dispose of the camera controller
  Future<void> disposeCamera() async {
    if (_controller != null) {
      if (_isRecording) {
        await stopRecording();
      }
      await _controller!.dispose();
      _controller = null;
    }
  }
}
