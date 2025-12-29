import 'dart:async';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import '../services/camera_service.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';

/// Screen for recording a 1-second video
class RecordScreen extends StatefulWidget {
  final StorageService storageService;
  final NotificationService notificationService;

  const RecordScreen({
    super.key,
    required this.storageService,
    required this.notificationService,
  });

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen>
    with TickerProviderStateMixin {
  final CameraService _cameraService = CameraService();
  bool _isInitializing = true;
  bool _isRecording = false;
  bool _isCompleted = false;
  String? _errorMessage;

  late AnimationController _countdownController;
  late AnimationController _pulseController;
  int _countdown = 3;
  bool _showCountdown = false;

  @override
  void initState() {
    super.initState();
    _countdownController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);

    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    await _cameraService.init();
    final success = await _cameraService.initializeCamera();

    if (mounted) {
      if (success) {
        setState(() => _isInitializing = false);
      } else {
        setState(() {
          _isInitializing = false;
          _errorMessage = 'Failed to initialize camera';
        });
      }
    }
  }

  Future<void> _startCountdownAndRecord() async {
    if (_isRecording || _isCompleted) return;

    setState(() => _showCountdown = true);

    // 3-2-1 countdown
    for (int i = 3; i > 0; i--) {
      if (!mounted) return;
      setState(() => _countdown = i);

      _countdownController.reset();
      _countdownController.forward();
      await Future.delayed(const Duration(seconds: 1));
    }

    if (!mounted) return;
    setState(() {
      _showCountdown = false;
      _isRecording = true;
    });

    // Get the output path
    final outputPath = await widget.storageService.getNewVideoPath();

    // Record for 1 second
    final result = await _cameraService.recordOneSecond(outputPath);

    if (!mounted) return;

    if (result != null) {
      // Success!
      setState(() {
        _isRecording = false;
        _isCompleted = true;
      });

      // Reschedule notification for tomorrow
      await widget.notificationService.rescheduleAfterRecording();

      // Show success for a moment then go back
      await Future.delayed(const Duration(seconds: 1));
      if (mounted) {
        Navigator.pop(context, true);
      }
    } else {
      setState(() {
        _isRecording = false;
        _errorMessage = 'Failed to record video';
      });
    }
  }

  Future<void> _switchCamera() async {
    if (_isRecording) return;

    setState(() => _isInitializing = true);
    await _cameraService.switchCamera();
    setState(() => _isInitializing = false);
  }

  @override
  void dispose() {
    _countdownController.dispose();
    _pulseController.dispose();
    _cameraService.disposeCamera();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera preview
          if (!_isInitializing && _cameraService.isInitialized)
            CameraPreview(_cameraService.controller!)
          else if (_isInitializing)
            const Center(
              child: CircularProgressIndicator(color: Color(0xFF6C63FF)),
            )
          else if (_errorMessage != null)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.red, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    _errorMessage!,
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _initializeCamera,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),

          // Recording indicator
          if (_isRecording)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.red, width: 4),
                ),
              ),
            ),

          // Countdown overlay
          if (_showCountdown)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: Center(
                child: AnimatedBuilder(
                  animation: _countdownController,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: 1.0 + (_countdownController.value * 0.3),
                      child: Opacity(
                        opacity: 1.0 - (_countdownController.value * 0.5),
                        child: Text(
                          '$_countdown',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 120,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

          // Recording indicator text
          if (_isRecording)
            Positioned(
              top: 60,
              left: 0,
              right: 0,
              child: AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Opacity(
                    opacity: 0.5 + (_pulseController.value * 0.5),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'RECORDING',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

          // Success overlay
          if (_isCompleted)
            Container(
              color: Colors.black.withOpacity(0.7),
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Color(0xFF4CAF50),
                      size: 80,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Moment Captured!',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Controls overlay
          if (!_showCountdown &&
              !_isRecording &&
              !_isCompleted &&
              !_isInitializing)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.transparent, Colors.black.withOpacity(0.8)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Tap to capture your moment',
                        style: TextStyle(color: Colors.white70, fontSize: 16),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          // Close button
                          IconButton(
                            onPressed: () => Navigator.pop(context, false),
                            icon: const Icon(
                              Icons.close,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                          // Record button
                          GestureDetector(
                            onTap: _startCountdownAndRecord,
                            child: Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 4,
                                ),
                              ),
                              child: Container(
                                margin: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: Color(0xFF6C63FF),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                          // Switch camera button
                          IconButton(
                            onPressed: _switchCamera,
                            icon: const Icon(
                              Icons.flip_camera_ios,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Top safe area with back button
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    if (!_isRecording && !_isCompleted)
                      IconButton(
                        onPressed: () => Navigator.pop(context, false),
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
