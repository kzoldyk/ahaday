import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../data/lessons.dart';
import '../models/lesson.dart';
import '../services/storage_service.dart';
import '../widgets/ios_components.dart';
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
      return '$timeStr, $_userName';
    }
    return timeStr;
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

  Widget _todayCard(AppPalette palette, Lesson lesson) {
    return InsetCard(
      onTap: () => _openLesson(lesson),
      padding: const EdgeInsets.all(18),
      borderRadius: 20,
      borderColor: _isCompleted ? palette.primaryLight : palette.border,
      borderWidth: _isCompleted ? 1 : 0.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PillarChip(category: lesson.category, compact: true),
          const SizedBox(height: 10),
          Text(
            lesson.title,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
              height: 1.3,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            lesson.hook,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: palette.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${lesson.estimatedMinutes} min read',
                style: TextStyle(
                  fontSize: 12,
                  color: palette.textTertiary,
                ),
              ),
              Text(
                _isCompleted ? 'Review lesson →' : 'Start →',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: _isCompleted ? palette.primaryDark : palette.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _nextUpCard(AppPalette palette, Lesson lesson) {
    return InsetCard(
      onTap: () => _openLesson(lesson),
      padding: const EdgeInsets.all(16),
      borderRadius: 20,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PillarChip(category: lesson.category, compact: true),
                const SizedBox(height: 8),
                Text(
                  lesson.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: palette.textPrimary,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${lesson.estimatedMinutes} min read',
                  style: TextStyle(
                    fontSize: 12,
                    color: palette.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Read →',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: palette.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _exploreCard(AppPalette palette, CategoryMeta meta) {
    final bg = meta.bgFor(palette.isDark);
    final accent = meta.accentFor(palette.isDark);
    return PressableScale(
      onTap: () => widget.onSelectCategory(meta.id),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(meta.icon, size: 24, color: accent),
            const SizedBox(height: 8),
            Text(
              meta.label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.bg,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _loadData,
          color: palette.primary,
          backgroundColor: palette.surface,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 104),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Text(
                  _getGreeting(),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _getFormattedDate(),
                  style: TextStyle(
                    fontSize: 13,
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                // Streak Row
                Row(
                  children: [
                    Icon(
                      _streak.currentStreak > 0
                          ? CupertinoIcons.flame_fill
                          : CupertinoIcons.sparkles,
                      size: 16,
                      color: palette.streakActive,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _streak.currentStreak > 0
                          ? '${_streak.currentStreak} day streak'
                          : 'Start your streak today',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: palette.streakActive,
                        fontFeatures: const [FontFeature.tabularFigures()],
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
                      Text(
                        "TODAY'S LESSON",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: palette.textTertiary,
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
                            color: palette.primaryPale,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            '✓ Completed',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: palette.primary,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _todayCard(palette, _todaysLesson!),
                  if (_isCompleted && _nextUp != null) ...[
                    const SizedBox(height: 20),
                    Text(
                      'NEXT UP TO SCROLL',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: palette.textTertiary,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _nextUpCard(palette, _nextUp!),
                  ],
                ],
                const SizedBox(height: 32),
                // Quick explore
                Text(
                  'EXPLORE TOPICS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: palette.textTertiary,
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
                            child: _exploreCard(palette, meta),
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
