import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../data/lessons.dart';
import '../data/quick_bites.dart';
import '../models/feed_item.dart';
import '../models/lesson.dart';
import '../services/storage_service.dart';
import '../widgets/ios_components.dart';
import '../widgets/plant_visual.dart';
import 'lesson_screen.dart';

/// Brightens the empty ring track in dark mode so progress stays legible.
Color _trackColor(AppPalette palette) {
  if (!palette.isDark) return palette.border;
  return Color.lerp(palette.border, palette.textSecondary, 0.5)!;
}

class HomeScreen extends StatefulWidget {
  final void Function(String category) onSelectCategory;
  final VoidCallback? onStartFeed;
  final VoidCallback? onQuickReset;
  final VoidCallback? onOpenGrowth;

  const HomeScreen({
    super.key,
    required this.onSelectCategory,
    this.onStartFeed,
    this.onQuickReset,
    this.onOpenGrowth,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Lesson? _todaysLesson;
  UserStreak _streak = UserStreak(
    userId: 'local',
    currentStreak: 0,
    longestStreak: 0,
  );
  bool _isCompleted = false;
  String? _userName;
  int _dailyGoal = StorageService.defaultDailyGoal;
  int _feedCountToday = 0;
  int _savedCount = 0;
  List<ActionPin> _actionPins = const [];
  FeedItem? _flashbackItem;
  bool _flashbackDone = false;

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
    final completedList = await StorageService.getCompletedLessonIds();
    final savedList = await StorageService.getSavedLessonIds();
    final completedIds = completedList.toSet();
    final dailyGoal = await StorageService.getDailyGoal();
    final feedCountToday = await StorageService.getFeedCountToday();
    final pins = await StorageService.getActionPins();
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

    final flashback = _pickFlashback(completedList, savedList, today);
    final knownIds = <String>{
      ...quickBites.map((e) => e.id),
      ...allLessons.map((e) => e.id),
    };
    final savedCount = savedList.where(knownIds.contains).length;

    if (mounted) {
      setState(() {
        _userName = profile?.name;
        _streak = streak;
        _todaysLesson = todays;
        _isCompleted = todays != null && completedIds.contains(todays.id);
        _dailyGoal = dailyGoal;
        _feedCountToday = feedCountToday;
        _savedCount = savedCount;
        _actionPins = pins;
        _flashbackItem = flashback;
      });
    }
  }

  FeedItem? _pickFlashback(
    List<String> completedIds,
    List<String> savedIds,
    String today,
  ) {
    final candidateIds = <String>{...completedIds, ...savedIds}.toList();
    if (candidateIds.length < 3) return null;

    final lookup = <String, FeedItem>{
      for (final item in quickBites) item.id: item,
      for (final item in feedItemsFromLessons(allLessons)) item.id: item,
    };

    final items = candidateIds
        .map((id) => lookup[id])
        .whereType<FeedItem>()
        .toList();
    if (items.isEmpty) return null;

    final hash = today.codeUnits.fold<int>(0, (acc, c) => acc + c);
    return items[hash % items.length];
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    final timeStr = hour < 12
        ? 'Good morning'
        : hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    if (_userName != null && _userName!.isNotEmpty) {
      return '$timeStr, $_userName';
    }
    return timeStr;
  }

  String _getFormattedDate() {
    final now = DateTime.now();
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return '${weekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}';
  }

  Future<void> _openLesson(Lesson lesson) async {
    await Navigator.of(
      context,
    ).push(CupertinoPageRoute(builder: (_) => LessonScreen(lesson: lesson)));
    _loadData();
  }

  Future<void> _reviewFlashback(FeedItem item) async {
    if (item.lessonId != null) {
      final lesson = getLessonById(item.lessonId!);
      if (lesson != null) {
        await _openLesson(lesson);
        return;
      }
    }
    if (!mounted) return;
    final palette = context.palette;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PillarChip(category: item.category, compact: true),
              const SizedBox(height: 12),
              Text(
                item.hook,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                item.takeaway,
                style: TextStyle(
                  fontSize: 15,
                  color: palette.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: palette.primary,
                    foregroundColor: palette.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: const Text(
                    'Got it',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _scrollCtaLabel() {
    if (_dailyGoal <= 0) return "Open today's cards";
    final remaining = _dailyGoal - _feedCountToday;
    if (_feedCountToday == 0) return "Read today's cards";
    if (remaining <= 0) return 'Keep reading';
    return 'Continue · $remaining left';
  }

  Widget _heroSection(AppPalette palette) {
    final dailyProgress = _dailyGoal > 0
        ? (_feedCountToday / _dailyGoal).clamp(0.0, 1.0).toDouble()
        : (_feedCountToday > 0 ? 1.0 : 0.0);
    final stageName = getPlantStage(_streak.currentStreak).name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Theme(
              data: Theme.of(context).copyWith(
                extensions: [palette.copyWith(border: _trackColor(palette))],
              ),
              child: GrowthRing(
              progress: dailyProgress,
              size: 72,
              strokeWidth: 4.5,
                centerText: _dailyGoal > 0
                    ? '$_feedCountToday / $_dailyGoal'
                    : '$_feedCountToday',
                centerSubtext: 'today',
            ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: _streak.currentStreak > 0
                              ? palette.accent
                              : palette.border,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        _streak.currentStreak > 0
                            ? '${_streak.currentStreak}-day streak'
                            : 'No active streak',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: palette.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    stageName,
                    style: TextStyle(
                      fontSize: 13,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: PressableScale(
            onTap: widget.onStartFeed,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.primary,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _scrollCtaLabel(),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: palette.onPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton(
            onPressed: widget.onQuickReset,
            style: TextButton.styleFrom(
              foregroundColor: palette.textSecondary,
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            child: Text(
              'Urge to scroll? Take a 2-min reset',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: palette.textSecondary,
                decoration: TextDecoration.underline,
                decorationColor: palette.border,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _savedShortcut(AppPalette palette) {
    return PressableScale(
      onTap: () => widget.onSelectCategory('saved'),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: palette.border, width: 0.5),
        ),
        child: Row(
          children: [
            Icon(CupertinoIcons.bookmark, size: 16, color: palette.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Saved cards',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
              ),
            ),
          ),
            Text(
              '$_savedCount',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: palette.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(width: 2),
            Icon(
              CupertinoIcons.chevron_right,
              size: 13,
              color: palette.textTertiary,
        ),
      ],
        ),
      ),
    );
  }

  Widget _actionPinsSection(AppPalette palette) {
    if (_actionPins.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        _sectionHeading(palette, 'Try this week'),
        const SizedBox(height: 8),
        Divider(height: 1, thickness: 0.5, color: palette.border),
        for (int i = 0; i < _actionPins.length; i++) ...[
          _pinRow(palette, _actionPins[i]),
          Divider(height: 1, thickness: 0.5, color: palette.border),
        ],
      ],
    );
  }

  Widget _pinRow(AppPalette palette, ActionPin pin) {
    return Row(
      children: [
        SizedBox(
          width: 44,
          height: 44,
          child: IconButton(
            tooltip: pin.done ? 'Mark undone' : 'Mark done',
            padding: EdgeInsets.zero,
            onPressed: () => StorageService.toggleActionPin(pin.id),
            icon: Icon(
              pin.done
                  ? CupertinoIcons.checkmark_circle_fill
                  : CupertinoIcons.circle,
              size: 20,
              color: pin.done ? palette.accent : palette.textTertiary,
            ),
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => StorageService.toggleActionPin(pin.id),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                pin.text,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: pin.done ? palette.textTertiary : palette.textPrimary,
                  decoration: pin.done ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 44,
          height: 44,
          child: IconButton(
            tooltip: 'Delete reminder',
            padding: EdgeInsets.zero,
            onPressed: () => StorageService.deleteActionPin(pin.id),
            icon: Icon(
              CupertinoIcons.xmark,
              size: 14,
              color: palette.textTertiary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _flashbackSection(AppPalette palette) {
    final item = _flashbackItem;
    if (item == null || _flashbackDone) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 28),
        _sectionHeading(palette, 'Quick flashback'),
        const SizedBox(height: 10),
        Divider(height: 1, thickness: 0.5, color: palette.border),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PillarChip(category: item.category, compact: true),
                  const SizedBox(width: 10),
                  Text(
                    'Still remember this?',
                    style: TextStyle(fontSize: 12, color: palette.textTertiary),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                item.title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  TextButton(
                    onPressed: () => setState(() => _flashbackDone = true),
                    style: TextButton.styleFrom(
                      foregroundColor: palette.textSecondary,
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.only(right: 16),
                    ),
                    child: const Text(
                      'Got it',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _reviewFlashback(item),
                    style: TextButton.styleFrom(
                      foregroundColor: palette.primary,
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: const Text(
                      'Review',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Divider(height: 1, thickness: 0.5, color: palette.border),
      ],
    );
  }

  Widget _todayDeepRead(AppPalette palette, Lesson lesson) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openLesson(lesson),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PillarChip(category: lesson.category, compact: true),
                const SizedBox(width: 10),
                Text(
                  '${lesson.estimatedMinutes} min read',
                  style: TextStyle(
                    fontSize: 12,
                    color: palette.textTertiary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const Spacer(),
                if (_isCompleted)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        CupertinoIcons.checkmark,
                        size: 13,
                        color: palette.accent,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Completed',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: palette.accent,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              lesson.title,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
                height: 1.28,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              lesson.hook,
              softWrap: true,
              style: TextStyle(
                fontSize: 14,
                color: palette.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  _isCompleted ? 'Review lesson' : 'Read lesson',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: palette.primary,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  CupertinoIcons.arrow_right,
                  size: 14,
                  color: palette.primary,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _topicRow(AppPalette palette, CategoryMeta meta) {
    final dotColor = meta.accentFor(palette.isDark);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => widget.onSelectCategory(meta.id),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                meta.label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: palette.textPrimary,
                ),
              ),
            ),
            Icon(
              CupertinoIcons.chevron_right,
              size: 14,
              color: palette.textTertiary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeading(AppPalette palette, String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        color: palette.textPrimary,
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
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 44,
                      height: 44,
                      child: IconButton(
                        tooltip: 'Settings',
                        onPressed: widget.onOpenGrowth,
                        icon: Icon(
                          CupertinoIcons.gear,
                          size: 22,
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _heroSection(palette),
                const SizedBox(height: 14),
                _savedShortcut(palette),
                _actionPinsSection(palette),
                _flashbackSection(palette),
                if (_todaysLesson != null) ...[
                  const SizedBox(height: 28),
                  _sectionHeading(palette, "Today's pick"),
                  const SizedBox(height: 8),
                  Divider(height: 1, thickness: 0.5, color: palette.border),
                  _todayDeepRead(palette, _todaysLesson!),
                  Divider(height: 1, thickness: 0.5, color: palette.border),
                ],
                const SizedBox(height: 28),
                _sectionHeading(palette, 'Explore topics'),
                const SizedBox(height: 8),
                Divider(height: 1, thickness: 0.5, color: palette.border),
                for (final meta in categoryMeta.values) ...[
                  _topicRow(palette, meta),
                  Divider(height: 1, thickness: 0.5, color: palette.border),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
