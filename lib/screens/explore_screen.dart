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
    return lesson.sections.any(
      (s) => s.heading.toLowerCase().contains('myth'),
    );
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
      if (_selectedCategory == 'all' ||
          lesson.category == _selectedCategory) {
        tags.addAll(lesson.tags);
      }
    }
    return ['all', ...tags];
  }

  List<Lesson> _getFilteredLessons() {
    final query = _searchQuery.trim().toLowerCase();
    return allLessons.where((lesson) {
      final matchCategory = _selectedCategory == 'all' ||
          lesson.category == _selectedCategory;
      final matchTag =
          _selectedTag == 'all' || lesson.tags.contains(_selectedTag);
      return matchCategory && matchTag && _matchesQueryLesson(lesson, query);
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
        final hasScript = item.scriptText != null && item.scriptText!.isNotEmpty;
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
              duration: Duration(milliseconds: 260),
              reverseDuration: Duration(milliseconds: 200),
              curve: kSheetCurve,
            ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
    IconData? icon,
  }) {
    final isSelected = _selectedCategory == value;
    final Color background = isSelected
        ? (meta?.bgFor(palette.isDark) ?? palette.primaryPale)
        : palette.surface;
    final Color borderColor = isSelected
        ? (meta?.accentFor(palette.isDark) ?? palette.primary)
        : palette.border;
    final Color textColor = isSelected
        ? (meta?.accentFor(palette.isDark) ?? palette.primary)
        : palette.textSecondary;
    final IconData? resolvedIcon = meta?.icon ?? icon;

    return PressableScale(
      onTap: () => _selectCategory(value),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        constraints: const BoxConstraints(minHeight: 36),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor, width: isSelected ? 1 : 0.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (resolvedIcon != null) ...[
              Icon(resolvedIcon, size: 12, color: textColor),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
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
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? palette.primaryPale : palette.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? palette.primary : palette.border,
            width: isSelected ? 1 : 0.5,
          ),
        ),
        child: Text(
          tag == 'all' ? 'All Tags' : '#$tag',
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? palette.primary : palette.textSecondary,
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
        hintStyle: TextStyle(
          fontSize: 14,
          color: palette.textTertiary,
        ),
        prefixIcon: Icon(
          CupertinoIcons.search,
          size: 18,
          color: palette.textSecondary,
        ),
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: Icon(
                  CupertinoIcons.xmark_circle_fill,
                  size: 18,
                  color: palette.textSecondary,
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
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.border, width: 0.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.border, width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: palette.primary, width: 1.5),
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

    return InsetCard(
      padding: const EdgeInsets.all(24),
      borderRadius: 20,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Icon(icon, size: 32, color: palette.textTertiary),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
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
                  fontWeight: FontWeight.bold,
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
    return SizedBox(
      width: 44,
      height: 44,
      child: IconButton(
        tooltip: isSaved ? 'Remove bookmark' : 'Save bookmark',
        padding: EdgeInsets.zero,
        onPressed: () => _toggleBookmark(id),
        icon: Icon(
          isSaved ? CupertinoIcons.bookmark_fill : CupertinoIcons.bookmark,
          size: 19,
          color: isSaved ? palette.primary : palette.textTertiary,
        ),
      ),
    );
  }

  Widget _kindBadge(AppPalette palette, String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: palette.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border, width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: palette.textSecondary),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _feedItemCard(AppPalette palette, FeedItem item) {
    final isSaved = _savedIds.contains(item.id);
    final isMyth = item.kind == FeedItemKind.mythFact;
    final hasScript = item.scriptText != null && item.scriptText!.isNotEmpty;

    return InsetCard(
      onTap: () => _openFeedItemSheet(item),
      padding: const EdgeInsets.fromLTRB(16, 8, 6, 14),
      borderRadius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    PillarChip(category: item.category, compact: true),
                    if (isMyth)
                      _kindBadge(
                        palette,
                        'Myth or Fact',
                        CupertinoIcons.question_circle,
                      )
                    else if (hasScript)
                      _kindBadge(
                        palette,
                        'Script',
                        CupertinoIcons.doc_on_doc,
                      )
                    else
                      _kindBadge(
                        palette,
                        'Quick Bite',
                        CupertinoIcons.bolt_fill,
                      ),
                  ],
                ),
              ),
              _bookmarkButton(palette, item.id, isSaved),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: palette.textPrimary,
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
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      '${item.estimatedSeconds} sec',
                      style: TextStyle(
                        fontSize: 11,
                        color: palette.textTertiary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      isMyth
                          ? 'Check answer →'
                          : hasScript
                              ? 'View script →'
                              : 'View card →',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: palette.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _lessonCard(AppPalette palette, Lesson lesson) {
    final isDone = _completedIds.contains(lesson.id);
    final isSaved = _savedIds.contains(lesson.id);
    return InsetCard(
      onTap: () async {
        await Navigator.of(context).push(
          CupertinoPageRoute(builder: (_) => LessonScreen(lesson: lesson)),
        );
        _loadProgress();
      },
      padding: const EdgeInsets.fromLTRB(16, 8, 6, 14),
      borderRadius: 20,
      borderColor: isDone ? palette.primaryLight : palette.border,
      borderWidth: isDone ? 1 : 0.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    PillarChip(category: lesson.category, compact: true),
                    Text(
                      isDone ? '✓ Done' : '${lesson.estimatedMinutes} min',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isDone ? FontWeight.bold : FontWeight.normal,
                        color: isDone ? palette.primary : palette.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              _bookmarkButton(palette, lesson.id, isSaved),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lesson.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  lesson.hook,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: palette.textSecondary,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: lesson.tags
                            .take(3)
                            .map((t) => Text(
                                  '#$t',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: palette.textTertiary,
                                  ),
                                ))
                            .toList(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Read →',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: palette.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isSpecial = _specialFilters.contains(_selectedCategory);
    final availableTags = _getAvailableTags();
    final filteredLessons = isSpecial ? const <Lesson>[] : _getFilteredLessons();
    final specialEntries = isSpecial ? _getSpecialEntries() : const <Object>[];
    final savedCount = _savedCount;
    final savedLabel = savedCount > 0 ? 'Saved ($savedCount)' : 'Saved';
    final isEmpty = isSpecial ? specialEntries.isEmpty : filteredLessons.isEmpty;

    return Scaffold(
      backgroundColor: palette.bg,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 108),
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
              // Quick Filters + Pillars
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildCategoryPill(palette, 'All', 'all'),
                    const SizedBox(width: 8),
                    _buildCategoryPill(
                      palette,
                      savedLabel,
                      'saved',
                      icon: CupertinoIcons.bookmark_fill,
                    ),
                    const SizedBox(width: 8),
                    _buildCategoryPill(
                      palette,
                      'Scripts',
                      'scripts',
                      icon: CupertinoIcons.doc_on_doc,
                    ),
                    const SizedBox(width: 8),
                    _buildCategoryPill(
                      palette,
                      'Myths',
                      'myths',
                      icon: CupertinoIcons.question_circle,
                    ),
                    for (final meta in categoryMeta.values)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _buildCategoryPill(
                          palette,
                          meta.shortLabel,
                          meta.id,
                          meta: meta,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Tag Chips (for lesson browsing)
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
                const SizedBox(height: 16),
              ],
              // Content List
              if (isEmpty)
                _emptyState(palette)
              else if (isSpecial)
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: specialEntries.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final entry = specialEntries[index];
                    if (entry is FeedItem) {
                      return _feedItemCard(palette, entry);
                    }
                    return _lessonCard(palette, entry as Lesson);
                  },
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredLessons.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) =>
                      _lessonCard(palette, filteredLessons[index]),
                ),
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
                        padding: const EdgeInsets.only(top: 7),
                        child: Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: metaFor(item.category)
                                .accentFor(palette.isDark),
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
                            height: 1.42,
                            color: palette.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            if (hasScript) ...[
              const SizedBox(height: 10),
              InsetCard(
                padding: const EdgeInsets.all(14),
                borderRadius: 16,
                backgroundColor: palette.bg,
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
                          onTap: _copyScript,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  _copied ? palette.primaryPale : palette.surface,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color:
                                    _copied ? palette.primary : palette.border,
                                width: 0.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _copied
                                      ? CupertinoIcons.checkmark
                                      : CupertinoIcons.doc_on_doc,
                                  size: 13,
                                  color: _copied
                                      ? palette.primary
                                      : palette.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _copied ? 'Copied' : 'Copy',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: _copied
                                        ? palette.primary
                                        : palette.textSecondary,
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
              ),
            ],
            const SizedBox(height: 14),
            InsetCard(
              padding: const EdgeInsets.all(14),
              borderRadius: 16,
              backgroundColor: palette.primaryPale,
              borderColor: palette.primaryLight.withValues(alpha: 0.45),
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
            const SizedBox(height: 10),
            Text(
              'Source: ${item.source}',
              style: TextStyle(fontSize: 11, color: palette.textTertiary),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: palette.primary,
                      side: BorderSide(color: palette.border),
                      minimumSize: const Size.fromHeight(46),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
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
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'Done',
                      style: TextStyle(fontWeight: FontWeight.w700),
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
            setState(() => _mythGuess = representsTrue);
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: 46),
            alignment: Alignment.center,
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
            choice('Myth', false),
            const SizedBox(width: 10),
            choice('Fact', true),
          ],
        ),
        AnimatedSize(
          duration: reduce ? Duration.zero : const Duration(milliseconds: 220),
          curve: kEaseOut,
          child: answered
              ? Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: InsetCard(
                    padding: const EdgeInsets.all(14),
                    borderRadius: 14,
                    backgroundColor:
                        gotRight ? palette.successBg : palette.bg,
                    borderColor:
                        gotRight ? palette.primaryLight : palette.border,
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
                              color:
                                  gotRight ? palette.primary : palette.accent,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              gotRight ? 'Good call' : 'Quick correction',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color:
                                    gotRight ? palette.primary : palette.accent,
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
                              height: 1.4,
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
}
