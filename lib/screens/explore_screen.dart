import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants/colors.dart';
import '../constants/motion.dart';
import '../data/lessons.dart';
import '../data/quick_bites.dart';
import '../models/feed_item.dart';
import '../models/lesson.dart';
import '../services/storage_service.dart';
import '../widgets/ios_components.dart';
import 'feed_screen.dart';
import 'lesson_screen.dart';

class ExploreScreen extends StatefulWidget {
  final ValueNotifier<String>? categoryFilter;

  const ExploreScreen({super.key, this.categoryFilter});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'all';
  String _selectedTag = 'all';
  String _searchQuery = '';
  Set<String> _completedIds = {};
  Set<String> _savedIds = {};

  static const Set<String> _specialFilters = {'saved', 'scripts', 'myths'};

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.categoryFilter?.value ?? 'all';
    widget.categoryFilter?.addListener(_onExternalCategory);
    StorageService.revision.addListener(_onRevision);
    _loadProgress();
  }

  @override
  void dispose() {
    widget.categoryFilter?.removeListener(_onExternalCategory);
    StorageService.revision.removeListener(_onRevision);
    _searchController.dispose();
    super.dispose();
  }

  void _onRevision() {
    _loadProgress();
  }

  void _onExternalCategory() {
    final value = widget.categoryFilter?.value ?? 'all';
    if (!mounted || value == _selectedCategory) return;
    setState(() {
      _selectedCategory = value;
      _selectedTag = 'all';
      _searchQuery = '';
    });
    _searchController.clear();
  }

  Future<void> _loadProgress() async {
    final completed = await StorageService.getCompletedLessonIds();
    final saved = await StorageService.getSavedLessonIds();
    if (mounted) {
      setState(() {
        _completedIds = completed.toSet();
        _savedIds = saved.toSet();
      });
    }
  }

  Future<void> _toggleBookmark(String id) async {
    final nowSaved = await StorageService.toggleSavedLesson(id);
    if (!mounted) return;
    setState(() {
      if (nowSaved) {
        _savedIds = {..._savedIds, id};
      } else {
        _savedIds = Set<String>.from(_savedIds)..remove(id);
      }
    });
  }

  bool _lessonHasScript(Lesson lesson) {
    if (lesson.tags.any((t) => t.toLowerCase().contains('script'))) {
      return true;
    }
    return lesson.sections.any((s) {
      final heading = s.heading.toLowerCase();
      return heading.contains('script') ||
          heading.contains('words you can steal');
    });
  }

  bool _lessonHasMyth(Lesson lesson) {
    if (lesson.tags.any((t) => t.toLowerCase().contains('myth'))) {
      return true;
    }
    return lesson.sections.any((s) => s.heading.toLowerCase().contains('myth'));
  }

  bool _matchesQueryFeedItem(FeedItem item, String query) {
    if (query.isEmpty) return true;
    return item.title.toLowerCase().contains(query) ||
        item.hook.toLowerCase().contains(query) ||
        item.takeaway.toLowerCase().contains(query) ||
        item.bullets.any((b) => b.toLowerCase().contains(query)) ||
        (item.scriptText?.toLowerCase().contains(query) ?? false) ||
        (item.verdict?.toLowerCase().contains(query) ?? false);
  }

  bool _matchesQueryLesson(Lesson lesson, String query) {
    if (query.isEmpty) return true;
    return lesson.title.toLowerCase().contains(query) ||
        lesson.hook.toLowerCase().contains(query) ||
        lesson.takeaway.toLowerCase().contains(query) ||
        lesson.tags.any((tag) => tag.toLowerCase().contains(query));
  }

  List<String> _getAvailableTags() {
    if (_specialFilters.contains(_selectedCategory)) return const ['all'];
    final Set<String> tags = {};
    for (final lesson in allLessons) {
      if (_selectedCategory == 'all' || lesson.category == _selectedCategory) {
        tags.addAll(lesson.tags);
      }
    }
    return ['all', ...tags];
  }

  List<Lesson> _getFilteredLessons() {
    final query = _searchQuery.trim().toLowerCase();
    return allLessons.where((lesson) {
      final matchCategory =
          _selectedCategory == 'all' || lesson.category == _selectedCategory;
      final matchTag =
          _selectedTag == 'all' || lesson.tags.contains(_selectedTag);
      return matchCategory && matchTag && _matchesQueryLesson(lesson, query);
    }).toList();
  }

  List<FeedItem> _getFilteredQuickBites() {
    final query = _searchQuery.trim().toLowerCase();
    return quickBites.where((item) {
      final matchCategory =
          _selectedCategory == 'all' || item.category == _selectedCategory;
      // Tags belong to lessons; a tag filter narrows to lessons only.
      final matchTag = _selectedTag == 'all';
      return matchCategory && matchTag && _matchesQueryFeedItem(item, query);
    }).toList();
  }

  List<Object> _getSpecialEntries() {
    final query = _searchQuery.trim().toLowerCase();
    final entries = <Object>[];

    if (_selectedCategory == 'saved') {
      for (final item in quickBites) {
        if (_savedIds.contains(item.id) && _matchesQueryFeedItem(item, query)) {
          entries.add(item);
        }
      }
      for (final lesson in allLessons) {
        if (_savedIds.contains(lesson.id) &&
            _matchesQueryLesson(lesson, query)) {
          entries.add(lesson);
        }
      }
    } else if (_selectedCategory == 'scripts') {
      for (final item in quickBites) {
        final hasScript =
            item.scriptText != null && item.scriptText!.isNotEmpty;
        if (hasScript && _matchesQueryFeedItem(item, query)) {
          entries.add(item);
        }
      }
      for (final lesson in allLessons) {
        if (_lessonHasScript(lesson) && _matchesQueryLesson(lesson, query)) {
          entries.add(lesson);
        }
      }
    } else if (_selectedCategory == 'myths') {
      for (final item in quickBites) {
        if (item.kind == FeedItemKind.mythFact &&
            _matchesQueryFeedItem(item, query)) {
          entries.add(item);
        }
      }
      for (final lesson in allLessons) {
        if (_lessonHasMyth(lesson) && _matchesQueryLesson(lesson, query)) {
          entries.add(lesson);
        }
      }
    }

    return entries;
  }

  int get _savedCount {
    final knownIds = <String>{
      ...quickBites.map((e) => e.id),
      ...allLessons.map((e) => e.id),
    };
    return _savedIds.where(knownIds.contains).length;
  }

  void _clearFilters() {
    setState(() {
      _selectedCategory = 'all';
      _selectedTag = 'all';
      _searchQuery = '';
    });
    _searchController.clear();
    final filter = widget.categoryFilter;
    if (filter != null && filter.value != 'all') {
      filter.value = 'all';
    }
  }

  void _selectCategory(String value) {
    setState(() {
      _selectedCategory = value;
      _selectedTag = 'all';
    });
    final filter = widget.categoryFilter;
    if (filter != null && filter.value != value) {
      filter.value = value;
    }
  }

  Future<void> _openFeedItemSheet(FeedItem item) async {
    final palette = context.palette;
    final reduce = shouldReduceMotion(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: palette.surface,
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
      builder: (_) => _FeedItemDetailSheet(
        item: item,
        initialSaved: _savedIds.contains(item.id),
        onToggleBookmark: () => _toggleBookmark(item.id),
      ),
    );
    _loadProgress();
  }

  Widget _buildCategoryPill(
    AppPalette palette,
    String label,
    String value, {
    CategoryMeta? meta,
  }) {
    final isSelected = _selectedCategory == value;
    final Color background = isSelected ? palette.primary : palette.surface;
    final Color borderColor = isSelected ? palette.primary : palette.border;
    final Color textColor = isSelected
        ? palette.onPrimary
        : palette.textSecondary;

    return PressableScale(
      onTap: () => _selectCategory(value),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor, width: 0.5),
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
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 12,
                height: 1.2,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: textColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTagChip(AppPalette palette, String tag) {
    final isSelected = _selectedTag == tag;
    return PressableScale(
      onTap: () => setState(() => _selectedTag = tag),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected ? palette.primaryPale : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected ? palette.primary : palette.border,
            width: 0.5,
          ),
        ),
        child: Text(
          tag == 'all' ? 'All tags' : '#$tag',
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? palette.textPrimary : palette.textTertiary,
          ),
        ),
      ),
    );
  }

  Widget _searchField(AppPalette palette) {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _searchQuery = value),
      textInputAction: TextInputAction.search,
      style: TextStyle(fontSize: 14, color: palette.textPrimary),
      decoration: InputDecoration(
        hintText: 'Search lessons, scripts, myths and tags',
        hintStyle: TextStyle(fontSize: 14, color: palette.textTertiary),
        prefixIcon: Icon(
          CupertinoIcons.search,
          size: 17,
          color: palette.textTertiary,
        ),
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: Icon(
                  CupertinoIcons.xmark_circle_fill,
                  size: 17,
                  color: palette.textTertiary,
                ),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
        filled: true,
        fillColor: palette.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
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
          borderSide: BorderSide(color: palette.primary, width: 1.2),
        ),
      ),
    );
  }

  Widget _emptyState(AppPalette palette) {
    final IconData icon;
    final String title;
    final String subtitle;

    if (_selectedCategory == 'saved' && _searchQuery.trim().isEmpty) {
      icon = CupertinoIcons.bookmark;
      title = 'Nothing saved yet';
      subtitle = 'Tap the bookmark icon on any card or lesson to keep it here.';
    } else if (_selectedCategory == 'scripts') {
      icon = CupertinoIcons.doc_on_doc;
      title = 'No scripts match this search';
      subtitle = 'Try clearing your search to browse copyable scripts.';
    } else if (_selectedCategory == 'myths') {
      icon = CupertinoIcons.question_circle;
      title = 'No myths match this search';
      subtitle = 'Try clearing your search to browse myth or fact checks.';
    } else {
      icon = CupertinoIcons.search;
      title = 'No lessons match this filter';
      subtitle = 'Try a different word, pillar or tag.';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Icon(icon, size: 30, color: palette.textTertiary),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: palette.textSecondary),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: _clearFilters,
              child: Text(
                _selectedCategory == 'saved' && _searchQuery.trim().isEmpty
                    ? 'Browse all topics'
                    : 'Clear filters',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: palette.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bookmarkButton(AppPalette palette, String id, bool isSaved) {
    return Tooltip(
      message: isSaved ? 'Remove bookmark' : 'Save bookmark',
      child: Semantics(
        button: true,
        label: isSaved ? 'Remove bookmark' : 'Save bookmark',
        child: PressableScale(
          onTap: () => _toggleBookmark(id),
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(
      width: 44,
      height: 44,
            child: Center(
              child: Icon(
                isSaved
                    ? CupertinoIcons.bookmark_fill
                    : CupertinoIcons.bookmark,
          size: 18,
          color: isSaved ? palette.primary : palette.textTertiary,
              ),
            ),
        ),
      ),
      ),
    );
  }

  Widget _feedItemRow(AppPalette palette, FeedItem item) {
    final isSaved = _savedIds.contains(item.id);
    final isMyth = item.kind == FeedItemKind.mythFact;
    final hasScript = item.scriptText != null && item.scriptText!.isNotEmpty;
    final kindLabel = isMyth
        ? 'Myth or Fact'
        : hasScript
            ? 'Script'
            : 'Quick bite';

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openFeedItemSheet(item),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      PillarChip(category: item.category, compact: true),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                        '$kindLabel · ${item.estimatedSeconds}s',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: palette.textTertiary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                      height: 1.28,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.hook,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: palette.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            _bookmarkButton(palette, item.id, isSaved),
          ],
        ),
      ),
    );
  }

  Widget _lessonRow(AppPalette palette, Lesson lesson) {
    final isDone = _completedIds.contains(lesson.id);
    final isSaved = _savedIds.contains(lesson.id);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        await Navigator.of(context).push(
          CupertinoPageRoute(builder: (_) => LessonScreen(lesson: lesson)),
        );
        _loadProgress();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      PillarChip(category: lesson.category, compact: true),
                      const SizedBox(width: 8),
                      if (isDone) ...[
                        Icon(
                          CupertinoIcons.checkmark,
                          size: 12,
                          color: palette.accent,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'Done',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: palette.accent,
                          ),
                        ),
                      ] else
                        Flexible(
                          child: Text(
                          '${lesson.estimatedMinutes} min read',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: palette.textTertiary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                          ),
                        ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    lesson.title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                      height: 1.28,
                    ),
                  ),
                  const SizedBox(height: 4),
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
                ],
              ),
            ),
            const SizedBox(width: 4),
            _bookmarkButton(palette, lesson.id, isSaved),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isSpecial = _specialFilters.contains(_selectedCategory);
    final availableTags = _getAvailableTags();
    final filteredLessons = isSpecial
        ? const <Lesson>[]
        : _getFilteredLessons();
    final filteredQuickBites = isSpecial
        ? const <FeedItem>[]
        : _getFilteredQuickBites();
    final specialEntries = isSpecial ? _getSpecialEntries() : const <Object>[];
    final savedCount = _savedCount;
    final savedLabel = savedCount > 0 ? 'Saved ($savedCount)' : 'Saved';
    final isEmpty = isSpecial
        ? specialEntries.isEmpty
        : filteredLessons.isEmpty && filteredQuickBites.isEmpty;

    return Scaffold(
      backgroundColor: palette.bg,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Explore',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Short reads, scripts, myths, and your saved vault.',
                style: TextStyle(fontSize: 13, color: palette.textSecondary),
              ),
              const SizedBox(height: 16),
              _searchField(palette),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                  children: [
                    _buildCategoryPill(palette, 'All', 'all'),
                    _buildCategoryPill(palette, savedLabel, 'saved'),
                    _buildCategoryPill(palette, 'Scripts', 'scripts'),
                    _buildCategoryPill(palette, 'Myths', 'myths'),
                    for (final meta in categoryMeta.values)
                    _buildCategoryPill(
                          palette,
                          meta.shortLabel,
                          meta.id,
                          meta: meta,
                        ),
                  ],
                ),
              const SizedBox(height: 10),
              if (availableTags.length > 1) ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final tag in availableTags)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: _buildTagChip(palette, tag),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (isEmpty)
                _emptyState(palette)
              else ...[
                Divider(height: 1, thickness: 0.5, color: palette.border),
                if (isSpecial)
                  for (final entry in specialEntries) ...[
                    if (entry is FeedItem)
                      _feedItemRow(palette, entry)
                    else
                      _lessonRow(palette, entry as Lesson),
                    Divider(height: 1, thickness: 0.5, color: palette.border),
                  ]
                else ...[
                  for (final item in filteredQuickBites) ...[
                    _feedItemRow(palette, item),
                    Divider(height: 1, thickness: 0.5, color: palette.border),
                  ],
                  for (final lesson in filteredLessons) ...[
                    _lessonRow(palette, lesson),
                    Divider(height: 1, thickness: 0.5, color: palette.border),
                  ],
              ],
            ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FeedItemDetailSheet extends StatefulWidget {
  final FeedItem item;
  final bool initialSaved;
  final Future<void> Function() onToggleBookmark;

  const _FeedItemDetailSheet({
    required this.item,
    required this.initialSaved,
    required this.onToggleBookmark,
  });

  @override
  State<_FeedItemDetailSheet> createState() => _FeedItemDetailSheetState();
}

class _FeedItemDetailSheetState extends State<_FeedItemDetailSheet> {
  late bool _saved;
  bool? _mythGuess;
  bool _copied = false;

  @override
  void initState() {
    super.initState();
    _saved = widget.initialSaved;
  }

  Future<void> _handleBookmark() async {
    await widget.onToggleBookmark();
    if (!mounted) return;
    setState(() => _saved = !_saved);
  }

  Future<void> _copyScript() async {
    final script = widget.item.scriptText;
    if (script == null || script.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: script));
    if (!mounted) return;
    setState(() => _copied = true);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  void _openInFeed() {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(
      CupertinoPageRoute(
        fullscreenDialog: true,
        builder: (_) => FeedScreen(initialFilter: widget.item.category),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final item = widget.item;
    final isMyth = item.kind == FeedItemKind.mythFact && item.isTrue != null;
    final mythAnswered = _mythGuess != null;
    final hasScript = item.scriptText != null && item.scriptText!.isNotEmpty;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
                PillarChip(category: item.category, compact: true),
                const SizedBox(width: 8),
                Text(
                  '${item.estimatedSeconds} sec read',
                  style: TextStyle(
                    fontSize: 12,
                    color: palette.textTertiary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const Spacer(),
                SizedBox(
                  width: 44,
                  height: 44,
                  child: IconButton(
                    tooltip: _saved ? 'Remove bookmark' : 'Save bookmark',
                    onPressed: _handleBookmark,
                    icon: Icon(
                      _saved
                          ? CupertinoIcons.bookmark_fill
                          : CupertinoIcons.bookmark,
                      size: 20,
                      color: _saved ? palette.primary : palette.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.hook,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                height: 1.28,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            if (isMyth) ...[
              _buildMythControls(palette, item),
            ] else if (item.bullets.isNotEmpty) ...[
              for (final bullet in item.bullets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Container(
                          width: 4,
                          height: 4,
                          decoration: BoxDecoration(
                            color: palette.textTertiary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          bullet,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.45,
                            color: palette.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (hasScript && (!isMyth || mythAnswered)) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.only(left: 14, top: 4, bottom: 4),
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(color: palette.primary, width: 2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'Say this',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: palette.textTertiary,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: _copyScript,
                          style: TextButton.styleFrom(
                            foregroundColor: _copied
                                ? palette.accent
                                : palette.textSecondary,
                            minimumSize: const Size(44, 36),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          icon: Icon(
                            _copied
                                ? CupertinoIcons.checkmark
                                : CupertinoIcons.doc_on_doc,
                            size: 13,
                          ),
                          label: Text(
                            _copied ? 'Copied' : 'Copy',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '"${item.scriptText!}"',
                      style: TextStyle(
                        fontSize: 15,
                        fontStyle: FontStyle.italic,
                        height: 1.45,
                        color: palette.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (!isMyth || mythAnswered) ...[
              const SizedBox(height: 18),
              Divider(height: 1, thickness: 0.5, color: palette.border),
              const SizedBox(height: 14),
              Text(
                'Key takeaway',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                item.takeaway,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  height: 1.42,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Source: ${item.source}',
                style: TextStyle(fontSize: 11, color: palette.textTertiary),
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.textPrimary,
                      side: BorderSide(color: palette.border, width: 0.75),
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: _openInFeed,
                    child: const Text(
                      'Open in Feed',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: palette.primary,
                      foregroundColor: palette.onPrimary,
                      elevation: 0,
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'Done',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMythControls(AppPalette palette, FeedItem item) {
    final answered = _mythGuess != null;
    final correctAnswer = item.isTrue!;
    final gotRight = answered && _mythGuess == correctAnswer;
    final reduce = shouldReduceMotion(context);

    Widget choice(String label, bool representsTrue) {
      final isChosen = answered && _mythGuess == representsTrue;
      final isRightChoice = answered && correctAnswer == representsTrue;

      Color bg = palette.bg;
      Color border = palette.border;
      Color fg = palette.textPrimary;

      if (answered && isRightChoice) {
        bg = palette.successBg;
        border = palette.accent;
        fg = palette.accent;
      } else if (isChosen && !isRightChoice) {
        bg = palette.errorBg;
        border = palette.error;
        fg = palette.error;
      }

      return Expanded(
        child: PressableScale(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _mythGuess = representsTrue);
          },
          borderRadius: BorderRadius.circular(10),
          child: Container(
            constraints: const BoxConstraints(minHeight: 46),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: border,
                width: (isChosen || isRightChoice) ? 1.2 : 0.75,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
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
            choice('Myth', false),
            const SizedBox(width: 10),
            choice('Fact', true),
          ],
        ),
        AnimatedSize(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 200),
          curve: kEaseOut,
          child: answered
              ? Padding(
                  padding: const EdgeInsets.only(top: 14),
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
                        const SizedBox(height: 6),
                        Text(
                          item.verdict!,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.45,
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
}
