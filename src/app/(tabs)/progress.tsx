import React, { useState, useCallback } from 'react';
import { View, Text, StyleSheet, ScrollView, TouchableOpacity, RefreshControl } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useFocusEffect, router } from 'expo-router';
import { Colors } from '@/constants/Colors';
import { Typography } from '@/constants/Typography';
import { Spacing } from '@/constants/Spacing';
import { PlantVisual } from '@/components/growth/PlantVisual';
import { UserStreak, UserProgress, Lesson } from '@/types';
import { getUserStreak, getCompletedLessons } from '@/utils/progress';
import { fetchAllLessons } from '@/utils/lessons';

export default function ProgressScreen() {
  const [streak, setStreak] = useState<UserStreak>({
    userId: 'local',
    currentStreak: 0,
    longestStreak: 0,
    lastCompletedDate: null,
  });
  const [completedList, setCompletedList] = useState<UserProgress[]>([]);
  const [lessonsMap, setLessonsMap] = useState<Record<string, Lesson>>({});
  const [refreshing, setRefreshing] = useState(false);

  const loadData = useCallback(async () => {
    const currentStreak = await getUserStreak();
    const progress = await getCompletedLessons();
    const all = await fetchAllLessons();

    const map: Record<string, Lesson> = {};
    all.forEach((l) => {
      map[l.id] = l;
    });

    setStreak(currentStreak);
    setCompletedList(progress);
    setLessonsMap(map);
  }, []);

  useFocusEffect(
    useCallback(() => {
      loadData();
    }, [loadData])
  );

  const onRefresh = async () => {
    setRefreshing(true);
    await loadData();
    setRefreshing(false);
  };

  return (
    <SafeAreaView style={styles.container} edges={['top']}>
      <ScrollView
        contentContainerStyle={styles.scroll}
        showsVerticalScrollIndicator={false}
        refreshControl={
          <RefreshControl refreshing={refreshing} onRefresh={onRefresh} tintColor={Colors.primary} />
        }
      >
        <View style={styles.header}>
          <Text style={styles.title}>Your Growth</Text>
          <Text style={styles.subtitle}>One small root at a time.</Text>
        </View>

        {/* Plant Growth Visual */}
        <View style={styles.plantSection}>
          <PlantVisual streak={streak.currentStreak} />
        </View>

        {/* Stats Grid */}
        <View style={styles.statsRow}>
          <View style={styles.statBox}>
            <Text style={styles.statNumber}>{streak.currentStreak}</Text>
            <Text style={styles.statLabel}>Current Streak</Text>
          </View>

          <View style={styles.statBox}>
            <Text style={styles.statNumber}>{streak.longestStreak}</Text>
            <Text style={styles.statLabel}>Best Streak</Text>
          </View>

          <View style={styles.statBox}>
            <Text style={styles.statNumber}>{completedList.length}</Text>
            <Text style={styles.statLabel}>Completed</Text>
          </View>
        </View>

        {/* Completed Lessons History */}
        <View style={styles.historySection}>
          <Text style={styles.sectionTitle}>LESSONS COMPLETED</Text>
          {completedList.length === 0 ? (
            <View style={styles.emptyCard}>
              <Text style={styles.emptyEmoji}>🌱</Text>
              <Text style={styles.emptyTitle}>No lessons completed yet</Text>
              <Text style={styles.emptySubtitle}>
                Take 2 minutes today to complete your first lesson and plant your seed.
              </Text>
              <TouchableOpacity
                style={styles.emptyButton}
                onPress={() => router.push('/(tabs)')}
              >
                <Text style={styles.emptyButtonText}>Start Today's Lesson →</Text>
              </TouchableOpacity>
            </View>
          ) : (
            <View style={styles.historyList}>
              {completedList.map((item) => {
                const lesson = lessonsMap[item.lessonId];
                const dateStr = new Date(item.completedAt).toLocaleDateString('en-US', {
                  month: 'short',
                  day: 'numeric',
                });

                return (
                  <TouchableOpacity
                    key={item.lessonId + item.completedAt}
                    style={styles.historyCard}
                    activeOpacity={0.8}
                    onPress={() => router.push(`/lesson/${item.lessonId}`)}
                  >
                    <View style={styles.historyCheck}>
                      <Text style={styles.historyCheckIcon}>✓</Text>
                    </View>
                    <View style={styles.historyDetails}>
                      <Text style={styles.historyTitle} numberOfLines={1}>
                        {lesson?.title || item.lessonId}
                      </Text>
                      <Text style={styles.historyMeta}>
                        {lesson?.category === 'health' ? '❤️ Health' : '💬 Communication'} • {dateStr}
                      </Text>
                    </View>
                  </TouchableOpacity>
                );
              })}
            </View>
          )}
        </View>
      </ScrollView>
    </SafeAreaView>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: Colors.background,
  },
  scroll: {
    paddingHorizontal: Spacing.screenPadding,
    paddingTop: Spacing.md,
    paddingBottom: Spacing.xxl,
  },
  header: {
    marginBottom: Spacing.lg,
  },
  title: {
    fontSize: Typography.size.xxl,
    fontWeight: Typography.weight.bold,
    color: Colors.textPrimary,
  },
  subtitle: {
    fontSize: Typography.size.sm,
    color: Colors.textSecondary,
    marginTop: 2,
  },
  plantSection: {
    marginBottom: Spacing.lg,
  },
  statsRow: {
    flexDirection: 'row',
    gap: Spacing.sm,
    marginBottom: Spacing.xl,
  },
  statBox: {
    flex: 1,
    backgroundColor: Colors.surface,
    paddingVertical: Spacing.md,
    borderRadius: 14,
    alignItems: 'center',
    borderWidth: 1,
    borderColor: Colors.border,
  },
  statNumber: {
    fontSize: Typography.size.xl,
    fontWeight: Typography.weight.bold,
    color: Colors.primary,
    marginBottom: 2,
  },
  statLabel: {
    fontSize: Typography.size.xs,
    color: Colors.textTertiary,
    fontWeight: Typography.weight.medium,
  },
  historySection: {
    marginBottom: Spacing.xl,
  },
  sectionTitle: {
    fontSize: Typography.size.xs,
    fontWeight: Typography.weight.semibold,
    color: Colors.textTertiary,
    letterSpacing: 1,
    marginBottom: Spacing.sm,
  },
  emptyCard: {
    backgroundColor: Colors.surface,
    borderRadius: 16,
    padding: Spacing.xl,
    alignItems: 'center',
    borderWidth: 1,
    borderColor: Colors.border,
  },
  emptyEmoji: {
    fontSize: 40,
    marginBottom: Spacing.sm,
  },
  emptyTitle: {
    fontSize: Typography.size.base,
    fontWeight: Typography.weight.bold,
    color: Colors.textPrimary,
    marginBottom: 4,
  },
  emptySubtitle: {
    fontSize: Typography.size.sm,
    color: Colors.textSecondary,
    textAlign: 'center',
    lineHeight: Typography.size.sm * Typography.lineHeight.relaxed,
    marginBottom: Spacing.md,
  },
  emptyButton: {
    backgroundColor: Colors.primaryPale,
    paddingHorizontal: Spacing.md,
    paddingVertical: Spacing.sm,
    borderRadius: 12,
  },
  emptyButtonText: {
    fontSize: Typography.size.sm,
    fontWeight: Typography.weight.semibold,
    color: Colors.primary,
  },
  historyList: {
    gap: Spacing.xs,
  },
  historyCard: {
    flexDirection: 'row',
    alignItems: 'center',
    backgroundColor: Colors.surface,
    padding: Spacing.md,
    borderRadius: 12,
    borderWidth: 1,
    borderColor: Colors.border,
    gap: Spacing.sm,
  },
  historyCheck: {
    width: 24,
    height: 24,
    borderRadius: 12,
    backgroundColor: Colors.primaryPale,
    alignItems: 'center',
    justifyContent: 'center',
  },
  historyCheckIcon: {
    fontSize: 12,
    fontWeight: Typography.weight.bold,
    color: Colors.primary,
  },
  historyDetails: {
    flex: 1,
  },
  historyTitle: {
    fontSize: Typography.size.sm,
    fontWeight: Typography.weight.semibold,
    color: Colors.textPrimary,
    marginBottom: 2,
  },
  historyMeta: {
    fontSize: Typography.size.xs,
    color: Colors.textTertiary,
  },
});
