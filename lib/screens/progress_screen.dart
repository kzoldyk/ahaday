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
  UserStreak _streak =
      UserStreak(userId: 'local', currentStreak: 0, longestStreak: 0);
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
              duration: Duration(milliseconds: 260),
              reverseDuration: Duration(milliseconds: 200),
              curve: kSheetCurve,
            ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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

  Widget _growthHeaderCard(AppPalette palette) {
    final stage = getPlantStage(_streak.currentStreak);
    final stageIndex = plantStages.indexOf(stage);
    final nextStage =
        stageIndex + 1 < plantStages.length ? plantStages[stageIndex + 1] : null;
    final daysToNext =
        nextStage != null ? nextStage.minStreak - _streak.currentStreak : 0;
    final stageProgress = plantProgress(_streak.currentStreak);
    final dailyProgress = _dailyGoal > 0
        ? (_feedCountToday / _dailyGoal).clamp(0.0, 1.0).toDouble()
        : (_feedCountToday > 0 ? 1.0 : 0.0);
    final estMin = (_feedCountToday * 1.5).round();
    final todayLine = _dailyGoal > 0
        ? '$_feedCountToday of $_dailyGoal cards read (~$estMin min est. reclaimed)'
        : '$_feedCountToday cards read (~$estMin min est. reclaimed)';

    return InsetCard(
      padding: const EdgeInsets.all(20),
      borderRadius: 22,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.primaryPale,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'STAGE ${stageIndex + 1} OF ${plantStages.length}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: palette.primary,
                    letterSpacing: 0.7,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const Spacer(),
              Row(
                mainAxisSize: MainAxisSize.min,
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
                    '${_streak.currentStreak} ${_streak.currentStreak == 1 ? 'day' : 'days'}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: palette.streakActive,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 18),
          GrowthRing(
            stageProgress: stageProgress,
            dailyProgress: dailyProgress,
            size: 136,
            strokeWidth: 9,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  CupertinoIcons.leaf_arrow_circlepath,
                  size: 28,
                  color: palette.primary,
                ),
                const SizedBox(height: 4),
                Text(
                  '${_streak.currentStreak}d',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                    height: 1.05,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            stage.name,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            stage.quote,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: palette.textSecondary,
              height: 1.4,
            ),
          ),
          if (nextStage != null) ...[
            const SizedBox(height: 8),
            Text(
              'Next: ${nextStage.name} in $daysToNext ${daysToNext == 1 ? 'day' : 'days'}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: palette.primary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Divider(height: 1, thickness: 0.5, color: palette.border),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                CupertinoIcons.clock,
                size: 14,
                color: palette.textTertiary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  "Today's learning: $todayLine",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: palette.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _ringLegend(palette, palette.primary, 'Stage'),
              const SizedBox(width: 16),
              _ringLegend(palette, palette.primaryLight, 'Daily goal'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ringLegend(AppPalette palette, Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: palette.textTertiary),
        ),
      ],
    );
  }

  Widget _weeklyActivityCard(AppPalette palette) {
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

    return InsetCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'THIS WEEK',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: palette.textTertiary,
                  letterSpacing: 0.9,
                ),
              ),
              const Spacer(),
              Text(
                '$activeCount / 7 days active',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: activeCount > 0 ? palette.primary : palette.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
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
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: day.active
                              ? palette.primary
                              : day.isFuture
                                  ? palette.bg
                                  : palette.border.withValues(alpha: 0.45),
                          border: day.isToday && !day.active
                              ? Border.all(color: palette.primary, width: 1.5)
                              : null,
                        ),
                        child: day.active
                            ? Icon(
                                CupertinoIcons.checkmark,
                                size: 15,
                                color: palette.onPrimary,
                              )
                            : day.isToday
                                ? Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: palette.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  )
                                : null,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        day.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              day.isToday ? FontWeight.w700 : FontWeight.w500,
                          color: day.isToday
                              ? palette.primary
                              : palette.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatBox(
    AppPalette palette,
    String number,
    String label, {
    IconData? icon,
    VoidCallback? onTap,
  }) {
    return Expanded(
      child: InsetCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        borderRadius: 16,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    number,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: palette.primary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (icon != null)
              Icon(
                icon,
                size: 16,
                color: onTap != null ? palette.primary : palette.textTertiary,
              ),
          ],
        ),
      ),
    );
  }

  Widget _pillarMasteryCard(AppPalette palette) {
    final completedSet = _completedIds.toSet();
    final entries = categoryMeta.values.toList();

    return InsetCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      borderRadius: 20,
      child: Column(
        children: [
          for (int i = 0; i < entries.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            _pillarMasteryRow(palette, entries[i], completedSet),
          ],
        ],
      ),
    );
  }

  Widget _pillarMasteryRow(
    AppPalette palette,
    CategoryMeta meta,
    Set<String> completedSet,
  ) {
    final pillarLessons =
        allLessons.where((l) => l.category == meta.id).toList();
    final total = pillarLessons.length;
    final done = pillarLessons.where((l) => completedSet.contains(l.id)).length;
    final ratio = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0).toDouble();
    final accent = meta.accentFor(palette.isDark);
    final bg = meta.bgFor(palette.isDark);

    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(meta.icon, size: 13, color: accent),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                meta.shortLabel,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                ),
              ),
            ),
            Text(
              '$done/$total',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: palette.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 6,
            backgroundColor: palette.border,
            valueColor: AlwaysStoppedAnimation<Color>(accent),
          ),
        ),
      ],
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
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 108),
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
                            'One small root at a time.',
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
                          color: palette.textPrimary,
                        ),
                        onPressed: _openPreferences,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                // Large GrowthRing Header + Today's learning line
                _growthHeaderCard(palette),
                const SizedBox(height: 14),
                // Honest 7-day activity row
                _weeklyActivityCard(palette),
                const SizedBox(height: 14),
                // Stats 2x2 grid including tappable Saved for later
                Row(
                  children: [
                    _buildStatBox(
                      palette,
                      '${_streak.currentStreak}',
                      'Streak',
                      icon: CupertinoIcons.flame_fill,
                    ),
                    const SizedBox(width: 10),
                    _buildStatBox(
                      palette,
                      '${_streak.longestStreak}',
                      'Longest',
                      icon: CupertinoIcons.star_fill,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _buildStatBox(
                      palette,
                      '${_completedIds.length}',
                      'Done',
                      icon: CupertinoIcons.checkmark_circle_fill,
                    ),
                    const SizedBox(width: 10),
                    _buildStatBox(
                      palette,
                      '$savedCount',
                      'Saved for later',
                      icon: CupertinoIcons.chevron_right,
                      onTap: () {
                        if (widget.onOpenSaved != null) {
                          widget.onOpenSaved!();
                        } else {
                          widget.onNavigateTab(2);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                // Pillar mastery bars
                _sectionLabel(palette, 'PILLAR MASTERY'),
                const SizedBox(height: 10),
                _pillarMasteryCard(palette),
                const SizedBox(height: 24),
                // Completed lessons history
                _sectionLabel(palette, 'LESSONS COMPLETED'),
                const SizedBox(height: 10),
                if (completedLessons.isEmpty)
                  InsetCard(
                    padding: const EdgeInsets.all(24),
                    borderRadius: 20,
                    child: SizedBox(
                      width: double.infinity,
                      child: Column(
                        children: [
                          Icon(
                            CupertinoIcons.leaf_arrow_circlepath,
                            size: 36,
                            color: palette.primary,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No lessons completed yet',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Take a minute today to complete your first lesson and plant your seed.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: palette.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: palette.primaryPale,
                              foregroundColor: palette.primary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () => widget.onNavigateTab(0),
                            child: const Text(
                              "Start Today's Lesson →",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: completedLessons.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final id = completedLessons[index];
                      final lesson = getLessonById(id);
                      final category = lesson?.category ?? 'other';

                      return InsetCard(
                        onTap: () async {
                          if (lesson != null) {
                            await Navigator.of(context).push(
                              CupertinoPageRoute(
                                builder: (_) => LessonScreen(lesson: lesson),
                              ),
                            );
                            _loadProgress();
                          }
                        },
                        padding: const EdgeInsets.all(14),
                        borderRadius: 16,
                        child: Row(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: palette.primaryPale,
                              ),
                              child: Icon(
                                CupertinoIcons.checkmark,
                                size: 13,
                                color: palette.primary,
                              ),
                            ),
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
                                      fontWeight: FontWeight.w600,
                                      color: palette.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  PillarChip(category: category, compact: true),
                                ],
                              ),
                            ),
                          ],
                        ),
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
    _nameController =
        TextEditingController(text: widget.initialProfile?.name ?? '');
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
      OnboardingData(
        focusArea: _focusArea,
        name: name.isEmpty ? null : name,
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  Widget _groupLabel(AppPalette palette, String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: palette.textTertiary,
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
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: palette.bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.border, width: 0.5),
      ),
      child: Row(
        children: [
          for (final opt in options)
            Expanded(
              child: PressableScale(
                onTap: () => onSelect(opt.value),
                borderRadius: BorderRadius.circular(9),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 36),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: opt.value == selected
                        ? palette.surface
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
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
                          ? palette.primary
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
    final selectedBg = meta?.bgFor(palette.isDark) ?? palette.primaryPale;
    final selectedFg = meta?.accentFor(palette.isDark) ?? palette.primary;

    return PressableScale(
      onTap: () => setState(() => _focusArea = value),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? selectedBg : palette.bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? selectedFg : palette.border,
            width: isSelected ? 1 : 0.5,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (meta != null) ...[
              Icon(
                meta.icon,
                size: 12,
                color: isSelected ? selectedFg : palette.textSecondary,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? selectedFg : palette.textSecondary,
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
        padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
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
              const SizedBox(height: 8),
              // Grouped Reading preferences
              _groupLabel(palette, 'READING'),
              InsetCard(
                padding: const EdgeInsets.all(14),
                borderRadius: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Daily Scroll Goal',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _segmentedRow<int>(
                      palette: palette,
                      options: _goalOptions,
                      selected: _dailyGoal,
                      onSelect: _selectDailyGoal,
                    ),
                    const SizedBox(height: 14),
                    Divider(height: 1, thickness: 0.5, color: palette.border),
                    const SizedBox(height: 14),
                    Text(
                      'Reading Theme',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _segmentedRow<String>(
                      palette: palette,
                      options: _themeOptions,
                      selected: _themeMode,
                      onSelect: _selectThemeMode,
                    ),
                    const SizedBox(height: 14),
                    Divider(height: 1, thickness: 0.5, color: palette.border),
                    const SizedBox(height: 14),
                    Text(
                      'Focus Pillar',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _focusPill(palette, 'All', 'all', null),
                        for (final meta in categoryMeta.values)
                          _focusPill(palette, meta.shortLabel, meta.id, meta),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Grouped Profile
              _groupLabel(palette, 'PROFILE'),
              InsetCard(
                padding: const EdgeInsets.all(14),
                borderRadius: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Display Name',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _nameController,
                      maxLength: 32,
                      style: TextStyle(fontSize: 14, color: palette.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Your first name (optional)',
                        hintStyle: TextStyle(color: palette.textTertiary),
                        filled: true,
                        fillColor: palette.bg,
                        counterText: '',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              BorderSide(color: palette.border, width: 0.5),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              BorderSide(color: palette.border, width: 0.5),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              BorderSide(color: palette.primary, width: 1.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Grouped Data actions
              _groupLabel(palette, 'DATA'),
              InsetCard(
                onTap: _confirmResetProgress,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                borderRadius: 16,
                child: Row(
                  children: [
                    Icon(
                      CupertinoIcons.trash,
                      size: 18,
                      color: palette.error,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Reset Local Progress',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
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
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _saving ? null : _save,
                  child: const Text(
                    'Save',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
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
