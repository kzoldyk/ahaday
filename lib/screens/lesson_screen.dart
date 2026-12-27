import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../constants/colors.dart';
import '../data/lessons.dart';
import '../models/lesson.dart';
import '../services/storage_service.dart';

class LessonScreen extends StatefulWidget {
  final Lesson lesson;

  const LessonScreen({super.key, required this.lesson});

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<double> _scrollProgress = ValueNotifier<double>(0);
  bool _isCompleted = false;
  bool _isSaving = false;
  Lesson? _nextLesson;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _checkCompletion();
    WidgetsBinding.instance.addPostFrameCallback((_) => _onScroll());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _scrollProgress.dispose();
    super.dispose();
  }

  Future<void> _checkCompletion() async {
    final completed =
        await StorageService.isLessonCompleted(widget.lesson.id);
    if (mounted) {
      setState(() => _isCompleted = completed);
    }
    await _loadNextLesson();
  }

  Future<void> _loadNextLesson() async {
    final completed =
        (await StorageService.getCompletedLessonIds()).toSet();
    final profile = await StorageService.getOnboardingData();
    final dateKey = StorageService.todayKey();
    final focusArea = profile?.focusArea ?? 'all';
    final next = pickNextLesson(
      allLessons,
      {...completed, widget.lesson.id},
      focusArea,
      dateKey,
    );
    if (mounted) {
      setState(() {
        _nextLesson =
            (next != null && next.id != widget.lesson.id) ? next : null;
      });
    }
  }

  void _onScroll() {
    if (!mounted || !_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final progress = maxScroll <= 0
        ? 1.0
        : (_scrollController.offset / maxScroll).clamp(0.0, 1.0).toDouble();
    _scrollProgress.value = progress;
  }

  Future<void> _handleMarkAsDone() async {
    if (_isCompleted || _isSaving) return;
    setState(() => _isSaving = true);
    await StorageService.markLessonCompleted(widget.lesson.id);
    if (!mounted) return;
    setState(() {
      _isCompleted = true;
      _isSaving = false;
    });
    await _loadNextLesson();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Lesson completed! Streak updated 🌱'),
        backgroundColor: AppColors.primary,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleNextLesson() async {
    final next = _nextLesson;
    if (next == null) {
      if (mounted) Navigator.of(context).pop();
      return;
    }
    await StorageService.setLastTodayLesson(
      next.id,
      StorageService.todayKey(),
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => LessonScreen(lesson: next)),
    );
  }

  Future<void> _handleShare() async {
    final lesson = widget.lesson;
    final text = '💡 Today\'s ${lesson.estimatedMinutes}-minute insight from AhaDay:\n\n'
        '"${lesson.takeaway}"\n\n'
        '- from "${lesson.title}"';
    try {
      await SharePlus.instance.share(
        ShareParams(text: text, subject: lesson.title),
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

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final meta = metaFor(lesson.category);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar with progress
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Close',
                    icon: const Text(
                      '✕',
                      style: TextStyle(
                        fontSize: 18,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ValueListenableBuilder<double>(
                      valueListenable: _scrollProgress,
                      builder: (context, progress, _) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 4,
                            backgroundColor: AppColors.border,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AppColors.primary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  ValueListenableBuilder<double>(
                    valueListenable: _scrollProgress,
                    builder: (context, progress, _) {
                      return Text(
                        '${(progress * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textTertiary,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            // Scroll Content
            Expanded(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Category Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: meta.bg,
                        borderRadius: BorderRadius.circular(20),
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
                    const SizedBox(height: 12),
                    Text(
                      lesson.title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${lesson.estimatedMinutes} min read',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Hook Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primaryPale,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        lesson.hook,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppColors.primary,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Sections
                    ...lesson.sections.map((section) => Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                section.heading,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _StructuredBody(section.body),
                              const SizedBox(height: 16),
                              const Divider(color: AppColors.border),
                            ],
                          ),
                        )),
                    // Example
                    if (lesson.example != null) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'REAL-WORLD EXAMPLE',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textSecondary,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _StructuredBody(lesson.example!),
                          ],
                        ),
                      ),
                    ],
                    // Common Mistake
                    if (lesson.commonMistake != null) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF5F5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFFED7D7)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'COMMON MISTAKE',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppColors.error,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              lesson.commonMistake!,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.textPrimary,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    // Reflection
                    Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.accentLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'THINK ABOUT THIS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.accent,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            lesson.reflection,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textPrimary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Takeaway
                    Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primaryLight),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'KEY TAKEAWAY',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            lesson.takeaway,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Source
                    Text(
                      'Source: ${lesson.source}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Buttons
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: AppColors.primaryDark,
                          disabledForegroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        onPressed: (_isCompleted || _isSaving)
                            ? null
                            : _handleMarkAsDone,
                        child: Text(
                          _isCompleted ? 'Completed ✓' : 'Mark as done ✓',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_nextLesson != null) ...[
                      const Center(
                        child: Text(
                          'KEEP SCROLLING',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textTertiary,
                            letterSpacing: 1,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryPale,
                          foregroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        onPressed: _handleNextLesson,
                        child: Text(
                          _nextLesson != null
                              ? 'Read next lesson →'
                              : 'Back to Today',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _handleShare,
                        child: const Text(
                          'Share insight ↗',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Renders a lesson body with lightweight block formatting and no markdown
/// dependency: `•` bullets get hanging indents, `1.` lines get numbered
/// badges, `✓`/`✕` lines get tinted callouts, and the rest are paragraphs.
class _StructuredBody extends StatelessWidget {
  final String text;

  const _StructuredBody(this.text);

  static const TextStyle _bodyStyle = TextStyle(
    fontSize: 15,
    color: AppColors.textSecondary,
    height: 1.5,
  );

  @override
  Widget build(BuildContext context) {
    final lines = text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < lines.length; i++)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
            child: _buildLine(lines[i]),
          ),
      ],
    );
  }

  Widget _buildLine(String line) {
    if (line.startsWith('• ')) {
      return _row(
        leading: const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text(
            '•',
            style: TextStyle(
              fontSize: 15,
              height: 1.4,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        text: line.substring(2),
      );
    }

    if (line.startsWith('✓ ')) {
      return _callout(
        icon: '✓',
        text: line.substring(2),
        foreground: AppColors.primary,
        background: const Color(0xFFECFDF3),
      );
    }

    if (line.startsWith('✕ ')) {
      return _callout(
        icon: '✕',
        text: line.substring(2),
        foreground: AppColors.error,
        background: const Color(0xFFFEF2F2),
      );
    }

    final numbered = RegExp(r'^(\d+)\.\s+(.*)$').firstMatch(line);
    if (numbered != null) {
      return _row(
        leading: _numberBadge(numbered.group(1)!),
        text: numbered.group(2)!,
      );
    }

    return Text(line, style: _bodyStyle);
  }

  Widget _row({required Widget leading, required String text}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 24, child: leading),
        const SizedBox(width: 6),
        Expanded(child: Text(text, style: _bodyStyle)),
      ],
    );
  }

  Widget _callout({
    required String icon,
    required String text,
    required Color foreground,
    required Color background,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            icon,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: foreground,
              height: 1.4,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: _bodyStyle)),
        ],
      ),
    );
  }

  Widget _numberBadge(String number) {
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primaryPale,
      ),
      child: Text(
        number,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
