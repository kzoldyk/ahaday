import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../constants/motion.dart';
import '../models/lesson.dart';
import '../services/storage_service.dart';
import '../widgets/ios_components.dart';
import 'main_tab_screen.dart';

const Map<String, String> _categoryDescriptions = {
  'health': 'Medicines, sleep, red flags, and everyday body questions.',
  'communication': 'Saying no, handling conflict, and talking to people clearly.',
  'money': 'Credit cards, UPI scams, insurance traps, and hidden perks.',
  'life': 'Gyms, clubs, renting, travel, food labels, and home hacks.',
};

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 1;
  String _focusArea = 'all';
  final TextEditingController _nameController = TextEditingController();
  bool _saving = false;

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    final name = _nameController.text.trim();
    final data = OnboardingData(
      focusArea: _focusArea,
      name: name.isEmpty ? null : name,
    );
    await StorageService.saveOnboarding(data);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      CupertinoPageRoute(builder: (_) => const MainTabScreen()),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Widget _buildOptionCard({
    required AppPalette palette,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String desc,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InsetCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      borderRadius: 16,
      backgroundColor: isSelected ? palette.primaryPale : palette.surface,
      borderColor: isSelected ? palette.primary : palette.border,
      borderWidth: isSelected ? 1.5 : 0.5,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 22, color: iconColor),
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
                    fontSize: 12,
                    color: palette.textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            isSelected
                ? CupertinoIcons.checkmark_circle_fill
                : CupertinoIcons.circle,
            size: 20,
            color: isSelected ? palette.primary : palette.border,
          ),
        ],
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
            // Header progress
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _step > 1
                      ? TextButton.icon(
                          onPressed: () => setState(() => _step = 1),
                          icon: Icon(
                            CupertinoIcons.chevron_left,
                            size: 16,
                            color: palette.textSecondary,
                          ),
                          label: Text(
                            'Back',
                            style: TextStyle(color: palette.textSecondary),
                          ),
                        )
                      : const SizedBox(width: 72),
                  Row(
                    children: [1, 2].map((s) {
                      final isActive = _step == s;
                      final isCompleted = _step > s;
                      final reduce = shouldReduceMotion(context);
                      return AnimatedContainer(
                        duration: reduce
                            ? Duration.zero
                            : const Duration(milliseconds: 180),
                        curve: kEaseOut,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: isActive ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isActive
                              ? palette.primary
                              : isCompleted
                                  ? palette.primaryLight
                                  : palette.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }).toList(),
                  ),
                  TextButton(
                    onPressed: _finish,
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
                    if (_step == 1) ...[
                      Text(
                        'STEP 1 OF 2',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: palette.primary,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'What do you want to scroll?',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.6,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'One short, useful read every day. 1 to 3 minutes.',
                        style: TextStyle(
                          fontSize: 14,
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildOptionCard(
                        palette: palette,
                        icon: CupertinoIcons.sparkles,
                        iconColor: palette.primary,
                        iconBg: palette.primaryPale,
                        title: 'All topics',
                        desc: 'A mix from every pillar, rotated daily.',
                        isSelected: _focusArea == 'all',
                        onTap: () => setState(() => _focusArea = 'all'),
                      ),
                      const SizedBox(height: 12),
                      for (final meta in categoryMeta.values) ...[
                        _buildOptionCard(
                          palette: palette,
                          icon: meta.icon,
                          iconColor: meta.accentFor(palette.isDark),
                          iconBg: meta.bgFor(palette.isDark),
                          title: meta.label,
                          desc: _categoryDescriptions[meta.id] ?? '',
                          isSelected: _focusArea == meta.id,
                          onTap: () => setState(() => _focusArea = meta.id),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ] else ...[
                      Text(
                        'STEP 2 OF 2',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: palette.primary,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'What should we call you?',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.6,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Optional. No password, no email, no signup. Just a name for your greeting.',
                        style: TextStyle(
                          fontSize: 14,
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: _nameController,
                        maxLength: 32,
                        style: TextStyle(
                          fontSize: 15,
                          color: palette.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Your first name (optional)',
                          hintStyle: TextStyle(
                            color: palette.textTertiary,
                          ),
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
                        onSubmitted: (_) => _finish(),
                      ),
                      const SizedBox(height: 16),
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
                    ],
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: PressableScale(
                        onTap: _saving
                            ? null
                            : () {
                                if (_step < 2) {
                                  setState(() => _step = 2);
                                } else {
                                  _finish();
                                }
                              },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: palette.primary,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            _step == 2
                                ? "Start Today's Lesson →"
                                : 'Continue →',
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
