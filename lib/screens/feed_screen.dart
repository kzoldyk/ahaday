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

/// Brightens empty progress tracks in dark mode so they stay visible.
Color _trackColor(AppPalette palette) {
  if (!palette.isDark) return palette.border;
  return Color.lerp(palette.border, palette.textSecondary, 0.5)!;
}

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
  List<ActionPin> _actionPins = const [];

  // Cards whose swipe has already been counted today in this session.
  final Set<String> _countedCardIds = {};

  int _ownWriteDepth = 0;
  Future<void> _writeQueue = Future.value();

  bool get _isSyncingOwnWrite => _ownWriteDepth > 0;

  /// Runs storage writes one at a time so rapid swipes cannot interleave
  /// increments and leave the local counter behind what was persisted.
  Future<void> _serializeWrite(Future<void> Function() action) {
    final next = _writeQueue.then((_) async {
      _ownWriteDepth++;
      try {
        await action();
      } finally {
        _ownWriteDepth--;
      }
    });
    _writeQueue = next.then((_) {}, onError: (_) {});
    return next;
  }

  static const List<({String id, String label, IconData icon})> _filters = [
    (id: 'all', label: 'For You', icon: CupertinoIcons.sparkles),
    (id: 'saved', label: 'Saved', icon: CupertinoIcons.bookmark),
    (id: 'health', label: 'Health', icon: CupertinoIcons.heart),
    (id: 'communication', label: 'People', icon: CupertinoIcons.chat_bubble_2),
    (id: 'money', label: 'Money', icon: CupertinoIcons.creditcard),
    (id: 'life', label: 'Life', icon: CupertinoIcons.compass),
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
    final pins = await StorageService.getActionPins();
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
        ...pool.where(
          (i) => i.kind == FeedItemKind.quickBite && i.scriptText != null,
        ),
        ...pool.where(
          (i) => i.kind == FeedItemKind.quickBite && i.scriptText == null,
        ),
      ];
      if (quickFirst.isNotEmpty) {
        pool = _interleaveQuickReset(quickFirst);
      }
    }

    if (!mounted) return;
    setState(() {
      _completedIds = completed;
      _savedIds = saved;
      _actionPins = pins;
      final previousGoal = _dailyGoal;
      _dailyGoal = goal;
      _feedCountToday = feedToday;
      if (initial) {
        _sessionCap = widget.quickReset ? 3 : goal;
        _showCheckpoint =
            !widget.quickReset && _sessionCap > 0 && feedToday >= _sessionCap;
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
    final maxLen = [
      myths.length,
      scripts.length,
      rest.length,
    ].reduce((a, b) => a > b ? a : b);
    for (int i = 0; i < maxLen; i++) {
      if (i < myths.length) out.add(myths[i]);
      if (i < scripts.length) out.add(scripts[i]);
      if (i < rest.length) out.add(rest[i]);
    }
    return out;
  }

  bool get _capEnabled => _sessionCap > 0;

  int get _progressCurrent =>
      widget.quickReset ? _quickResetRead : _feedCountToday;

  int get _cardsAllowedInView {
    if (_pool.isEmpty) return 0;
    if (!_capEnabled) return _pool.length;
    final remaining = _sessionCap - _progressCurrent;
    if (remaining <= 0) return 0;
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final f in _filters)
                      PressableScale(
                        onTap: () => Navigator.of(sheetContext).pop(f.id),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: _categoryFilter == f.id
                                ? palette.primary
                                : palette.bg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _categoryFilter == f.id
                                  ? palette.primary
                                  : palette.border,
                              width: 0.5,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                f.icon,
                                size: 14,
                                color: _categoryFilter == f.id
                                    ? palette.onPrimary
                                    : palette.textSecondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                f.label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: _categoryFilter == f.id
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: _categoryFilter == f.id
                                      ? palette.onPrimary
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
    _ownWriteDepth++;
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
      _ownWriteDepth--;
    }
  }

  /// Counts each card at most once per session as the user swipes past it.
  ///
  /// Swiping to a new card counts the cards left behind, so going back does
  /// not double-count and a fast fling still counts every skipped card.
  Future<void> _recordCardsSeen(List<FeedItem> items) {
    final fresh = <FeedItem>[];
    for (final item in items) {
      if (_countedCardIds.add(item.id)) {
        fresh.add(item);
      }
    }
    if (fresh.isEmpty) return Future.value();
    return _serializeWrite(() async {
      var nextCount = await StorageService.getFeedCountToday();
      for (var i = 0; i < fresh.length; i++) {
        nextCount = await StorageService.incrementFeedCountToday();
      }
      if (!mounted) return;
      setState(() {
        _feedCountToday = nextCount;
        if (widget.quickReset) {
          _quickResetRead += fresh.length;
        }
        final reachedCap = _capEnabled && _progressCurrent >= _sessionCap;
        if (reachedCap) {
          _showCheckpoint = true;
        }
      });
    });
  }

  Future<void> _markGotIt(FeedItem item) {
    if (_completedIds.contains(item.id)) return Future.value();
    final alreadyCounted = _countedCardIds.contains(item.id);
    if (!alreadyCounted) {
      _countedCardIds.add(item.id);
    }
    return _serializeWrite(() async {
      int? nextCount;
      if (!alreadyCounted) {
        nextCount = await StorageService.incrementFeedCountToday();
      }
      await StorageService.markLessonCompleted(item.id);
      if (!mounted) return;
      setState(() {
        _completedIds = {..._completedIds, item.id};
        if (nextCount != null) {
        _feedCountToday = nextCount;
        if (widget.quickReset) {
          _quickResetRead += 1;
        }
        }
        final reachedCap = _capEnabled && _progressCurrent >= _sessionCap;
        if (reachedCap) {
          _showCheckpoint = true;
        }
      });
    });
  }

  bool _isItemPinned(FeedItem item) {
    final target = item.lessonId ?? item.id;
    return _actionPins.any((p) => p.lessonId == target);
  }

  Future<void> _openPinActionSheet(FeedItem item) async {
    final palette = context.palette;
    final reduce = shouldReduceMotion(context);
    final suggestion = item.takeaway.trim().isNotEmpty
        ? item.takeaway.trim()
        : item.hook.trim();
    final savedText = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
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
      builder: (_) => PinActionSheet(suggestion: suggestion, reflection: ''),
    );
    if (savedText == null || savedText.trim().isEmpty) return;
    _ownWriteDepth++;
    try {
      await StorageService.addActionPin(
        savedText.trim(),
        lessonId: item.lessonId ?? item.id,
      );
      final pins = await StorageService.getActionPins();
      if (!mounted) return;
      setState(() => _actionPins = pins);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Pinned to Try This Week on Today.',
            style: TextStyle(color: palette.onPrimary),
          ),
          backgroundColor: palette.primary,
          duration: const Duration(milliseconds: 1600),
        ),
      );
    } finally {
      _ownWriteDepth--;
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
    await Navigator.of(
      context,
    ).push(CupertinoPageRoute(builder: (_) => LessonScreen(lesson: lesson)));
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
        bottom: canClose,
        child: Column(
          children: [
            _buildTopBar(palette, canClose),
            Divider(height: 1, thickness: 0.5, color: palette.border),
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
      padding: const EdgeInsets.fromLTRB(20, 10, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                if (_capEnabled) ...[
                  SizedBox(
                    width: 48,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 3.5,
                        backgroundColor: _trackColor(palette),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          palette.accent,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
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
          if (!widget.quickReset)
            PressableScale(
              onTap: _openFilterSheet,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                constraints: const BoxConstraints(minHeight: 36),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(8),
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
                      size: 11,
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
    final itemCount = _capEnabled ? allowed + 1 : _pool.length;

    return PageView.builder(
      controller: _pageController,
      scrollDirection: Axis.vertical,
      itemCount: itemCount,
      onPageChanged: _onPageChanged,
      itemBuilder: (context, index) {
        if (_capEnabled && index >= allowed) {
          return _buildCheckpointCard(palette);
        }
        final item = _pool[index];
        return _buildFeedCard(palette, item, index == 0 && !_hasSwiped);
      },
    );
  }

  void _onPageChanged(int index) {
    final previous = _currentPage;
    if (index > previous) {
      final end = index < _pool.length ? index : _pool.length;
      if (previous < end) {
        _recordCardsSeen(_pool.sublist(previous, end));
      }
    }
    setState(() {
      if (!_hasSwiped && index > 0) {
        _hasSwiped = true;
      }
      _currentPage = index;
    });
  }

  Widget _buildFeedCard(AppPalette palette, FeedItem item, bool showSwipeHint) {
    final isSaved = _savedIds.contains(item.id);
    final isDone = _completedIds.contains(item.id);
    final isMyth = item.kind == FeedItemKind.mythFact && item.isTrue != null;
    final mythAnswered = _mythGuesses.containsKey(item.id);
    final hasScript = item.scriptText != null && item.scriptText!.isNotEmpty;
    final copied = _copiedItemId == item.id;
    // When docked above the tab bar, keep the action row light so it does not
    // stack as a second heavy bar on top of the navigation.
    final compactBar = !widget.quickReset && !Navigator.of(context).canPop();

    return Column(
      children: [
        // Top-aligned editorial reading region (no dead vertical bands)
        Expanded(
          child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Quiet metadata row
                      Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          PillarChip(category: item.category, compact: true),
                          if (isMyth)
                            Text(
                              'Myth or Fact',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: palette.textSecondary,
                              ),
                            )
                          else if (item.kind == FeedItemKind.lesson)
                            Text(
                              'Deep read',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: palette.textSecondary,
                              ),
                            ),
                          Text(
                            '${item.estimatedSeconds} sec',
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.textTertiary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      // Headline
                      Text(
                        item.hook,
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          height: 1.24,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      // Myth/Fact interactive block OR bullet lines
                      if (isMyth)
                        _buildMythFactBlock(palette, item)
                      else if (item.bullets.isNotEmpty)
                        _buildBulletsBlock(palette, item),
                      // Optional copyable script block (hidden for unanswered myths)
                      if (hasScript && (!isMyth || mythAnswered)) ...[
                        const SizedBox(height: 20),
                        _buildScriptBlock(palette, item),
                      ],
                      // Takeaway: ALWAYS hidden until after tap on Myth/Fact cards!
                      if (!isMyth || mythAnswered) ...[
                        const SizedBox(height: 24),
                        Divider(height: 1, thickness: 0.5, color: palette.border),
                        const SizedBox(height: 16),
                        Text(
                          'Key takeaway',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: palette.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          item.takeaway,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            height: 1.42,
                            color: palette.textPrimary,
                          ),
                        ),
                        if (item.lessonId != null) ...[
                          const SizedBox(height: 16),
                          GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _openFullLesson(item),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Read full lesson',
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
                            ),
                          ),
                        ],
                      ],
                      if (showSwipeHint) ...[
                        const SizedBox(height: 28),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              CupertinoIcons.chevron_up,
                              size: 12,
                              color: palette.textTertiary,
                            ),
                            const SizedBox(width: 5),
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
          ),
        // Horizontal bottom action bar. The docked tab bar already draws the
        // hairline below, so avoid a second divider and keep the row compact.
        if (!compactBar)
        Divider(height: 1, thickness: 0.5, color: palette.border),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 8,
            vertical: compactBar ? 2 : 4,
          ),
          child: Row(
            children: [
              Expanded(
                child: _bottomAction(
                  palette: palette,
                  tooltip: isSaved ? 'Remove bookmark' : 'Bookmark',
                  icon: isSaved
                      ? CupertinoIcons.bookmark_fill
                      : CupertinoIcons.bookmark,
                  label: isSaved ? 'Saved' : 'Save',
                  color: isSaved ? palette.primary : palette.textSecondary,
                  compact: compactBar,
                  onTap: () => _toggleBookmark(item),
                ),
              ),
              Expanded(
                child: _bottomAction(
                  palette: palette,
                  tooltip: isDone ? 'Completed' : 'Got it',
                  icon: isDone
                      ? CupertinoIcons.checkmark_circle_fill
                      : CupertinoIcons.checkmark_circle,
                  label: isDone ? 'Done' : 'Got it',
                  color: isDone ? palette.accent : palette.textSecondary,
                  compact: compactBar,
                  onTap: () => _markGotIt(item),
                ),
              ),
              if (hasScript && (!isMyth || mythAnswered))
                Expanded(
                  child: _bottomAction(
                    palette: palette,
                    tooltip: copied ? 'Copied script' : 'Copy script',
                    icon: copied
                        ? CupertinoIcons.checkmark
                        : CupertinoIcons.doc_on_doc,
                    label: copied ? 'Copied' : 'Copy',
                    color: copied ? palette.accent : palette.textSecondary,
                    compact: compactBar,
                    onTap: () => _copyScript(item),
                  ),
                ),
              Expanded(
                child: _bottomAction(
                  palette: palette,
                  tooltip: _isItemPinned(item) ? 'Action pinned' : 'Add action',
                  icon: _isItemPinned(item)
                      ? CupertinoIcons.flag_fill
                      : CupertinoIcons.flag,
                  label: _isItemPinned(item) ? 'Pinned' : 'Pin',
                  color: _isItemPinned(item)
                      ? palette.accent
                      : palette.textSecondary,
                  compact: compactBar,
                  onTap: () => _openPinActionSheet(item),
                ),
              ),
              Expanded(
                child: _bottomAction(
                  palette: palette,
                  tooltip: 'Share',
                  icon: CupertinoIcons.share,
                  label: 'Share',
                  color: palette.textSecondary,
                  compact: compactBar,
                  onTap: () => _shareItem(item),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bottomAction({
    required AppPalette palette,
    required String tooltip,
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    bool compact = false,
  }) {
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: tooltip,
      child: PressableScale(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: 44,
            minHeight: compact ? 40 : 48,
          ),
          child: compact
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 17, color: color),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 19, color: color),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBulletsBlock(AppPalette palette, FeedItem item) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final bullet in item.bullets)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 9),
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.textTertiary,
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
                      height: 1.5,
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

    Widget choiceButton({required String label, required bool representsTrue}) {
      final isChosen = answered && guess == representsTrue;
      final isRightChoice = answered && correctAnswer == representsTrue;

      // In dark mode the raw surface and hairline border vanish against the
      // page, so lift the fill and outline enough to read as tappable buttons.
      Color bg = palette.isDark
          ? Color.lerp(palette.surface, palette.textSecondary, 0.12)!
          : palette.surface;
      Color border = palette.isDark
          ? Color.lerp(palette.border, palette.textSecondary, 0.55)!
          : palette.border;
      Color fg = palette.textPrimary;
      IconData? stateIcon;

      if (answered && isRightChoice) {
        bg = palette.successBg;
        border = palette.accent;
        fg = palette.accent;
        stateIcon = CupertinoIcons.checkmark_circle_fill;
      } else if (isChosen && !isRightChoice) {
        bg = palette.errorBg;
        border = palette.error;
        fg = palette.error;
        stateIcon = CupertinoIcons.xmark_circle_fill;
      }

      return Expanded(
        child: PressableScale(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _mythGuesses[item.id] = representsTrue);
          },
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: 50),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: border,
                width: (isChosen || isRightChoice) ? 1.4 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (stateIcon != null) ...[
                  Icon(stateIcon, size: 16, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
              label,
              style: TextStyle(
                fontSize: 15,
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            choiceButton(label: 'Myth', representsTrue: false),
            const SizedBox(width: 12),
            choiceButton(label: 'Fact', representsTrue: true),
          ],
        ),
        AnimatedSize(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 200),
          curve: kEaseOut,
          alignment: Alignment.topCenter,
          child: answered
              ? Padding(
                  padding: const EdgeInsets.only(top: 18),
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
                            color: gotRight ? palette.accent : palette.error,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            gotRight ? 'Correct' : 'Not quite',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: gotRight ? palette.accent : palette.error,
                            ),
                          ),
                        ],
                      ),
                      if (item.verdict != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          item.verdict!,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.48,
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildScriptBlock(AppPalette palette, FeedItem item) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(left: 14, top: 4, bottom: 4),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: palette.primary, width: 2)),
        ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Say this',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: palette.textTertiary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '"${item.scriptText!}"',
            style: TextStyle(
              fontSize: 16,
              fontStyle: FontStyle.italic,
              height: 1.45,
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckpointCard(AppPalette palette) {
    final count = widget.quickReset ? _quickResetRead : _feedCountToday;
    final learned = count > 0 ? count : _sessionCap;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              CupertinoIcons.checkmark_circle_fill,
              size: 40,
              color: palette.accent,
            ),
            const SizedBox(height: 18),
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
              '$learned ${learned == 1 ? 'card' : 'cards'} read today.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: palette.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 28),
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
                onPressed: _handleDoneForToday,
                child: const Text(
                  'Done for today',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.textPrimary,
                  side: BorderSide(color: palette.border, width: 0.75),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: _extendSessionCap,
                child: const Text(
                  '+3 more',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
          ],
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
              isSaved
                  ? CupertinoIcons.bookmark
                  : CupertinoIcons.rectangle_stack,
              size: 36,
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
                  ? 'Tap Save on any card in the feed to keep it handy.'
                  : 'Switch back to For You to keep reading.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: palette.textSecondary),
              ),
            const SizedBox(height: 18),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: palette.primary,
                foregroundColor: palette.onPrimary,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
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
