import React from 'react';
import { View, Text, StyleSheet } from 'react-native';
import { Colors } from '@/constants/Colors';
import { Typography } from '@/constants/Typography';
import { Spacing } from '@/constants/Spacing';

interface PlantVisualProps {
  streak: number;
}

interface PlantStage {
  name: string;
  emoji: string;
  minStreak: number;
  maxStreak: number;
  quote: string;
}

const STAGES: PlantStage[] = [
  {
    name: 'Seed in Soil',
    emoji: '🌰',
    minStreak: 0,
    maxStreak: 0,
    quote: 'Every big tree started as a tiny quiet seed.',
  },
  {
    name: 'First Sprout',
    emoji: '🌱',
    minStreak: 1,
    maxStreak: 3,
    quote: 'You broke through the surface. Momentum is building.',
  },
  {
    name: 'Young Seedling',
    emoji: '🌿',
    minStreak: 4,
    maxStreak: 7,
    quote: 'Your roots are taking hold with daily curiosity.',
  },
  {
    name: 'Thriving Sapling',
    emoji: '🪴',
    minStreak: 8,
    maxStreak: 14,
    quote: 'Knowledge is becoming a natural reflex.',
  },
  {
    name: 'Flourishing Tree',
    emoji: '🌳',
    minStreak: 15,
    maxStreak: 29,
    quote: 'Strong trunk, deep roots. Consistent and steady.',
  },
  {
    name: 'Blossoming Garden',
    emoji: '🌸',
    minStreak: 30,
    maxStreak: Infinity,
    quote: 'A transformed mindset bearing fruits every day.',
  },
];

export function getPlantStage(streak: number): PlantStage {
  for (const stage of STAGES) {
    if (streak <= stage.maxStreak) {
      return stage;
    }
  }
  return STAGES[STAGES.length - 1];
}

export function PlantVisual({ streak }: PlantVisualProps) {
  const currentStage = getPlantStage(streak);
  const nextStage = STAGES.find((s) => s.minStreak > streak);

  const daysToNext = nextStage ? nextStage.minStreak - streak : 0;
  const stageIndex = STAGES.indexOf(currentStage);
  const progressPercent = nextStage
    ? Math.min(
        100,
        Math.max(
          10,
          ((streak - currentStage.minStreak + 1) /
            (nextStage.minStreak - currentStage.minStreak + 1)) *
            100
        )
      )
    : 100;

  return (
    <View style={styles.card}>
      <View style={styles.badgeRow}>
        <View style={styles.stageBadge}>
          <Text style={styles.stageBadgeText}>
            LEVEL {stageIndex + 1}: {currentStage.name.toUpperCase()}
          </Text>
        </View>
        <Text style={styles.streakCount}>
          🔥 {streak} {streak === 1 ? 'day' : 'days'}
        </Text>
      </View>

      {/* Visual illustration center */}
      <View style={styles.plantCircle}>
        <View style={styles.plantBackdrop} />
        <Text style={styles.plantEmoji}>{currentStage.emoji}</Text>
        <View style={styles.soilBase}>
          <Text style={styles.soilEmoji}>🪴</Text>
        </View>
      </View>

      <Text style={styles.quote}>"{currentStage.quote}"</Text>

      {/* Progress to next level */}
      {nextStage ? (
        <View style={styles.progressContainer}>
          <View style={styles.progressLabels}>
            <Text style={styles.progressLabelLeft}>Next: {nextStage.name}</Text>
            <Text style={styles.progressLabelRight}>
              {daysToNext} {daysToNext === 1 ? 'day' : 'days'} left
            </Text>
          </View>
          <View style={styles.progressBar}>
            <View style={[styles.progressFill, { width: `${progressPercent}%` }]} />
          </View>
        </View>
      ) : (
        <View style={styles.maxStageNotice}>
          <Text style={styles.maxStageText}>🌟 Master of Daily Growth</Text>
        </View>
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  card: {
    backgroundColor: Colors.surface,
    borderRadius: 20,
    padding: Spacing.lg,
    borderWidth: 1,
    borderColor: Colors.border,
    alignItems: 'center',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 2 },
    shadowOpacity: 0.05,
    shadowRadius: 10,
    elevation: 2,
  },
  badgeRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    width: '100%',
    marginBottom: Spacing.md,
  },
  stageBadge: {
    backgroundColor: Colors.primaryPale,
    paddingHorizontal: Spacing.sm,
    paddingVertical: 4,
    borderRadius: 8,
  },
  stageBadgeText: {
    fontSize: Typography.size.xs,
    fontWeight: Typography.weight.bold,
    color: Colors.primary,
    letterSpacing: 0.8,
  },
  streakCount: {
    fontSize: Typography.size.sm,
    fontWeight: Typography.weight.bold,
    color: Colors.accent,
  },
  plantCircle: {
    width: 140,
    height: 140,
    alignItems: 'center',
    justifyContent: 'center',
    marginVertical: Spacing.md,
    position: 'relative',
  },
  plantBackdrop: {
    position: 'absolute',
    width: 130,
    height: 130,
    borderRadius: 65,
    backgroundColor: Colors.primaryPale,
    opacity: 0.7,
  },
  plantEmoji: {
    fontSize: 64,
    zIndex: 2,
  },
  soilBase: {
    position: 'absolute',
    bottom: 4,
    opacity: 0.25,
  },
  soilEmoji: {
    fontSize: 24,
  },
  quote: {
    fontSize: Typography.size.sm,
    color: Colors.textSecondary,
    fontStyle: 'italic',
    textAlign: 'center',
    lineHeight: Typography.size.sm * Typography.lineHeight.relaxed,
    marginBottom: Spacing.lg,
    paddingHorizontal: Spacing.sm,
  },
  progressContainer: {
    width: '100%',
  },
  progressLabels: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    marginBottom: 6,
  },
  progressLabelLeft: {
    fontSize: Typography.size.xs,
    fontWeight: Typography.weight.medium,
    color: Colors.textSecondary,
  },
  progressLabelRight: {
    fontSize: Typography.size.xs,
    fontWeight: Typography.weight.semibold,
    color: Colors.primary,
  },
  progressBar: {
    height: 8,
    backgroundColor: Colors.border,
    borderRadius: 4,
    overflow: 'hidden',
  },
  progressFill: {
    height: '100%',
    backgroundColor: Colors.primary,
    borderRadius: 4,
  },
  maxStageNotice: {
    backgroundColor: Colors.accentLight,
    paddingVertical: Spacing.xs,
    paddingHorizontal: Spacing.md,
    borderRadius: 12,
  },
  maxStageText: {
    fontSize: Typography.size.xs,
    fontWeight: Typography.weight.bold,
    color: Colors.accent,
  },
});
