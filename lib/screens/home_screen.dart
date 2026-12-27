import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../data/lessons.dart';
import '../models/lesson.dart';
import '../services/storage_service.dart';
import 'lesson_screen.dart';

class HomeScreen extends StatefulWidget {
  final void Function(String category) onSelectCategory;

  const HomeScreen({super.key, required this.onSelectCategory});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Lesson? _todaysLesson;
  Lesson? _nextUp;
  UserStreak _streak =
      UserStreak(userId: 'local', currentStreak: 0, longestStreak: 0);
  bool _isCompleted = false;
  String? _userName;

  @override
  void initState() {
    super.initState();
    StorageService.revision.addListener(_onRevision);
    _loadData();
  }

  @override
  void dispose() {
    StorageService.revision.removeListener(_onRevision);
    super.dispose();
  }

  void _onRevision() {
    _loadData();
  }

  Future<void> _loadData() async {
    final profile = await StorageService.getOnboardingData();
    final streak = await StorageService.getUserStreak();
    final completedIds =
        (await StorageService.getCompletedLessonIds()).toSet();
    final focusArea = profile?.focusArea ?? 'all';
    final today = StorageService.todayKey();

    final lastId = await StorageService.getLastTodayLessonId();
    final lastDate = await StorageService.getLastTodayDate();
    Lesson? todays;
    if (lastDate == today && lastId != null) {
      todays = getLessonById(lastId);
    }
    todays ??= pickNextLesson(allLessons, completedIds, focusArea, today);
    if (todays != null && (lastId != todays.id || lastDate != today)) {
      await StorageService.setLastTodayLesson(todays.id, today);
    }

    Lesson? nextUp;
    if (todays != null) {
      final exclude = {...completedIds, todays.id};
      nextUp = pickNextLesson(allLessons, exclude, focusArea, today);
      if (nextUp != null && nextUp.id == todays.id) {
        nextUp = null;
      }
    }

    if (mounted) {
      setState(() {
        _userName = profile?.name;
        _streak = streak;
        _todaysLesson = todays;
        _nextUp = nextUp;
        _isCompleted = todays != null && completedIds.contains(todays.id);
      });
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    final timeStr =
        hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';
    if (_userName != null && _userName!.isNotEmpty) {
      return '$timeStr, $_userName 🌱';
    }
    return '$timeStr 🌱';
  }

  String _getFormattedDate() {
    final now = DateTime.now();
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    const weekdays = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
    ];
    return '${weekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';
  }

  Future<void> _openLesson(Lesson lesson) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => LessonScreen(lesson: lesson)),
    );
    _loadData();
  }

  Widget _categoryChip(String category) {
    final meta = metaFor(category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: meta.bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '${meta.emoji} ${meta.shortLabel}',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: meta.accent,
        ),
      ),
    );
  }

  Widget _todayCard(Lesson lesson) {
    return InkWell(
      onTap: () => _openLesson(lesson),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _isCompleted ? AppColors.primaryLight : AppColors.border,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F000000),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _categoryChip(lesson.category),
            const SizedBox(height: 10),
            Text(
              lesson.title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              lesson.hook,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${lesson.estimatedMinutes} min read',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textTertiary,
                  ),
                ),
                Text(
                  _isCompleted ? 'Review lesson →' : 'Start →',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _isCompleted
                        ? AppColors.primaryDark
                        : AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _nextUpCard(Lesson lesson) {
    return InkWell(
      onTap: () => _openLesson(lesson),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _categoryChip(lesson.category),
                  const SizedBox(height: 8),
                  Text(
                    lesson.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${lesson.estimatedMinutes} min read',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Read →',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _exploreCard(CategoryMeta meta) {
    return InkWell(
      onTap: () => widget.onSelectCategory(meta.id),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: meta.bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(meta.emoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(height: 6),
            Text(
              meta.label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: meta.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          color: AppColors.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Text(
                  _getGreeting(),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _getFormattedDate(),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                // Streak Row
                Row(
                  children: [
                    Text(
                      _streak.currentStreak > 0 ? '🔥' : '🌱',
                      style: const TextStyle(fontSize: 18),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _streak.currentStreak > 0
                          ? '${_streak.currentStreak} day streak'
                          : 'Start your streak today',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.streakActive,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Today's Lesson
                if (_todaysLesson != null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "TODAY'S LESSON",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textTertiary,
                          letterSpacing: 1,
                        ),
                      ),
                      if (_isCompleted)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryPale,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            '✓ Completed',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _todayCard(_todaysLesson!),
                  if (_isCompleted && _nextUp != null) ...[
                    const SizedBox(height: 20),
                    const Text(
                      'NEXT UP TO SCROLL',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textTertiary,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _nextUpCard(_nextUp!),
                  ],
                ],
                const SizedBox(height: 32),
                // Quick explore
                const Text(
                  'EXPLORE TOPICS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textTertiary,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cardWidth = (constraints.maxWidth - 12) / 2;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final meta in categoryMeta.values)
                          SizedBox(
                            width: cardWidth,
                            child: _exploreCard(meta),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
