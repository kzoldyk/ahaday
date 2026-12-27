import 'package:flutter/material.dart';
import '../constants/colors.dart';

class PlantStage {
  final String name;
  final String emoji;
  final int minStreak;
  final int maxStreak;
  final String quote;

  const PlantStage({
    required this.name,
    required this.emoji,
    required this.minStreak,
    required this.maxStreak,
    required this.quote,
  });
}

const List<PlantStage> plantStages = [
  PlantStage(
    name: 'Seed in Soil',
    emoji: '🌰',
    minStreak: 0,
    maxStreak: 0,
    quote: 'Every big tree started as a tiny quiet seed.',
  ),
  PlantStage(
    name: 'First Sprout',
    emoji: '🌱',
    minStreak: 1,
    maxStreak: 3,
    quote: 'You broke through the surface. Momentum is building.',
  ),
  PlantStage(
    name: 'Young Seedling',
    emoji: '🌿',
    minStreak: 4,
    maxStreak: 7,
    quote: 'Your roots are taking hold with daily curiosity.',
  ),
  PlantStage(
    name: 'Thriving Sapling',
    emoji: '🪴',
    minStreak: 8,
    maxStreak: 14,
    quote: 'Knowledge is becoming a natural reflex.',
  ),
  PlantStage(
    name: 'Flourishing Tree',
    emoji: '🌳',
    minStreak: 15,
    maxStreak: 29,
    quote: 'Strong trunk, deep roots. Consistent and steady.',
  ),
  PlantStage(
    name: 'Blossoming Garden',
    emoji: '🌸',
    minStreak: 30,
    maxStreak: 99999,
    quote: 'A transformed mindset bearing fruits every day.',
  ),
];

PlantStage getPlantStage(int streak) {
  for (final stage in plantStages) {
    if (streak <= stage.maxStreak) {
      return stage;
    }
  }
  return plantStages.last;
}

/// Overall growth progress from 0.0 to 1.0.
///
/// Each stage owns an equal slice of the bar so progress starts at 0.0 on day
/// zero and never drops backward as the streak moves into a new stage.
double plantProgress(int streak) {
  if (streak <= 0) return 0.0;
  final stage = getPlantStage(streak);
  final stageIndex = plantStages.indexOf(stage);
  final nextIndex = stageIndex + 1;
  if (nextIndex >= plantStages.length) return 1.0;
  final nextStage = plantStages[nextIndex];
  final span = nextStage.minStreak - stage.minStreak;
  final within = span <= 0
      ? 0.0
      : ((streak - stage.minStreak) / span).clamp(0.0, 1.0).toDouble();
  return ((stageIndex + within) / plantStages.length)
      .clamp(0.0, 1.0)
      .toDouble();
}

class PlantVisual extends StatelessWidget {
  final int streak;

  const PlantVisual({super.key, required this.streak});

  @override
  Widget build(BuildContext context) {
    final currentStage = getPlantStage(streak);
    final nextStageIndex = plantStages.indexOf(currentStage) + 1;
    final PlantStage? nextStage =
        nextStageIndex < plantStages.length ? plantStages[nextStageIndex] : null;

    final daysToNext = nextStage != null ? nextStage.minStreak - streak : 0;
    final stageIndex = plantStages.indexOf(currentStage);

    final double progress = plantProgress(streak);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryPale,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'LEVEL ${stageIndex + 1}: ${currentStage.name.toUpperCase()}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              Text(
                '🔥 $streak ${streak == 1 ? 'day' : 'days'}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Illustration circle
          Container(
            width: 130,
            height: 130,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primaryPale.withValues(alpha: 0.6),
            ),
            child: Text(
              currentStage.emoji,
              style: const TextStyle(fontSize: 60),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '"${currentStage.quote}"',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              fontStyle: FontStyle.italic,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          if (nextStage != null) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Next: ${nextStage.name}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '$daysToNext ${daysToNext == 1 ? 'day' : 'days'} left',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: AppColors.border,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
              ),
            ),
          ] else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.accentLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                '🌟 Master of Daily Growth',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
