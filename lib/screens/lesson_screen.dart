import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../constants/colors.dart';
import '../constants/motion.dart';
import '../data/lessons.dart';
import '../models/lesson.dart';
import '../services/storage_service.dart';
import '../widgets/ios_components.dart';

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
  bool _isSaved = false;
  bool _isPinned = false;
  bool _isSaving = false;
  Lesson? _nextLesson;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadLessonState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _onScroll());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _scrollProgress.dispose();
    super.dispose();
  }

  Future<void> _loadLessonState() async {
    final completed = await StorageService.isLessonCompleted(widget.lesson.id);
    final saved = await StorageService.isLessonSaved(widget.lesson.id);
    final pins = await StorageService.getActionPins();
    final pinned = pins.any((p) => p.lessonId == widget.lesson.id);
    if (mounted) {
      setState(() {
        _isCompleted = completed;
        _isSaved = saved;
        _isPinned = pinned;
      });
    }
    await _loadNextLesson();
  }

  Future<void> _handleToggleBookmark() async {
    final nowSaved = await StorageService.toggleSavedLesson(widget.lesson.id);
    if (!mounted) return;
    final palette = context.palette;
    setState(() => _isSaved = nowSaved);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          nowSaved ? 'Saved to Explore.' : 'Removed from Saved.',
          style: TextStyle(color: palette.onPrimary),
        ),
        backgroundColor: palette.primary,
        duration: const Duration(milliseconds: 1400),
      ),
    );
  }

  Future<void> _openPinActionSheet() async {
    final palette = context.palette;
    final reduce = shouldReduceMotion(context);
    final suggestion = widget.lesson.takeaway.trim().isNotEmpty
        ? widget.lesson.takeaway.trim()
        : widget.lesson.reflection.trim();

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
      builder: (_) => _PinActionSheet(
        suggestion: suggestion,
        reflection: widget.lesson.reflection.trim(),
      ),
    );

    if (savedText == null || savedText.trim().isEmpty) return;
    await StorageService.addActionPin(
      savedText.trim(),
      lessonId: widget.lesson.id,
    );
    if (!mounted) return;
    setState(() => _isPinned = true);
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
    final palette = context.palette;
    setState(() {
      _isCompleted = true;
      _isSaving = false;
    });
    await _loadNextLesson();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Lesson completed! Streak updated.',
          style: TextStyle(color: palette.onPrimary),
        ),
        backgroundColor: palette.primary,
        duration: const Duration(seconds: 2),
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
      CupertinoPageRoute(builder: (_) => LessonScreen(lesson: next)),
    );
  }

  Future<void> _handleShare() async {
    final lesson = widget.lesson;
    final text = 'Today\'s ${lesson.estimatedMinutes}-minute insight from AhaDay:\n\n'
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
    final palette = context.palette;
    final lesson = widget.lesson;

    return Scaffold(
      backgroundColor: palette.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar with progress, bookmark, and pin action
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: IconButton(
                      tooltip: 'Close',
                      icon: Icon(
                        CupertinoIcons.xmark,
                        size: 20,
                        color: palette.textSecondary,
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: ValueListenableBuilder<double>(
                      valueListenable: _scrollProgress,
                      builder: (context, progress, _) {
                        return ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 4,
                            backgroundColor: palette.border,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              palette.primary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<double>(
                    valueListenable: _scrollProgress,
                    builder: (context, progress, _) {
                      return Text(
                        '${(progress * 100).round()}%',
                        style: TextStyle(
                          fontSize: 11,
                          color: palette.textTertiary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 2),
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: IconButton(
                      tooltip: _isSaved ? 'Remove bookmark' : 'Bookmark lesson',
                      icon: Icon(
                        _isSaved
                            ? CupertinoIcons.bookmark_fill
                            : CupertinoIcons.bookmark,
                        size: 20,
                        color: _isSaved ? palette.primary : palette.textSecondary,
                      ),
                      onPressed: _handleToggleBookmark,
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: IconButton(
                      tooltip: 'Pin action',
                      icon: Icon(
                        _isPinned
                            ? CupertinoIcons.pin_fill
                            : CupertinoIcons.pin,
                        size: 20,
                        color: _isPinned ? palette.primary : palette.textSecondary,
                      ),
                      onPressed: _openPinActionSheet,
                    ),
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
                    PillarChip(category: lesson.category),
                    const SizedBox(height: 12),
                    Text(
                      lesson.title,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: palette.textPrimary,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${lesson.estimatedMinutes} min read',
                      style: TextStyle(
                        fontSize: 13,
                        color: palette.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Hook Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: palette.primaryPale,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        lesson.hook,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: palette.primary,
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
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: palette.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _StructuredBody(section.body),
                              const SizedBox(height: 16),
                              Divider(color: palette.border, thickness: 0.5),
                            ],
                          ),
                        )),
                    // Example
                    if (lesson.example != null) ...[
                      InsetCard(
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 16),
                        borderRadius: 14,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'REAL-WORLD EXAMPLE',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: palette.textSecondary,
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
                          color: palette.errorBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: palette.errorBorder,
                            width: 0.5,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'COMMON MISTAKE',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: palette.error,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              lesson.commonMistake!,
                              style: TextStyle(
                                fontSize: 14,
                                color: palette.textPrimary,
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
                        color: palette.accentLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'THINK ABOUT THIS',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: palette.accent,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            lesson.reflection,
                            style: TextStyle(
                              fontSize: 14,
                              color: palette.textPrimary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Takeaway
                    InsetCard(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 16),
                      borderRadius: 14,
                      borderColor: palette.primaryLight,
                      borderWidth: 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'KEY TAKEAWAY',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: palette.primary,
                              letterSpacing: 0.8,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            lesson.takeaway,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: palette.textPrimary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Source
                    Text(
                      'Source: ${lesson.source}',
                      style: TextStyle(
                        fontSize: 11,
                        color: palette.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Buttons
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: palette.primary,
                          foregroundColor: palette.onPrimary,
                          disabledBackgroundColor: palette.primaryDark,
                          disabledForegroundColor: palette.onPrimary,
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
                      Center(
                        child: Text(
                          'KEEP SCROLLING',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: palette.textTertiary,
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
                          backgroundColor: palette.primaryPale,
                          foregroundColor: palette.primary,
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
                          foregroundColor: palette.primary,
                          side: BorderSide(color: palette.border),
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

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bodyStyle = TextStyle(
      fontSize: 15,
      color: palette.textSecondary,
      height: 1.5,
    );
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
            child: _buildLine(palette, bodyStyle, lines[i]),
          ),
      ],
    );
  }

  Widget _buildLine(AppPalette palette, TextStyle bodyStyle, String line) {
    if (line.startsWith('• ')) {
      return _row(
        leading: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '•',
            style: TextStyle(
              fontSize: 15,
              height: 1.4,
              color: palette.textSecondary,
            ),
          ),
        ),
        text: line.substring(2),
        bodyStyle: bodyStyle,
      );
    }

    if (line.startsWith('✓ ')) {
      return _callout(
        icon: CupertinoIcons.checkmark,
        text: line.substring(2),
        foreground: palette.primary,
        background: palette.successBg,
        bodyStyle: bodyStyle,
      );
    }

    if (line.startsWith('✕ ')) {
      return _callout(
        icon: CupertinoIcons.xmark,
        text: line.substring(2),
        foreground: palette.error,
        background: palette.errorBg,
        bodyStyle: bodyStyle,
      );
    }

    final numbered = RegExp(r'^(\d+)\.\s+(.*)$').firstMatch(line);
    if (numbered != null) {
      return _row(
        leading: _numberBadge(palette, numbered.group(1)!),
        text: numbered.group(2)!,
        bodyStyle: bodyStyle,
      );
    }

    return Text(line, style: bodyStyle);
  }

  Widget _row({
    required Widget leading,
    required String text,
    required TextStyle bodyStyle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 24, child: leading),
        const SizedBox(width: 6),
        Expanded(child: Text(text, style: bodyStyle)),
      ],
    );
  }

  Widget _callout({
    required IconData icon,
    required String text,
    required Color foreground,
    required Color background,
    required TextStyle bodyStyle,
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
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Icon(icon, size: 14, color: foreground),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: bodyStyle)),
        ],
      ),
    );
  }

  Widget _numberBadge(AppPalette palette, String number) {
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: palette.primaryPale,
      ),
      child: Text(
        number,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: palette.primary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _PinActionSheet extends StatefulWidget {
  final String suggestion;
  final String reflection;

  const _PinActionSheet({
    required this.suggestion,
    required this.reflection,
  });

  @override
  State<_PinActionSheet> createState() => _PinActionSheetState();
}

class _PinActionSheetState extends State<_PinActionSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.suggestion);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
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
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(
                    CupertinoIcons.pin_fill,
                    size: 16,
                    color: palette.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Try This Week',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Pin a 1-line action note to your Today tab.',
                style: TextStyle(fontSize: 13, color: palette.textSecondary),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _controller,
                maxLength: 100,
                maxLines: 2,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                style: TextStyle(fontSize: 15, color: palette.textPrimary),
                decoration: InputDecoration(
                  hintText: 'e.g. Audit UPI AutoPay on Sunday',
                  hintStyle: TextStyle(color: palette.textTertiary),
                  filled: true,
                  fillColor: palette.bg,
                  counterStyle: TextStyle(color: palette.textTertiary),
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
              ),
              if (widget.reflection.isNotEmpty &&
                  widget.reflection != widget.suggestion) ...[
                const SizedBox(height: 8),
                PressableScale(
                  onTap: () {
                    _controller.text = widget.reflection.length > 100
                        ? widget.reflection.substring(0, 100)
                        : widget.reflection;
                    setState(() {});
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: palette.accentLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Use reflection prompt instead',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: palette.accent,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.textSecondary,
                        side: BorderSide(color: palette.border),
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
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
                      onPressed: _submit,
                      child: const Text(
                        'Pin action',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
