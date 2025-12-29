import 'package:flutter/material.dart';
import '../models/video_entry.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../utils/time_utils.dart';
import 'record_screen.dart';
import 'settings_screen.dart';
import 'video_player_screen.dart';

/// Home screen showing video gallery and recording option
class HomeScreen extends StatefulWidget {
  final StorageService storageService;
  final NotificationService notificationService;

  const HomeScreen({
    super.key,
    required this.storageService,
    required this.notificationService,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<VideoEntry> _videos = [];
  bool _isLoading = true;
  bool _recordedToday = false;

  @override
  void initState() {
    super.initState();
    _loadVideos();
  }

  Future<void> _loadVideos() async {
    setState(() => _isLoading = true);

    final videos = await widget.storageService.getAllVideos();
    final recordedToday = await widget.storageService.hasRecordedToday();

    if (mounted) {
      setState(() {
        _videos = videos;
        _recordedToday = recordedToday;
        _isLoading = false;
      });
    }
  }

  Future<void> _navigateToRecord() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => RecordScreen(
          storageService: widget.storageService,
          notificationService: widget.notificationService,
        ),
      ),
    );

    if (result == true) {
      _loadVideos();
    }
  }

  void _navigateToSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SettingsScreen(
          storageService: widget.storageService,
          notificationService: widget.notificationService,
        ),
      ),
    );
  }

  void _playVideo(VideoEntry video) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => VideoPlayerScreen(
          video: video,
          storageService: widget.storageService,
          onDelete: () => _loadVideos(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'OneSec',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 24,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white70),
            onPressed: _navigateToSettings,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF6C63FF)),
            )
          : _videos.isEmpty
          ? _buildEmptyState()
          : _buildVideoGrid(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateToRecord,
        backgroundColor: const Color(0xFF6C63FF),
        icon: Icon(
          _recordedToday ? Icons.add : Icons.videocam,
          color: Colors.white,
        ),
        label: Text(
          _recordedToday ? 'Record Again' : 'Record Now',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF6C63FF).withOpacity(0.3),
                    const Color(0xFF9C88FF).withOpacity(0.3),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.videocam_outlined,
                size: 60,
                color: Color(0xFF6C63FF),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Start Your Journey',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Capture one second of your day, every day.\nBuild a beautiful mosaic of memories.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withOpacity(0.7),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 100), // Space for FAB
          ],
        ),
      ),
    );
  }

  Widget _buildVideoGrid() {
    // Group videos by month
    final groupedVideos = <String, List<VideoEntry>>{};
    for (final video in _videos) {
      final monthKey =
          '${video.recordedAt.year}-${video.recordedAt.month.toString().padLeft(2, '0')}';
      groupedVideos.putIfAbsent(monthKey, () => []);
      groupedVideos[monthKey]!.add(video);
    }

    return CustomScrollView(
      slivers: [
        // Stats header
        SliverToBoxAdapter(child: _buildStatsHeader()),
        // Video grid by month
        for (final entry in groupedVideos.entries) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
              child: Text(
                _formatMonthHeader(entry.key),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: 1,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) => _buildVideoTile(entry.value[index]),
                childCount: entry.value.length,
              ),
            ),
          ),
        ],
        // Bottom padding for FAB
        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }

  Widget _buildStatsHeader() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF6C63FF).withOpacity(0.2),
            const Color(0xFF9C88FF).withOpacity(0.1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF6C63FF).withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(
            icon: Icons.video_library,
            value: '${_videos.length}',
            label: 'Memories',
          ),
          Container(width: 1, height: 40, color: Colors.white.withOpacity(0.2)),
          _buildStatItem(
            icon: Icons.today,
            value: _recordedToday ? '✓' : '○',
            label: 'Today',
          ),
          Container(width: 1, height: 40, color: Colors.white.withOpacity(0.2)),
          _buildStatItem(
            icon: Icons.calendar_month,
            value: _calculateStreak().toString(),
            label: 'Day Streak',
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF6C63FF), size: 24),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12),
        ),
      ],
    );
  }

  int _calculateStreak() {
    if (_videos.isEmpty) return 0;

    int streak = 0;
    DateTime currentDay = DateTime.now();

    // Check if recorded today
    if (!_recordedToday) {
      // Check if recorded yesterday to continue streak
      final yesterday = currentDay.subtract(const Duration(days: 1));
      final hasYesterday = _videos.any(
        (v) => TimeUtils.isSameDay(v.recordedAt, yesterday),
      );
      if (!hasYesterday) return 0;
      currentDay = yesterday;
    }

    for (int i = 0; i < 365; i++) {
      final checkDay = currentDay.subtract(Duration(days: i));
      final hasVideo = _videos.any(
        (v) => TimeUtils.isSameDay(v.recordedAt, checkDay),
      );

      if (hasVideo) {
        streak++;
      } else if (i > 0) {
        break;
      }
    }

    return streak;
  }

  Widget _buildVideoTile(VideoEntry video) {
    return GestureDetector(
      onTap: () => _playVideo(video),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A1A),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Placeholder gradient
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [const Color(0xFF2A2A2A), const Color(0xFF1A1A1A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.play_circle_outline,
                color: Colors.white24,
                size: 32,
              ),
            ),
            // Date overlay
            Positioned(
              bottom: 4,
              left: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${video.recordedAt.day}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatMonthHeader(String monthKey) {
    final parts = monthKey.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final date = DateTime(year, month);

    final months = [
      'JANUARY',
      'FEBRUARY',
      'MARCH',
      'APRIL',
      'MAY',
      'JUNE',
      'JULY',
      'AUGUST',
      'SEPTEMBER',
      'OCTOBER',
      'NOVEMBER',
      'DECEMBER',
    ];

    return '${months[date.month - 1]} ${date.year}';
  }
}
