import 'package:flutter/material.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../services/camera_service.dart';
import '../utils/time_utils.dart';

/// Settings screen for app configuration
class SettingsScreen extends StatefulWidget {
  final StorageService storageService;
  final NotificationService notificationService;

  const SettingsScreen({
    super.key,
    required this.storageService,
    required this.notificationService,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  VideoQuality _videoQuality = VideoQuality.hd720;
  String _storagePath = '';
  int _videoCount = 0;
  int _storageUsed = 0;
  DateTime? _nextNotification;

  final CameraService _cameraService = CameraService();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    await _cameraService.init();

    final notificationsEnabled = widget.notificationService
        .areNotificationsEnabled();
    final quality = _cameraService.getQuality();
    final storagePath = await widget.storageService.getStoragePath();
    final videoCount = await widget.storageService.getVideoCount();
    final storageUsed = await widget.storageService.getStorageUsed();
    final nextNotification = widget.notificationService.getScheduledTime();

    if (mounted) {
      setState(() {
        _notificationsEnabled = notificationsEnabled;
        _videoQuality = quality;
        _storagePath = storagePath;
        _videoCount = videoCount;
        _storageUsed = storageUsed;
        _nextNotification = nextNotification;
      });
    }
  }

  Future<void> _toggleNotifications(bool value) async {
    await widget.notificationService.setNotificationsEnabled(value);
    setState(() {
      _notificationsEnabled = value;
      if (!value) {
        _nextNotification = null;
      }
    });

    if (value) {
      final nextNotification = widget.notificationService.getScheduledTime();
      setState(() => _nextNotification = nextNotification);
    }
  }

  Future<void> _changeVideoQuality(VideoQuality? quality) async {
    if (quality == null) return;
    await _cameraService.setQuality(quality);
    setState(() => _videoQuality = quality);
  }

  Future<void> _testNotification() async {
    await widget.notificationService.showTestNotification();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test notification sent!'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _refreshNextNotification() async {
    final nextNotification = widget.notificationService.getScheduledTime();
    setState(() => _nextNotification = nextNotification);

    if (mounted) {
      final message = nextNotification != null
          ? 'Next notification: ${TimeUtils.formatDateTime(nextNotification)}'
          : 'No notification scheduled';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 3)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Notifications Section
          _buildSectionHeader('Notifications'),
          _buildCard([
            _buildSwitchTile(
              icon: Icons.notifications_active,
              title: 'Daily Reminders',
              subtitle: 'Get notified once a day to record',
              value: _notificationsEnabled,
              onChanged: _toggleNotifications,
            ),
            // if (_notificationsEnabled && _nextNotification != null)
            //   _buildInfoTile(
            //     icon: Icons.schedule,
            //     title: 'Next Notification',
            //     value: TimeUtils.formatDateTime(_nextNotification!),
            //   ),
            const Divider(color: Colors.white12),
            _buildActionTile(
              icon: Icons.update,
              title: 'Check Next Notification',
              subtitle: 'Refresh to see scheduled time',
              onTap: _refreshNextNotification,
            ),
            const Divider(color: Colors.white12),
            _buildActionTile(
              icon: Icons.send,
              title: 'Test Notification',
              subtitle: 'Send a test notification now',
              onTap: _testNotification,
            ),
          ]),

          const SizedBox(height: 24),

          // Video Settings Section
          _buildSectionHeader('Video Settings'),
          _buildCard([
            _buildDropdownTile(
              icon: Icons.high_quality,
              title: 'Video Quality',
              value: _videoQuality,
              items: VideoQuality.values,
              itemLabel: (q) => q.label,
              onChanged: _changeVideoQuality,
            ),
            _buildInfoTile(
              icon: Icons.speed,
              title: 'Frame Rate',
              value: '30 FPS',
            ),
          ]),

          const SizedBox(height: 24),

          // Storage Section
          _buildSectionHeader('Storage'),
          _buildCard([
            _buildInfoTile(
              icon: Icons.folder,
              title: 'Save Location',
              value: _storagePath,
            ),
            _buildInfoTile(
              icon: Icons.video_library,
              title: 'Total Videos',
              value: '$_videoCount',
            ),
            _buildInfoTile(
              icon: Icons.storage,
              title: 'Storage Used',
              value: widget.storageService.formatBytes(_storageUsed),
            ),
          ]),

          const SizedBox(height: 24),

          // About Section
          _buildSectionHeader('About'),
          _buildCard([
            _buildInfoTile(
              icon: Icons.info_outline,
              title: 'Version',
              value: '1.0.0',
            ),
            _buildInfoTile(
              icon: Icons.favorite,
              title: 'Made with',
              value: 'Flutter ❤️',
            ),
          ]),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: Color(0xFF6C63FF),
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.5,
        ),
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05), width: 1),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFF6C63FF).withOpacity(0.2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: const Color(0xFF6C63FF), size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
      ),
      trailing: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: const Color(0xFF6C63FF),
      ),
    );
  }

  Widget _buildInfoTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFF6C63FF).withOpacity(0.2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: const Color(0xFF6C63FF), size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 180),
        child: Text(
          value,
          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 14),
          textAlign: TextAlign.right,
          overflow: TextOverflow.ellipsis,
          maxLines: 2,
        ),
      ),
    );
  }

  Widget _buildActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFF6C63FF).withOpacity(0.2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: const Color(0xFF6C63FF), size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
      ),
      trailing: const Icon(
        Icons.arrow_forward_ios,
        color: Colors.white24,
        size: 16,
      ),
    );
  }

  Widget _buildDropdownTile<T>({
    required IconData icon,
    required String title,
    required T value,
    required List<T> items,
    required String Function(T) itemLabel,
    required Function(T?) onChanged,
  }) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFF6C63FF).withOpacity(0.2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: const Color(0xFF6C63FF), size: 20),
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
      ),
      trailing: DropdownButton<T>(
        value: value,
        dropdownColor: const Color(0xFF2A2A2A),
        underline: const SizedBox(),
        icon: const Icon(Icons.arrow_drop_down, color: Colors.white54),
        items: items.map((item) {
          return DropdownMenuItem<T>(
            value: item,
            child: Text(
              itemLabel(item),
              style: const TextStyle(color: Colors.white70),
            ),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }
}
