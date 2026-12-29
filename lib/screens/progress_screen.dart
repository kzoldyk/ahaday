import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/motion.dart';
import '../data/lessons.dart';
import '../data/quick_bites.dart';
import '../models/lesson.dart';
import '../services/storage_service.dart';
import '../widgets/ios_components.dart';
import '../widgets/plant_visual.dart';
import 'lesson_screen.dart';

/// Brightens empty progress tracks in dark mode so rings and bars stay legible.
Color _trackColor(AppPalette palette) {
  if (!palette.isDark) return palette.border;
  return Color.lerp(palette.border, palette.textSecondary, 0.5)!;
}

class ProgressScreen extends StatefulWidget {
  final Function(int) onNavigateTab;
  final VoidCallback? onOpenSaved;

  const ProgressScreen({
    super.key,
    required this.onNavigateTab,
    this.onOpenSaved,
  });

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  UserStreak _streak = UserStreak(
    userId: 'local',
    currentStreak: 0,
    longestStreak: 0,
  );
  List<String> _completedIds = [];
  Set<String> _completedDates = {};
  Set<String> _savedIds = {};
  int _dailyGoal = StorageService.defaultDailyGoal;
  int _feedCountToday = 0;
  String _themeMode = 'system';
  OnboardingData? _profile;

  @override
  void initState() {
    super.initState();
    StorageService.revision.addListener(_onRevision);
    _loadProgress();
  }

  @override
  void dispose() {
    StorageService.revision.removeListener(_onRevision);
    super.dispose();
  }

  void _onRevision() {
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final streak = await StorageService.getUserStreak();
    final completed = await StorageService.getCompletedLessonIds();
    final dates = await StorageService.getCompletedDates();
    final saved = await StorageService.getSavedLessonIds();
    final dailyGoal = await StorageService.getDailyGoal();
    final feedCount = await StorageService.getFeedCountToday();
    final themeMode = await StorageService.getThemeMode();
    final profile = await StorageService.getOnboardingData();
    if (mounted) {
      setState(() {
        _streak = streak;
        _completedIds = completed;
        _completedDates = dates.toSet();
        _savedIds = saved.toSet();
        _dailyGoal = dailyGoal;
        _feedCountToday = feedCount;
        _themeMode = themeMode;
        _profile = profile;
      });
    }
  }

  Future<void> _openPreferences() async {
    final palette = context.palette;
    final reduce = shouldReduceMotion(context);
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.bg,
      sheetAnimationStyle: reduce
          ? AnimationStyle.noAnimation
          : const AnimationStyle(
              duration: Duration(milliseconds: 240),
              reverseDuration: Duration(milliseconds: 180),
              curve: kSheetCurve,
            ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _SettingsSheet(
        initialProfile: _profile,
        initialDailyGoal: _dailyGoal,
        initialThemeMode: _themeMode,
      ),
    );
    _loadProgress();
  }

  int get _savedCount {
    final knownIds = <String>{
      ...quickBites.map((e) => e.id),
      ...allLessons.map((e) => e.id),
    };
    return _savedIds.where(knownIds.contains).length;
  }

  List<String> get _completedLessonOnlyIds {
    final lessonIds = allLessons.map((l) => l.id).toSet();
    return _completedIds.where(lessonIds.contains).toList();
  }

  Widget _heroSummary(AppPalette palette) {
    final stage = getPlantStage(_streak.currentStreak);
    final stageIndex = plantStages.indexOf(stage);
    final nextStage = stageIndex + 1 < plantStages.length
        ? plantStages[stageIndex + 1]
        : null;
    final daysToNext = nextStage != null
        ? nextStage.minStreak - _streak.currentStreak
        : 0;
    final stageProgress = plantProgress(_streak.currentStreak);
    final dailyProgress = _dailyGoal > 0
        ? (_feedCountToday / _dailyGoal).clamp(0.0, 1.0).toDouble()
        : (_feedCountToday > 0 ? 1.0 : 0.0);

    final stageLine = nextStage != null
        ? '${stage.name} · $daysToNext ${daysToNext == 1 ? 'day' : 'days'} to ${nextStage.name}'
        : stage.name;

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
              size: 96,
              strokeWidth: 5.5,
              centerText: _dailyGoal > 0
                  ? '$_feedCountToday / $_dailyGoal'
                  : '$_feedCountToday',
              centerSubtext: 'today',
            ),
            ),
            const SizedBox(width: 22),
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
                              : _trackColor(palette),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '${_streak.currentStreak}-day streak',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: palette.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_completedIds.length} ${_completedIds.length == 1 ? 'card' : 'cards'} completed',
                    style: TextStyle(
                      fontSize: 13,
                      color: palette.textSecondary,
                      height: 1.4,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Text(
          stageLine,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: palette.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: stageProgress,
            minHeight: 5,
            backgroundColor: _trackColor(palette),
            valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
          ),
        ),
      ],
    );
  }

  Widget _weeklyActivitySection(AppPalette palette) {
    const labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: now.weekday - 1));

    int activeCount = 0;
    final days = <({String label, bool active, bool isToday, bool isFuture})>[];
    for (int i = 0; i < 7; i++) {
      final d = DateTime(monday.year, monday.month, monday.day + i);
      final key = StorageService.dateKey(d);
      final active = _completedDates.contains(key);
      if (active) activeCount++;
      days.add((
        label: labels[i],
        active: active,
        isToday: d == today,
        isFuture: d.isAfter(today),
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _sectionHeading(palette, 'This week'),
            const Spacer(),
            Text(
              '$activeCount / 7 days',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: palette.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final day in days)
              Semantics(
                label:
                    '${day.label}, ${day.active ? 'completed' : 'not completed'}',
                child: Column(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: day.active ? palette.accent : Colors.transparent,
                        border: day.active
                            ? null
                            : Border.all(
                                color: day.isToday
                                    ? palette.primary
                                    : _trackColor(palette),
                                width: day.isToday ? 1.5 : 1,
                              ),
                      ),
                      child: day.active
                          ? const Icon(
                              CupertinoIcons.checkmark,
                              size: 14,
                              color: Colors.white,
                            )
                          : day.isToday
                              ? Container(
                                  width: 5,
                                  height: 5,
                                  decoration: BoxDecoration(
                                    color: palette.primary,
                                    shape: BoxShape.circle,
                                  ),
                                )
                              : null,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      day.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: day.isToday
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: day.isToday
                            ? palette.textPrimary
                            : palette.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _statRow(
    AppPalette palette,
    String label,
    String value, {
    VoidCallback? onTap,
  }) {
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 50),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w400,
                color: palette.textPrimary,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 6),
            Icon(
              CupertinoIcons.chevron_right,
              size: 14,
              color: palette.textTertiary,
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return row;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: row,
    );
  }

  Widget _pillarMasterySection(AppPalette palette) {
    final completedSet = _completedIds.toSet();
    final entries = categoryMeta.values.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeading(palette, 'Pillars'),
        const SizedBox(height: 12),
        for (int i = 0; i < entries.length; i++) ...[
          if (i > 0) const SizedBox(height: 16),
          _pillarMasteryRow(palette, entries[i], completedSet),
        ],
      ],
    );
  }

  Widget _pillarMasteryRow(
    AppPalette palette,
    CategoryMeta meta,
    Set<String> completedSet,
  ) {
    final pillarLessons = allLessons
        .where((l) => l.category == meta.id)
        .toList();
    final total = pillarLessons.length;
    final done = pillarLessons.where((l) => completedSet.contains(l.id)).length;
    final ratio = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0).toDouble();
    final dotColor = meta.accentFor(palette.isDark);

    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                meta.shortLabel,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: palette.textPrimary,
                ),
              ),
            ),
            Text(
              '$done / $total',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: palette.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 4,
            backgroundColor: _trackColor(palette),
            valueColor: AlwaysStoppedAnimation<Color>(dotColor),
          ),
        ),
      ],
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
    final savedCount = _savedCount;
    final completedLessons = _completedLessonOnlyIds;

    return Scaffold(
      backgroundColor: palette.bg,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _loadProgress,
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
                            'Your Growth',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.6,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Streaks, pillars, and completed reads.',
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
                        icon: Icon(
                          CupertinoIcons.gear,
                          color: palette.textSecondary,
                        ),
                        onPressed: _openPreferences,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _heroSummary(palette),
                const SizedBox(height: 28),
                Divider(height: 1, thickness: 0.5, color: palette.border),
                const SizedBox(height: 24),
                _weeklyActivitySection(palette),
                const SizedBox(height: 28),
                _sectionHeading(palette, 'Progress'),
                const SizedBox(height: 8),
                Divider(height: 1, thickness: 0.5, color: palette.border),
                _statRow(
                  palette,
                  'Longest streak',
                  '${_streak.longestStreak} days',
                ),
                Divider(height: 1, thickness: 0.5, color: palette.border),
                _statRow(palette, 'Cards completed', '${_completedIds.length}'),
                Divider(height: 1, thickness: 0.5, color: palette.border),
                _statRow(
                  palette,
                  'Saved for later',
                  '$savedCount',
                  onTap: () {
                    if (widget.onOpenSaved != null) {
                      widget.onOpenSaved!();
                    } else {
                      widget.onNavigateTab(2);
                    }
                  },
                ),
                Divider(height: 1, thickness: 0.5, color: palette.border),
                const SizedBox(height: 28),
                _pillarMasterySection(palette),
                const SizedBox(height: 28),
                _sectionHeading(palette, 'Completed lessons'),
                const SizedBox(height: 8),
                Divider(height: 1, thickness: 0.5, color: palette.border),
                if (completedLessons.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(
                        children: [
                          Icon(
                            CupertinoIcons.book,
                            size: 28,
                            color: palette.textTertiary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No lessons completed yet',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Take a minute today to finish your first read.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: palette.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextButton(
                            onPressed: () => widget.onNavigateTab(0),
                            style: TextButton.styleFrom(
                              foregroundColor: palette.primary,
                            ),
                            child: const Text(
                              'Go to Today',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  for (final id in completedLessons) ...[
                    _completedLessonRow(palette, id),
                    Divider(height: 1, thickness: 0.5, color: palette.border),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _completedLessonRow(AppPalette palette, String id) {
    final lesson = getLessonById(id);
    final category = lesson?.category ?? 'other';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        if (lesson != null) {
          await Navigator.of(context).push(
            CupertinoPageRoute(builder: (_) => LessonScreen(lesson: lesson)),
          );
          _loadProgress();
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Icon(CupertinoIcons.checkmark, size: 15, color: palette.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lesson?.title ?? id,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  PillarChip(category: category, compact: true),
                ],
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
}

class _SettingsSheet extends StatefulWidget {
  final OnboardingData? initialProfile;
  final int initialDailyGoal;
  final String initialThemeMode;

  const _SettingsSheet({
    this.initialProfile,
    required this.initialDailyGoal,
    required this.initialThemeMode,
  });

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late final TextEditingController _nameController;
  late String _focusArea;
  late int _dailyGoal;
  late String _themeMode;
  bool _saving = false;

  static const List<({int value, String label})> _goalOptions = [
    (value: 3, label: '3'),
    (value: 5, label: '5'),
    (value: 10, label: '10'),
    (value: 0, label: 'Open'),
  ];

  static const List<({String value, String label})> _themeOptions = [
    (value: 'system', label: 'System'),
    (value: 'light', label: 'Light'),
    (value: 'warm', label: 'Warm'),
    (value: 'dark', label: 'Dark'),
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialProfile?.name ?? '',
    );
    _focusArea = widget.initialProfile?.focusArea ?? 'all';
    _dailyGoal = widget.initialDailyGoal;
    _themeMode = widget.initialThemeMode;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _selectDailyGoal(int goal) async {
    setState(() => _dailyGoal = goal);
    await StorageService.setDailyGoal(goal);
  }

  Future<void> _selectThemeMode(String mode) async {
    setState(() => _themeMode = mode);
    await StorageService.setThemeMode(mode);
  }

  Future<void> _confirmResetProgress() async {
    final palette = context.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: palette.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          'Reset local progress?',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: palette.textPrimary,
          ),
        ),
        content: Text(
          'This clears your streak, completed lessons, bookmarks, pinned reminders, and today\'s card count. Your theme and preferences stay.',
          style: TextStyle(
            fontSize: 14,
            color: palette.textSecondary,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Cancel',
              style: TextStyle(color: palette.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              'Reset',
              style: TextStyle(
                color: palette.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await StorageService.resetProgress();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Local progress reset.',
          style: TextStyle(color: palette.onPrimary),
        ),
        backgroundColor: palette.primary,
        duration: const Duration(seconds: 2),
      ),
    );
    Navigator.of(context).pop(true);
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final name = _nameController.text.trim();
    await StorageService.saveOnboarding(
      OnboardingData(focusArea: _focusArea, name: name.isEmpty ? null : name),
    );
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Widget _groupLabel(AppPalette palette, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: palette.textSecondary,
        ),
      ),
    );
  }

  Widget _segmentedRow<T>({
    required AppPalette palette,
    required List<({T value, String label})> options,
    required T selected,
    required ValueChanged<T> onSelect,
  }) {
    // Outer radius 10, padding 3 -> inner radius 7.
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: palette.primaryPale,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.border, width: 0.5),
      ),
      child: Row(
        children: [
          for (final opt in options)
            Expanded(
              child: PressableScale(
                onTap: () => onSelect(opt.value),
                borderRadius: BorderRadius.circular(7),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 36),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: opt.value == selected
                        ? palette.surface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(7),
                    border: opt.value == selected
                        ? Border.all(color: palette.border, width: 0.5)
                        : null,
                  ),
                  child: Text(
                    opt.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: opt.value == selected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: opt.value == selected
                          ? palette.textPrimary
                          : palette.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _focusPill(
    AppPalette palette,
    String label,
    String value,
    CategoryMeta? meta,
  ) {
    final isSelected = _focusArea == value;

    return PressableScale(
      onTap: () => setState(() => _focusArea = value),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? palette.primary : palette.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? palette.primary : palette.border,
            width: 0.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (meta != null) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: isSelected
                      ? palette.onPrimary
                      : meta.accentFor(palette.isDark),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? palette.onPrimary : palette.textSecondary,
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
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomInset),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    'Settings',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: IconButton(
                      tooltip: 'Close settings',
                      onPressed: () => Navigator.of(context).pop(false),
                      icon: Icon(
                        CupertinoIcons.xmark,
                        size: 18,
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _groupLabel(palette, 'Daily reading goal'),
              _segmentedRow<int>(
                palette: palette,
                options: _goalOptions,
                selected: _dailyGoal,
                onSelect: _selectDailyGoal,
              ),
              const SizedBox(height: 18),
              _groupLabel(palette, 'Reading theme'),
              _segmentedRow<String>(
                palette: palette,
                options: _themeOptions,
                selected: _themeMode,
                onSelect: _selectThemeMode,
              ),
              const SizedBox(height: 18),
              _groupLabel(palette, 'Focus pillar'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _focusPill(palette, 'All', 'all', null),
                  for (final meta in categoryMeta.values)
                    _focusPill(palette, meta.shortLabel, meta.id, meta),
                ],
              ),
              const SizedBox(height: 18),
              _groupLabel(palette, 'Display name'),
              TextField(
                controller: _nameController,
                maxLength: 32,
                style: TextStyle(fontSize: 14, color: palette.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Your first name (optional)',
                  hintStyle: TextStyle(color: palette.textTertiary),
                  filled: true,
                  fillColor: palette.surface,
                  counterText: '',
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: palette.border, width: 0.5),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: palette.border, width: 0.5),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: palette.primary, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Divider(height: 1, thickness: 0.5, color: palette.border),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _confirmResetProgress,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 50),
                  child: Row(
                    children: [
                      Icon(
                        CupertinoIcons.trash,
                        size: 17,
                        color: palette.error,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Reset local progress',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: palette.error,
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
              ),
              Divider(height: 1, thickness: 0.5, color: palette.border),
              const SizedBox(height: 18),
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
                  onPressed: _saving ? null : _save,
                  child: const Text(
                    'Save',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
