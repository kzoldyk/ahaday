import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../data/lessons.dart';
import '../models/lesson.dart';
import '../services/storage_service.dart';
import '../widgets/ios_components.dart';
import 'lesson_screen.dart';
import 'main_tab_screen.dart';

const Map<String, String> _categoryDescriptions = {
  'health': 'Medicines, sleep, red flags, and everyday body questions.',
  'communication':
      'Saying no, handling conflict, and talking to people clearly.',
  'money': 'Credit cards, UPI scams, insurance traps, and hidden perks.',
  'life': 'Gyms, clubs, renting, travel, food labels, and home hacks.',
};

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  String _focusArea = 'all';
  final TextEditingController _nameController = TextEditingController();
  bool _saving = false;

  Future<void> _finish({bool openLesson = false}) async {
    if (_saving) return;
    setState(() => _saving = true);
    final name = _nameController.text.trim();
    final data = OnboardingData(
      focusArea: _focusArea,
      name: name.isEmpty ? null : name,
    );
    await StorageService.saveOnboarding(data);
    if (!mounted) return;
    final lesson = openLesson
        ? pickNextLesson(
            allLessons,
            const <String>{},
            _focusArea,
            StorageService.todayKey(),
          )
        : null;
    final navigator = Navigator.of(context);
    navigator.pushReplacement(
      CupertinoPageRoute(builder: (_) => const MainTabScreen()),
    );
    if (lesson != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        navigator.push(
          CupertinoPageRoute(builder: (_) => LessonScreen(lesson: lesson)),
        );
      });
  }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Widget _buildOptionRow({
    required AppPalette palette,
    required Color dotColor,
    required String title,
    required String desc,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    desc,
                    style: TextStyle(
                      fontSize: 13,
                      color: palette.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              isSelected
                  ? CupertinoIcons.checkmark_circle_fill
                  : CupertinoIcons.circle,
              size: 20,
              color: isSelected ? palette.accent : palette.border,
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
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 12, 4),
              child: Row(
                children: [
                  Text(
                    'AhaDay',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: palette.textPrimary,
                          ),
                          ),
                  const Spacer(),
                  TextButton(
                    onPressed: _saving ? null : () => _finish(),
                    child: Text(
                      'Skip',
                      style: TextStyle(color: palette.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            // Body Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                      Text(
                      'What do you want to read?',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.6,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                      'One short read a day, about 2 minutes.',
                        style: TextStyle(
                          fontSize: 14,
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Divider(height: 1, thickness: 0.5, color: palette.border),
                      _buildOptionRow(
                        palette: palette,
                        dotColor: palette.primary,
                        title: 'All topics',
                        desc: 'A mix from every pillar, rotated daily.',
                        isSelected: _focusArea == 'all',
                        onTap: () => setState(() => _focusArea = 'all'),
                      ),
                      Divider(height: 1, thickness: 0.5, color: palette.border),
                      for (final meta in categoryMeta.values) ...[
                        _buildOptionRow(
                          palette: palette,
                          dotColor: meta.accentFor(palette.isDark),
                          title: meta.label,
                          desc: _categoryDescriptions[meta.id] ?? '',
                          isSelected: _focusArea == meta.id,
                          onTap: () => setState(() => _focusArea = meta.id),
                        ),
                        Divider(height: 1, thickness: 0.5, color: palette.border),
                      ],
                    const SizedBox(height: 24),
                      Text(
                        'What should we call you?',
                        style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                          color: palette.textPrimary,
                        ),
                      ),
                    const SizedBox(height: 4),
                      Text(
                      'Optional. No password, no email, no signup.',
                        style: TextStyle(
                        fontSize: 13,
                          color: palette.textSecondary,
                        ),
                      ),
                    const SizedBox(height: 10),
                      TextField(
                        controller: _nameController,
                        maxLength: 32,
                        style: TextStyle(
                          fontSize: 15,
                          color: palette.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Your first name (optional)',
                        hintStyle: TextStyle(color: palette.textTertiary),
                          filled: true,
                          fillColor: palette.surface,
                          counterText: '',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: palette.border,
                              width: 0.5,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: palette.border,
                              width: 1,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide(
                              color: palette.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                      onSubmitted: (_) => _finish(openLesson: true),
                      ),
                    const SizedBox(height: 12),
                      Row(
                        children: [
                          Icon(
                            CupertinoIcons.lock_fill,
                            size: 14,
                            color: palette.textTertiary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Your data stays strictly local on your device.',
                              style: TextStyle(
                                fontSize: 12,
                                color: palette.textTertiary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: PressableScale(
                        onTap: _saving ? null : () => _finish(openLesson: true),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: palette.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            "Start Today's Lesson →",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: palette.onPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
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
