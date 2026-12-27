import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../models/lesson.dart';
import '../services/storage_service.dart';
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
      MaterialPageRoute(builder: (_) => const MainTabScreen()),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Widget _buildOptionCard({
    required String emoji,
    required String title,
    required String desc,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryPale : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 28)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    desc,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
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
                      ? TextButton(
                          onPressed: () => setState(() => _step = 1),
                          child: const Text(
                            '← Back',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        )
                      : const SizedBox(width: 72),
                  Row(
                    children: [1, 2].map((s) {
                      final isActive = _step == s;
                      final isCompleted = _step > s;
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: isActive ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isActive
                              ? AppColors.primary
                              : isCompleted
                                  ? AppColors.primaryLight
                                  : AppColors.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    }).toList(),
                  ),
                  TextButton(
                    onPressed: _finish,
                    child: const Text(
                      'Skip',
                      style: TextStyle(color: AppColors.textSecondary),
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
                      const Text(
                        'STEP 1 OF 2',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'What do you want to scroll?',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'One short, useful read every day. 1 to 3 minutes.',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildOptionCard(
                        emoji: '✨',
                        title: 'All topics',
                        desc: 'A mix from every pillar, rotated daily.',
                        isSelected: _focusArea == 'all',
                        onTap: () => setState(() => _focusArea = 'all'),
                      ),
                      const SizedBox(height: 12),
                      for (final meta in categoryMeta.values) ...[
                        _buildOptionCard(
                          emoji: meta.emoji,
                          title: meta.label,
                          desc: _categoryDescriptions[meta.id] ?? '',
                          isSelected: _focusArea == meta.id,
                          onTap: () => setState(() => _focusArea = meta.id),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ] else ...[
                      const Text(
                        'STEP 2 OF 2',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'What should we call you?',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Optional. No password, no email, no signup. Just a name for your greeting.',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: _nameController,
                        maxLength: 32,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Your first name (optional)',
                          hintStyle: const TextStyle(
                            color: AppColors.textTertiary,
                          ),
                          filled: true,
                          fillColor: AppColors.surface,
                          counterText: '',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide:
                                const BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                              width: 1.5,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 2,
                            ),
                          ),
                        ),
                        onSubmitted: (_) => _finish(),
                      ),
                      const SizedBox(height: 16),
                      const Row(
                        children: [
                          Text('🔒', style: TextStyle(fontSize: 14)),
                          SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Your data stays strictly local on your device.',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textTertiary,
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
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          elevation: 0,
                        ),
                        onPressed: _saving
                            ? null
                            : () {
                                if (_step < 2) {
                                  setState(() => _step = 2);
                                } else {
                                  _finish();
                                }
                              },
                        child: Text(
                          _step == 2
                              ? "Start Today's Lesson →"
                              : 'Continue →',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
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
