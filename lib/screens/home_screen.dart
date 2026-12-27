import 'dart:math' as math;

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
  UserStreak _streak =
      UserStreak(userId: 'local', currentStreak: 0, longestStreak: 0);
  bool _isCompleted = false;
  String? _userName;
  int _dailyGoal = StorageService.defaultDailyGoal;
  int _feedCountToday = 0;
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

    if (mounted) {
      setState(() {
        _userName = profile?.name;
        _streak = streak;
        _todaysLesson = todays;
        _isCompleted = todays != null && completedIds.contains(todays.id);
        _dailyGoal = dailyGoal;
        _feedCountToday = feedCountToday;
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
      CupertinoPageRoute(builder: (_) => LessonScreen(lesson: lesson)),
    );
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: palette.primary,
                    foregroundColor: palette.onPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: const Text('Got it'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _scrollCtaLabel() {
    if (_dailyGoal <= 0) return 'Start scrolling';
    final remaining = _dailyGoal - _feedCountToday;
    if (remaining <= 0) return 'Continue scrolling';
    return 'Start $remaining-card scroll';
  }

  Widget _heroCard(AppPalette palette) {
    final stageProgress = plantProgress(_streak.currentStreak);
    final dailyProgress = _dailyGoal > 0
        ? (_feedCountToday / _dailyGoal).clamp(0.0, 1.0).toDouble()
        : (_feedCountToday > 0 ? 1.0 : 0.0);
    final dailyText = _dailyGoal > 0
        ? '$_feedCountToday of $_dailyGoal cards today'
        : '$_feedCountToday cards today';
    final estMin = math.max(0, (_feedCountToday * 1.5).round());

    return InsetCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 22,
      child: Column(
        children: [
          Row(
            children: [
              GrowthRing(
                stageProgress: stageProgress,
                dailyProgress: dailyProgress,
                size: 86,
                strokeWidth: 6,
                centerText: '$_feedCountToday',
                centerSubtext: _dailyGoal > 0 ? '/$_dailyGoal' : 'today',
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dailyText,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: palette.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          _streak.currentStreak > 0
                              ? CupertinoIcons.flame_fill
                              : CupertinoIcons.sparkles,
                          size: 14,
                          color: palette.streakActive,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _streak.currentStreak > 0
                              ? '${_streak.currentStreak}-day streak'
                              : 'Start streak',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: palette.streakActive,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        if (_feedCountToday > 0) ...[
                          Text(
                            '  ·  ~${estMin}m est.',
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.textTertiary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      getPlantStage(_streak.currentStreak).name,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: PressableScale(
              onTap: widget.onStartFeed,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _scrollCtaLabel(),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: palette.onPrimary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      CupertinoIcons.chevron_right,
                      size: 15,
                      color: palette.onPrimary,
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

  Widget _quickResetPill(AppPalette palette) {
    return PressableScale(
      onTap: widget.onQuickReset,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: palette.accentLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: palette.accent.withValues(alpha: 0.25),
            width: 0.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.bolt_fill,
              size: 14,
              color: palette.accent,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'Urge to scroll? 2-min reset',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: palette.accent,
                ),
              ),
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
        _sectionLabel(palette, 'TRY THIS WEEK'),
        const SizedBox(height: 8),
        InsetCard(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          borderRadius: 18,
          child: Column(
            children: [
              for (int i = 0; i < _actionPins.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 0.5,
                    color: palette.border,
                    indent: 44,
                  ),
                _pinRow(palette, _actionPins[i]),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _pinRow(AppPalette palette, ActionPin pin) {
    return Row(
      children: [
        IconButton(
          tooltip: pin.done ? 'Mark undone' : 'Mark done',
          onPressed: () => StorageService.toggleActionPin(pin.id),
          icon: Icon(
            pin.done
                ? CupertinoIcons.checkmark_circle_fill
                : CupertinoIcons.circle,
            size: 20,
            color: pin.done ? palette.primary : palette.textTertiary,
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => StorageService.toggleActionPin(pin.id),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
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
        IconButton(
          tooltip: 'Delete reminder',
          onPressed: () => StorageService.deleteActionPin(pin.id),
          icon: Icon(
            CupertinoIcons.xmark,
            size: 15,
            color: palette.textTertiary,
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
        const SizedBox(height: 24),
        _sectionLabel(palette, 'QUICK FLASHBACK'),
        const SizedBox(height: 8),
        InsetCard(
          padding: const EdgeInsets.all(16),
          borderRadius: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  PillarChip(category: item.category, compact: true),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Still remember this?',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: palette.textSecondary,
                      ),
                    ),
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
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.primary,
                        side: BorderSide(color: palette.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => setState(() => _flashbackDone = true),
                      child: const Text('Got it'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: palette.primaryPale,
                        foregroundColor: palette.primary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => _reviewFlashback(item),
                      child: const Text('Review'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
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

  Widget _sectionLabel(AppPalette palette, String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        color: palette.textTertiary,
        letterSpacing: 1,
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
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 108),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Modern iOS header with Settings/gear button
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
                const SizedBox(height: 18),
                // Hero card with GrowthRing + Start X-card scroll CTA
                _heroCard(palette),
                const SizedBox(height: 12),
                // Secondary compact pill: 2-min reset
                _quickResetPill(palette),
                // Try This Week pinned action items
                _actionPinsSection(palette),
                // Quick Flashback spaced recall card
                _flashbackSection(palette),
                // Today's Deep Read
                if (_todaysLesson != null) ...[
                  const SizedBox(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _sectionLabel(palette, "TODAY'S DEEP READ"),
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
                ],
                const SizedBox(height: 28),
                // Explore Topics 2x2 grid
                _sectionLabel(palette, 'EXPLORE TOPICS'),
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
