import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../constants/colors.dart';
import '../constants/motion.dart';
import '../data/lessons.dart';
import '../models/feed_item.dart';
import '../models/lesson.dart';
import '../services/storage_service.dart';
import '../widgets/ios_components.dart';
import 'lesson_screen.dart';

class FeedScreen extends StatefulWidget {
  final bool quickReset;
  final String initialFilter;
  final VoidCallback? onDoneForToday;

  const FeedScreen({
    super.key,
    this.quickReset = false,
    this.initialFilter = 'all',
    this.onDoneForToday,
  });

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  final PageController _pageController = PageController();

  List<FeedItem> _pool = const [];
  Set<String> _completedIds = {};
  Set<String> _savedIds = {};
  late String _categoryFilter;

  int _dailyGoal = StorageService.defaultDailyGoal;
  int _feedCountToday = 0;
  int _sessionCap = StorageService.defaultDailyGoal;
  int _quickResetRead = 0;
  int _currentPage = 0;
  bool _hasSwiped = false;
  bool _loading = true;
  bool _showCheckpoint = false;

  // Per-card local interaction state.
  final Map<String, bool> _mythGuesses = {};
  String? _copiedItemId;

  bool _isSyncingOwnWrite = false;

  static const List<({String id, String label, IconData icon})> _filters = [
    (id: 'all', label: 'For You', icon: CupertinoIcons.sparkles),
    (id: 'saved', label: 'Saved', icon: CupertinoIcons.bookmark_fill),
    (id: 'health', label: 'Health', icon: CupertinoIcons.heart_fill),
    (id: 'communication', label: 'People', icon: CupertinoIcons.chat_bubble_2_fill),
    (id: 'money', label: 'Money', icon: CupertinoIcons.creditcard_fill),
    (id: 'life', label: 'Life', icon: CupertinoIcons.leaf_arrow_circlepath),
  ];

  @override
  void initState() {
    super.initState();
    _categoryFilter = widget.initialFilter;
    StorageService.revision.addListener(_onRevision);
    _loadData(initial: true);
  }

  @override
  void dispose() {
    StorageService.revision.removeListener(_onRevision);
    _pageController.dispose();
    super.dispose();
  }

  void _onRevision() {
    if (_isSyncingOwnWrite) return;
    _loadData(initial: false);
  }

  Future<void> _loadData({required bool initial}) async {
    final profile = await StorageService.getOnboardingData();
    final completed = (await StorageService.getCompletedLessonIds()).toSet();
    final saved = (await StorageService.getSavedLessonIds()).toSet();
    final goal = await StorageService.getDailyGoal();
    final feedToday = await StorageService.getFeedCountToday();
    final focus = profile?.focusArea ?? 'all';
    final today = StorageService.todayKey();

    var pool = buildFeedPool(
      completedIds: completed,
      focusArea: focus,
      dateKey: today,
      categoryFilter: _categoryFilter,
      savedIds: saved,
    );

    if (widget.quickReset) {
      final quickFirst = [
        ...pool.where((i) => i.kind == FeedItemKind.mythFact),
        ...pool.where((i) => i.kind == FeedItemKind.quickBite && i.scriptText != null),
        ...pool.where((i) => i.kind == FeedItemKind.quickBite && i.scriptText == null),
      ];
      if (quickFirst.isNotEmpty) {
        pool = _interleaveQuickReset(quickFirst);
      }
    }

    if (!mounted) return;
    setState(() {
      _completedIds = completed;
      _savedIds = saved;
      final previousGoal = _dailyGoal;
      _dailyGoal = goal;
      _feedCountToday = feedToday;
      if (initial) {
        _sessionCap = widget.quickReset ? 3 : goal;
        _showCheckpoint = !widget.quickReset &&
            _sessionCap > 0 &&
            feedToday >= _sessionCap;
      } else if (!widget.quickReset && goal != previousGoal) {
        _sessionCap = goal;
      }
      _pool = pool;
      _loading = false;
    });
  }

  List<FeedItem> _interleaveQuickReset(List<FeedItem> items) {
    final myths = items.where((i) => i.kind == FeedItemKind.mythFact).toList();
    final scripts = items
        .where((i) => i.kind == FeedItemKind.quickBite && i.scriptText != null)
        .toList();
    final rest = items
        .where((i) => i.kind == FeedItemKind.quickBite && i.scriptText == null)
        .toList();
    final out = <FeedItem>[];
    final maxLen = [myths.length, scripts.length, rest.length]
        .reduce((a, b) => a > b ? a : b);
    for (int i = 0; i < maxLen; i++) {
      if (i < myths.length) out.add(myths[i]);
      if (i < scripts.length) out.add(scripts[i]);
      if (i < rest.length) out.add(rest[i]);
    }
    return out;
  }

  bool get _capEnabled => _sessionCap > 0;

  int get _progressCurrent => widget.quickReset ? _quickResetRead : _feedCountToday;

  int get _cardsAllowedInView {
    if (_pool.isEmpty) return 0;
    if (!_capEnabled) return _pool.length;
    final remaining = _sessionCap - _progressCurrent;
    if (remaining <= 0) return 0;
    // Allow viewing current card plus remaining session allowance.
    final desired = _currentPage + remaining;
    return desired.clamp(1, _pool.length).toInt();
  }

  String _labelForFilter(String id) {
    for (final f in _filters) {
      if (f.id == id) return f.label;
    }
    return 'For You';
  }

  Future<void> _selectFilter(String id) async {
    if (id == _categoryFilter) return;
    setState(() {
      _categoryFilter = id;
      _currentPage = 0;
      _showCheckpoint = false;
      _loading = true;
    });
    await _loadData(initial: false);
    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
  }

  Future<void> _openFilterSheet() async {
    final palette = context.palette;
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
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
                const SizedBox(height: 16),
                Text(
                  'Filter feed',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in _filters)
                      PressableScale(
                        onTap: () => Navigator.of(sheetContext).pop(f.id),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: _categoryFilter == f.id
                                ? palette.primaryPale
                                : palette.bg,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _categoryFilter == f.id
                                  ? palette.primary
                                  : palette.border,
                              width: _categoryFilter == f.id ? 1 : 0.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                f.icon,
                                size: 14,
                                color: _categoryFilter == f.id
                                    ? palette.primary
                                    : palette.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                f.label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: _categoryFilter == f.id
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: _categoryFilter == f.id
                                      ? palette.primary
                                      : palette.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    if (selected != null) {
      await _selectFilter(selected);
    }
  }

  Future<void> _toggleBookmark(FeedItem item) async {
    _isSyncingOwnWrite = true;
    try {
      final nowSaved = await StorageService.toggleSavedLesson(item.id);
      if (!mounted) return;
      setState(() {
        if (nowSaved) {
          _savedIds = {..._savedIds, item.id};
        } else {
          _savedIds = Set<String>.from(_savedIds)..remove(item.id);
        }
      });
    } finally {
      _isSyncingOwnWrite = false;
    }
  }

  Future<void> _markGotIt(FeedItem item) async {
    if (_completedIds.contains(item.id)) return;
    _isSyncingOwnWrite = true;
    try {
      await StorageService.markLessonCompleted(item.id);
      final nextCount = await StorageService.incrementFeedCountToday();
      if (!mounted) return;
      setState(() {
        _completedIds = {..._completedIds, item.id};
        _feedCountToday = nextCount;
        if (widget.quickReset) {
          _quickResetRead += 1;
        }
        final reachedCap = _capEnabled && _progressCurrent >= _sessionCap;
        if (reachedCap) {
          _showCheckpoint = true;
        }
      });
    } finally {
      _isSyncingOwnWrite = false;
    }
  }

  Future<void> _copyScript(FeedItem item) async {
    final script = item.scriptText;
    if (script == null || script.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: script));
    if (!mounted) return;
    setState(() => _copiedItemId = item.id);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted && _copiedItemId == item.id) {
        setState(() => _copiedItemId = null);
      }
    });
  }

  Future<void> _shareItem(FeedItem item) async {
    final text = StringBuffer()
      ..writeln(item.hook)
      ..writeln()
      ..writeln('Takeaway: ${item.takeaway}')
      ..write('\n- AhaDay (${item.source})');
    try {
      await SharePlus.instance.share(
        ShareParams(text: text.toString(), subject: item.title),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open the share sheet. Please try again.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _openFullLesson(FeedItem item) async {
    final lessonId = item.lessonId;
    if (lessonId == null) return;
    final Lesson? lesson = getLessonById(lessonId);
    if (lesson == null) return;
    await Navigator.of(context).push(
      CupertinoPageRoute(builder: (_) => LessonScreen(lesson: lesson)),
    );
    _loadData(initial: false);
  }

  void _handleDoneForToday() {
    if (widget.quickReset || Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }
    widget.onDoneForToday?.call();
  }

  void _extendSessionCap() {
    setState(() {
      _sessionCap += 3;
      _showCheckpoint = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final canClose = widget.quickReset || Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: palette.bg,
      body: SafeArea(
        bottom: widget.quickReset,
        child: Column(
          children: [
            _buildTopBar(palette, canClose),
            Expanded(
              child: _loading
                  ? Center(
                      child: CupertinoActivityIndicator(color: palette.primary),
                    )
                  : _showCheckpoint
                      ? _buildCheckpointCard(palette)
                      : _pool.isEmpty
                          ? _buildEmptyState(palette)
                          : _buildVerticalFeed(palette),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(AppPalette palette, bool canClose) {
    final current = _progressCurrent;
    final progress = _capEnabled && _sessionCap > 0
        ? (current / _sessionCap).clamp(0.0, 1.0).toDouble()
        : 0.0;
    final label = widget.quickReset
        ? '$current / $_sessionCap reset'
        : _capEnabled
            ? '$current / $_sessionCap today'
            : '$current today';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 16, 8),
      child: Row(
        children: [
          // Daily progress indicator + label
          Expanded(
            child: Row(
              children: [
                if (_capEnabled) ...[
                  SizedBox(
                    width: 56,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        backgroundColor: palette.border,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          palette.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: palette.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Filter pill
          if (!widget.quickReset)
            PressableScale(
              onTap: _openFilterSheet,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                constraints: const BoxConstraints(minHeight: 36),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: palette.border, width: 0.5),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _labelForFilter(_categoryFilter),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      CupertinoIcons.chevron_down,
                      size: 12,
                      color: palette.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          if (canClose) ...[
            const SizedBox(width: 4),
            SizedBox(
              width: 44,
              height: 44,
              child: IconButton(
                tooltip: 'Close',
                onPressed: _handleDoneForToday,
                icon: Icon(
                  CupertinoIcons.xmark,
                  size: 20,
                  color: palette.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVerticalFeed(AppPalette palette) {
    final allowed = _cardsAllowedInView;
    // Show checkpoint card as the page immediately after the allowed slice.
    final itemCount = _capEnabled ? allowed + 1 : _pool.length;

    return PageView.builder(
      controller: _pageController,
      scrollDirection: Axis.vertical,
      itemCount: itemCount,
      onPageChanged: (index) {
        if (!_hasSwiped && index > 0) {
          _hasSwiped = true;
        }
        setState(() => _currentPage = index);
      },
      itemBuilder: (context, index) {
        if (_capEnabled && index >= allowed) {
          return _buildCheckpointCard(palette);
        }
        final item = _pool[index];
        return _buildFeedCard(palette, item, index == 0 && !_hasSwiped);
      },
    );
  }

  Widget _buildFeedCard(AppPalette palette, FeedItem item, bool showSwipeHint) {
    final isSaved = _savedIds.contains(item.id);
    final isDone = _completedIds.contains(item.id);
    final bottomPad = widget.quickReset ? 24.0 : 100.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 4, 8, bottomPad),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Main card content
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Category + kind + read time
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            PillarChip(category: item.category, compact: true),
                            if (item.kind == FeedItemKind.mythFact)
                              _metaBadge(palette, 'Myth or Fact'),
                            if (item.kind == FeedItemKind.lesson)
                              _metaBadge(palette, 'Deep Read'),
                            Text(
                              '${item.estimatedSeconds} sec read',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: palette.textTertiary,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        // Hook headline
                        Text(
                          item.hook,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.4,
                            height: 1.22,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        // Myth/Fact interactive block OR bullet lines
                        if (item.kind == FeedItemKind.mythFact &&
                            item.isTrue != null)
                          _buildMythFactBlock(palette, item)
                        else if (item.bullets.isNotEmpty)
                          _buildBulletsBlock(palette, item),
                        // Optional copyable script block
                        if (item.scriptText != null &&
                            item.scriptText!.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _buildScriptBlock(palette, item),
                        ],
                        const SizedBox(height: 20),
                        // Bottom Key Takeaway strip
                        InsetCard(
                          padding: const EdgeInsets.all(14),
                          borderRadius: 16,
                          backgroundColor: palette.primaryPale,
                          borderColor: palette.primaryLight.withValues(alpha: 0.45),
                          borderWidth: 0.5,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'KEY TAKEAWAY',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                  color: palette.primary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.takeaway,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  height: 1.38,
                                  color: palette.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Bottom action row: Read full lesson + Source hint
                        Row(
                          children: [
                            if (item.lessonId != null)
                              PressableScale(
                                onTap: () => _openFullLesson(item),
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  constraints: const BoxConstraints(minHeight: 40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.surface,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: palette.border,
                                      width: 0.5,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Read full lesson',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: palette.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(
                                        CupertinoIcons.chevron_right,
                                        size: 13,
                                        color: palette.primary,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (showSwipeHint) ...[
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Icon(
                                CupertinoIcons.chevron_up,
                                size: 13,
                                color: palette.textTertiary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Swipe up for next',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: palette.textTertiary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 6),
          // Right-side minimal vertical action rail (44x44pt+ targets)
          Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _railButton(
                palette: palette,
                tooltip: isSaved ? 'Remove bookmark' : 'Bookmark',
                icon: isSaved
                    ? CupertinoIcons.bookmark_fill
                    : CupertinoIcons.bookmark,
                active: isSaved,
                label: isSaved ? 'Saved' : 'Save',
                onTap: () => _toggleBookmark(item),
              ),
              const SizedBox(height: 10),
              _railButton(
                palette: palette,
                tooltip: isDone ? 'Completed' : 'Got it',
                icon: isDone
                    ? CupertinoIcons.checkmark_circle_fill
                    : CupertinoIcons.checkmark_circle,
                active: isDone,
                label: isDone ? 'Done' : 'Got it',
                onTap: () => _markGotIt(item),
              ),
              const SizedBox(height: 10),
              _railButton(
                palette: palette,
                tooltip: 'Share',
                icon: CupertinoIcons.share,
                active: false,
                label: 'Share',
                onTap: () => _shareItem(item),
              ),
              const SizedBox(height: 18),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metaBadge(AppPalette palette, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border, width: 0.5),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: palette.textSecondary,
        ),
      ),
    );
  }

  Widget _buildBulletsBlock(AppPalette palette, FeedItem item) {
    final accent = metaFor(item.category).accentFor(palette.isDark);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final bullet in item.bullets)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    bullet,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.45,
                      color: palette.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildMythFactBlock(AppPalette palette, FeedItem item) {
    final reduce = shouldReduceMotion(context);
    final guess = _mythGuesses[item.id];
    final answered = guess != null;
    final correctAnswer = item.isTrue!;
    final gotRight = answered && guess == correctAnswer;

    Widget choiceButton({
      required String label,
      required bool representsTrue,
    }) {
      final isChosen = answered && guess == representsTrue;
      final isRightChoice = answered && correctAnswer == representsTrue;

      Color bg = palette.surface;
      Color border = palette.border;
      Color fg = palette.textPrimary;

      if (answered && isRightChoice) {
        bg = palette.successBg;
        border = palette.primary;
        fg = palette.primary;
      } else if (isChosen && !isRightChoice) {
        bg = palette.errorBg;
        border = palette.error;
        fg = palette.error;
      }

      return Expanded(
        child: PressableScale(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _mythGuesses[item.id] = representsTrue);
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: border,
                width: (isChosen || isRightChoice) ? 1.2 : 0.5,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            choiceButton(label: 'Myth', representsTrue: false),
            const SizedBox(width: 10),
            choiceButton(label: 'Fact', representsTrue: true),
          ],
        ),
        AnimatedSize(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 220),
          curve: kEaseOut,
          alignment: Alignment.topCenter,
          child: answered
              ? Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: InsetCard(
                    padding: const EdgeInsets.all(14),
                    borderRadius: 16,
                    backgroundColor:
                        gotRight ? palette.successBg : palette.surface,
                    borderColor: gotRight ? palette.primaryLight : palette.border,
                    borderWidth: 0.75,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              gotRight
                                  ? CupertinoIcons.checkmark_circle_fill
                                  : CupertinoIcons.info_circle_fill,
                              size: 16,
                              color: gotRight ? palette.primary : palette.accent,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              gotRight ? 'Good call' : 'Quick correction',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: gotRight
                                    ? palette.primary
                                    : palette.accent,
                              ),
                            ),
                          ],
                        ),
                        if (item.verdict != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            item.verdict!,
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.42,
                              color: palette.textPrimary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildScriptBlock(AppPalette palette, FeedItem item) {
    final copied = _copiedItemId == item.id;
    return InsetCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 16,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'SAY THIS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: palette.textTertiary,
                ),
              ),
              const Spacer(),
              PressableScale(
                onTap: () => _copyScript(item),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: copied ? palette.primaryPale : palette.bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: copied ? palette.primary : palette.border,
                      width: 0.5,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        copied
                            ? CupertinoIcons.checkmark
                            : CupertinoIcons.doc_on_doc,
                        size: 13,
                        color: copied ? palette.primary : palette.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        copied ? 'Copied' : 'Copy',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color:
                              copied ? palette.primary : palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '"${item.scriptText!}"',
            style: TextStyle(
              fontSize: 15,
              fontStyle: FontStyle.italic,
              height: 1.42,
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _railButton({
    required AppPalette palette,
    required String tooltip,
    required IconData icon,
    required bool active,
    required String label,
    required VoidCallback onTap,
  }) {
    final fg = active ? palette.primary : palette.textSecondary;
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: tooltip,
      child: PressableScale(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 52),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? palette.primaryPale : palette.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: active ? palette.primaryLight : palette.border,
                    width: 0.5,
                  ),
                ),
                child: Icon(icon, size: 20, color: fg),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCheckpointCard(AppPalette palette) {
    final count = widget.quickReset ? _quickResetRead : _feedCountToday;
    final learned = count > 0 ? count : _sessionCap;
    final estMin = (learned * 1.5).round();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        16,
        24,
        widget.quickReset ? 28 : 112,
      ),
      child: Center(
        child: InsetCard(
          padding: const EdgeInsets.all(24),
          borderRadius: 24,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: palette.primaryPale,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  CupertinoIcons.checkmark_seal_fill,
                  size: 28,
                  color: palette.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'You learned $learned useful ${learned == 1 ? 'thing' : 'things'} today.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  height: 1.25,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '~$estMin min est. reclaimed from doomscrolling.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  color: palette.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 24),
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
                  onPressed: _handleDoneForToday,
                  child: const Text(
                    'Done for today',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.primary,
                    side: BorderSide(color: palette.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _extendSessionCap,
                  child: const Text(
                    '+3 more',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(AppPalette palette) {
    final isSaved = _categoryFilter == 'saved';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSaved ? CupertinoIcons.bookmark : CupertinoIcons.rectangle_stack,
              size: 40,
              color: palette.textTertiary,
            ),
            const SizedBox(height: 12),
            Text(
              isSaved ? 'No saved cards yet' : 'Nothing here right now',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isSaved
                  ? 'Tap Bookmark on any card in the feed to keep it handy.'
                  : 'Switch back to For You to keep scrolling.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: palette.primary,
                foregroundColor: palette.onPrimary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () => _selectFilter('all'),
              child: const Text('Back to For You'),
            ),
          ],
        ),
      ),
    );
  }
}
