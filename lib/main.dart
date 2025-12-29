import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'services/storage_service.dart';
import 'services/notification_service.dart';
import 'screens/home_screen.dart';
import 'screens/record_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait mode
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0D0D0D),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const OneSecApp());
}

class OneSecApp extends StatefulWidget {
  const OneSecApp({super.key});

  @override
  State<OneSecApp> createState() => _OneSecAppState();
}

class _OneSecAppState extends State<OneSecApp> {
  final StorageService _storageService = StorageService();
  final NotificationService _notificationService = NotificationService();

  bool _isInitialized = false;
  bool _permissionsGranted = false;
  bool _shouldOpenRecordScreen = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    // Initialize services
    await _storageService.init();
    await _notificationService.init();

    // Set up notification tap handler
    _notificationService.onNotificationTapped = () {
      setState(() => _shouldOpenRecordScreen = true);
    };

    // Request permissions
    final permissionsGranted = await _requestPermissions();

    // Schedule initial notification if not already scheduled
    if (permissionsGranted) {
      final scheduled = _notificationService.getScheduledTime();
      if (scheduled == null) {
        await _notificationService.scheduleNextNotification();
      }
    }

    if (mounted) {
      setState(() {
        _isInitialized = true;
        _permissionsGranted = permissionsGranted;
      });
    }
  }

  Future<bool> _requestPermissions() async {
    // Request camera permission
    var cameraStatus = await Permission.camera.status;
    if (!cameraStatus.isGranted) {
      cameraStatus = await Permission.camera.request();
    }

    // Request microphone permission
    var micStatus = await Permission.microphone.status;
    if (!micStatus.isGranted) {
      micStatus = await Permission.microphone.request();
    }

    // Request notification permission (Android 13+)
    var notificationStatus = await Permission.notification.status;
    if (!notificationStatus.isGranted) {
      notificationStatus = await Permission.notification.request();
    }

    // Request storage permissions based on Android version
    if (await Permission.videos.status.isDenied) {
      // Android 13+ uses granular media permissions
      await Permission.videos.request();
    }

    // Also request storage for older Android versions
    if (await Permission.storage.status.isDenied) {
      await Permission.storage.request();
    }

    // Request exact alarm permission for precise notifications
    if (await Permission.scheduleExactAlarm.status.isDenied) {
      await Permission.scheduleExactAlarm.request();
    }

    return cameraStatus.isGranted && micStatus.isGranted;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OneSec',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF6C63FF),
          secondary: Color(0xFF9C88FF),
          surface: Color(0xFF1A1A1A),
        ),
        scaffoldBackgroundColor: const Color(0xFF0D0D0D),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        fontFamily: 'Roboto',
      ),
      home: _buildHome(),
    );
  }

  Widget _buildHome() {
    if (!_isInitialized) {
      return const Scaffold(
        backgroundColor: Color(0xFF0D0D0D),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.videocam, size: 64, color: Color(0xFF6C63FF)),
              SizedBox(height: 24),
              Text(
                'OneSec',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 16),
              CircularProgressIndicator(color: Color(0xFF6C63FF)),
            ],
          ),
        ),
      );
    }

    if (!_permissionsGranted) {
      return Scaffold(
        backgroundColor: const Color(0xFF0D0D0D),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.camera_alt,
                  size: 64,
                  color: Color(0xFF6C63FF),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Permissions Required',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'OneSec needs camera and microphone access to record your daily moments.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: () async {
                    final granted = await _requestPermissions();
                    if (granted) {
                      setState(() => _permissionsGranted = true);
                    } else {
                      // Open app settings if permissions are permanently denied
                      await openAppSettings();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C63FF),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Grant Permissions',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Check if we should open record screen (from notification tap)
    if (_shouldOpenRecordScreen) {
      _shouldOpenRecordScreen = false;
      // Use a post-frame callback to navigate after build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => RecordScreen(
              storageService: _storageService,
              notificationService: _notificationService,
            ),
          ),
        );
      });
    }

    return HomeScreen(
      storageService: _storageService,
      notificationService: _notificationService,
    );
  }
}
