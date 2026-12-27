import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../data/lessons.dart';
import '../models/lesson.dart';
import '../services/storage_service.dart';
import '../widgets/ios_components.dart';
import '../widgets/plant_visual.dart';
import 'lesson_screen.dart';

class ProgressScreen extends StatefulWidget {
  final Function(int) onNavigateTab;

  const ProgressScreen({super.key, required this.onNavigateTab});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  UserStreak _streak =
      UserStreak(userId: 'local', currentStreak: 0, longestStreak: 0);
  List<String> _completedIds = [];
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
    final profile = await StorageService.getOnboardingData();
    if (mounted) {
      setState(() {
        _streak = streak;
        _completedIds = completed;
        _profile = profile;
      });
    }
  }

  Future<void> _openPreferences() async {
    final palette = context.palette;
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      builder: (_) => _PreferencesSheet(initial: _profile),
    );
    _loadProgress();
  }

  Widget _buildStatBox(AppPalette palette, String number, String label) {
    return Expanded(
      child: InsetCard(
        padding: const EdgeInsets.symmetric(vertical: 14),
        borderRadius: 16,
        child: Column(
          children: [
            Text(
              number,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: palette.primary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: palette.textTertiary,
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
          onRefresh: _loadProgress,
          color: palette.primary,
          backgroundColor: palette.surface,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 104),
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
                    IconButton(
                      tooltip: 'Preferences',
                      icon: Icon(
                        CupertinoIcons.gear,
                        color: palette.textPrimary,
                      ),
                      onPressed: _openPreferences,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Plant Growth Visual
                PlantVisual(streak: _streak.currentStreak),
                const SizedBox(height: 20),
                // Stats Grid
                Row(
                  children: [
                    _buildStatBox(
                      palette,
                      '${_streak.currentStreak}',
                      'Current Streak',
                    ),
                    const SizedBox(width: 8),
                    _buildStatBox(
                      palette,
                      '${_streak.longestStreak}',
                      'Best Streak',
                    ),
                    const SizedBox(width: 8),
                    _buildStatBox(
                      palette,
                      '${_completedIds.length}',
                      'Completed',
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                // History
                Text(
                  'LESSONS COMPLETED',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: palette.textTertiary,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 12),
                if (_completedIds.isEmpty)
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
                              'Start Today\'s Lesson →',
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
                    itemCount: _completedIds.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final id = _completedIds[index];
                      final lesson = getLessonById(id);
                      final category = lesson?.category ?? 'other';

                      return InsetCard(
                        onTap: () async {
                          if (lesson != null) {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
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

class _PreferencesSheet extends StatefulWidget {
  final OnboardingData? initial;

  const _PreferencesSheet({this.initial});

  @override
  State<_PreferencesSheet> createState() => _PreferencesSheetState();
}

class _PreferencesSheetState extends State<_PreferencesSheet> {
  late final TextEditingController _nameController;
  late String _focusArea;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initial?.name ?? '');
    _focusArea = widget.initial?.focusArea ?? 'all';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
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
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Preferences',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Name',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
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
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: palette.border, width: 0.5),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: palette.border, width: 0.5),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: palette.primary, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'What do you want to scroll?',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _focusPill(palette, 'All topics', 'all', null),
                for (final meta in categoryMeta.values)
                  _focusPill(palette, meta.shortLabel, meta.id, meta),
              ],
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
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _saving ? null : _save,
                child: const Text(
                  'Save',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
