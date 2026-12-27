import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../data/lessons.dart';
import '../models/lesson.dart';
import '../services/storage_service.dart';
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

  Widget _buildCategoryPill(String label, String value, {CategoryMeta? meta}) {
    final isSelected = _selectedCategory == value;
    final Color background = isSelected
        ? (meta?.bg ?? AppColors.primaryPale)
        : AppColors.surface;
    final Color borderColor =
        isSelected ? (meta?.accent ?? AppColors.primary) : AppColors.border;
    final Color textColor = isSelected
        ? (meta?.accent ?? AppColors.primary)
        : AppColors.textSecondary;
    return InkWell(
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
          border: Border.all(color: borderColor),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: textColor,
          ),
        ),
      ),
    );
  }

  Widget _buildTagChip(String tag) {
    final isSelected = _selectedTag == tag;
    return InkWell(
      onTap: () => setState(() => _selectedTag = tag),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryPale : AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Text(
          tag == 'all' ? 'All Tags' : '#$tag',
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            color: isSelected ? AppColors.primary : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _searchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _searchQuery = value),
      textInputAction: TextInputAction.search,
      style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: 'Search lessons, tags and takeaways',
        hintStyle: const TextStyle(
          fontSize: 14,
          color: AppColors.textTertiary,
        ),
        prefixIcon: const Icon(
          Icons.search,
          size: 20,
          color: AppColors.textSecondary,
        ),
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(
                  Icons.close,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 2),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Text('🔍', style: TextStyle(fontSize: 32)),
          const SizedBox(height: 8),
          const Text(
            'No lessons match this filter',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Try a different word, pillar or tag.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: _clearFilters,
            child: const Text(
              'Clear filters',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _lessonCard(Lesson lesson) {
    final meta = metaFor(lesson.category);
    final isDone = _completedIds.contains(lesson.id);
    return InkWell(
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => LessonScreen(lesson: lesson)),
        );
        _loadProgress();
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDone ? AppColors.primaryPale : AppColors.border,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 6,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: meta.bg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${meta.emoji} ${meta.shortLabel}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: meta.accent,
                    ),
                  ),
                ),
                Text(
                  isDone ? '✓ Done' : '${lesson.estimatedMinutes} min',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isDone ? FontWeight.bold : FontWeight.normal,
                    color:
                        isDone ? AppColors.primary : AppColors.textTertiary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              lesson.title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              lesson.hook,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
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
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.textTertiary,
                              ),
                            ))
                        .toList(),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Read →',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final availableTags = _getAvailableTags();
    final filtered = _getFilteredLessons();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Explore',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Short daily reads, one idea at a time.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              _searchField(),
              const SizedBox(height: 12),
              // Category Filters
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildCategoryPill('All Topics', 'all'),
                    for (final meta in categoryMeta.values)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _buildCategoryPill(
                          '${meta.emoji} ${meta.shortLabel}',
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
                          child: _buildTagChip(tag),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              // Lessons List
              if (filtered.isEmpty)
                _emptyState()
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) =>
                      _lessonCard(filtered[index]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
