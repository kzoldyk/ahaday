import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../data/lessons.dart';
import '../models/lesson.dart';
import '../services/storage_service.dart';
import '../widgets/ios_components.dart';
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
    final list = await StorageService.getCompletedLessonIds();
    if (mounted) {
      setState(() => _completedIds = list.toSet());
    }
  }

  List<String> _getAvailableTags() {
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
      final matchQuery = query.isEmpty ||
          lesson.title.toLowerCase().contains(query) ||
          lesson.hook.toLowerCase().contains(query) ||
          lesson.takeaway.toLowerCase().contains(query) ||
          lesson.tags.any((tag) => tag.toLowerCase().contains(query));
      return matchCategory && matchTag && matchQuery;
    }).toList();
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

  Widget _buildCategoryPill(
    AppPalette palette,
    String label,
    String value, {
    CategoryMeta? meta,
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

    return PressableScale(
      onTap: () {
        setState(() {
          _selectedCategory = value;
          _selectedTag = 'all';
        });
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor, width: isSelected ? 1 : 0.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (meta != null) ...[
              Icon(meta.icon, size: 12, color: textColor),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: textColor,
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
        hintText: 'Search lessons, tags and takeaways',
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
    return InsetCard(
      padding: const EdgeInsets.all(24),
      borderRadius: 20,
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Icon(
              CupertinoIcons.search,
              size: 32,
              color: palette.textTertiary,
            ),
            const SizedBox(height: 10),
            Text(
              'No lessons match this filter',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Try a different word, pillar or tag.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: palette.textSecondary),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: _clearFilters,
              child: Text(
                'Clear filters',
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

  Widget _lessonCard(AppPalette palette, Lesson lesson) {
    final isDone = _completedIds.contains(lesson.id);
    return InsetCard(
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => LessonScreen(lesson: lesson)),
        );
        _loadProgress();
      },
      padding: const EdgeInsets.all(16),
      borderRadius: 20,
      borderColor: isDone ? palette.primaryLight : palette.border,
      borderWidth: isDone ? 1 : 0.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
          const SizedBox(height: 8),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final availableTags = _getAvailableTags();
    final filtered = _getFilteredLessons();

    return Scaffold(
      backgroundColor: palette.bg,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 104),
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
                'Short daily reads, one idea at a time.',
                style: TextStyle(fontSize: 13, color: palette.textSecondary),
              ),
              const SizedBox(height: 16),
              _searchField(palette),
              const SizedBox(height: 12),
              // Category Filters
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildCategoryPill(palette, 'All Topics', 'all'),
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
              // Tag Chips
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
              // Lessons List
              if (filtered.isEmpty)
                _emptyState(palette)
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) =>
                      _lessonCard(palette, filtered[index]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
