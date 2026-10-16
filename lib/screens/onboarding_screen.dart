import 'package:flutter/material.dart';
import '../constants/colors.dart';
import '../models/lesson.dart';
import '../services/storage_service.dart';
import 'main_tab_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 1;
  String _focusArea = 'both';
  String _lessonTime = 'morning';
  final TextEditingController _nameController = TextEditingController();

  Future<void> _finish() async {
    final data = OnboardingData(
      focusArea: _focusArea,
      lessonTime: _lessonTime,
      name: _nameController.text.trim().isEmpty ? null : _nameController.text.trim(),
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
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _step > 1
                      ? TextButton(
                          onPressed: () => setState(() => _step--),
                          child: const Text('← Back',
                              style: TextStyle(color: AppColors.textSecondary)),
                        )
                      : const SizedBox(width: 60),
                  Row(
                    children: [1, 2, 3].map((s) {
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
                  _step == 3
                      ? TextButton(
                          onPressed: _finish,
                          child: const Text('Skip',
                              style: TextStyle(color: AppColors.textSecondary)),
                        )
                      : const SizedBox(width: 60),
                ],
              ),
            ),
            // Body Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_step == 1) ...[
                      const Text(
                        'STEP 1 OF 3',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'What do you want to learn first?',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'One actionable 2-minute insight every single day.',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildOptionCard(
                        emoji: '❤️',
                        title: 'Health & Body Basics',
                        desc: 'Energy, sleep, minerals, and signals your body sends.',
                        isSelected: _focusArea == 'health',
                        onTap: () => setState(() => _focusArea = 'health'),
                      ),
                      const SizedBox(height: 12),
                      _buildOptionCard(
                        emoji: '💬',
                        title: 'Communication & Confidence',
                        desc: 'Pausing before speaking, freeze response, and saying no.',
                        isSelected: _focusArea == 'communication',
                        onTap: () => setState(() => _focusArea = 'communication'),
                      ),
                      const SizedBox(height: 12),
                      _buildOptionCard(
                        emoji: '🌱',
                        title: 'A bit of both',
                        desc: 'Rotate daily between body awareness and human skills.',
                        isSelected: _focusArea == 'both',
                        onTap: () => setState(() => _focusArea = 'both'),
                      ),
                    ] else if (_step == 2) ...[
                      const Text(
                        'STEP 2 OF 3',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'When fits your routine best?',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Consistency beats intensity. 2 quiet minutes for yourself.',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildOptionCard(
                        emoji: '☀️',
                        title: 'Morning (with coffee/chai)',
                        desc: 'Kick off your day with an aha moment.',
                        isSelected: _lessonTime == 'morning',
                        onTap: () => setState(() => _lessonTime = 'morning'),
                      ),
                      const SizedBox(height: 12),
                      _buildOptionCard(
                        emoji: '🌙',
                        title: 'Evening (winding down)',
                        desc: 'Reflect and close out your day with intention.',
                        isSelected: _lessonTime == 'evening',
                        onTap: () => setState(() => _lessonTime = 'evening'),
                      ),
                      const SizedBox(height: 12),
                      _buildOptionCard(
                        emoji: '✨',
                        title: 'Surprise me',
                        desc: 'Whenever you open the app, your daily lesson is ready.',
                        isSelected: _lessonTime == 'surprise',
                        onTap: () => setState(() => _lessonTime = 'surprise'),
                      ),
                    ] else if (_step == 3) ...[
                      const Text(
                        'FINAL STEP',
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
                        'No password. No email. No signup. Just a name for your greeting.',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      TextField(
                        controller: _nameController,
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: 'Your first name (optional)',
                          hintStyle: const TextStyle(color: AppColors.textTertiary),
                          filled: true,
                          fillColor: AppColors.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: AppColors.border, width: 1.5),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: AppColors.primary, width: 2),
                          ),
                        ),
                        onSubmitted: (_) => _finish(),
                      ),
                      const SizedBox(height: 16),
                      const Row(
                        children: [
                          Text('🔒', style: TextStyle(fontSize: 14)),
                          SizedBox(width: 6),
                          Text(
                            'Your data stays strictly local on your device.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textTertiary,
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
                        onPressed: () {
                          if (_step < 3) {
                            setState(() => _step++);
                          } else {
                            _finish();
                          }
                        },
                        child: Text(
                          _step == 3 ? "Start Today's Lesson →" : 'Continue →',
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
