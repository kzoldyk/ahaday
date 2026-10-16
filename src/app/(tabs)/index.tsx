import React, { useState, useCallback } from 'react';
import { View, Text, StyleSheet, ScrollView, TouchableOpacity, RefreshControl } from 'react-native';
import { router, useFocusEffect } from 'expo-router';
import { SafeAreaView } from 'react-native-safe-area-context';
import AsyncStorage from '@react-native-async-storage/async-storage';
import { Colors } from '@/constants/Colors';
import { Typography } from '@/constants/Typography';
import { Spacing } from '@/constants/Spacing';
import { Lesson, UserStreak, OnboardingData } from '@/types';
import { fetchAllLessons } from '@/utils/lessons';
import { getUserStreak, isLessonCompleted } from '@/utils/progress';
import { ONBOARDING_COMPLETED_KEY, ONBOARDING_STORAGE_KEY } from '@/app/onboarding';

export default function HomeScreen() {
  const [todaysLesson, setTodaysLesson] = useState<Lesson | null>(null);
  const [streak, setStreak] = useState<UserStreak>({
    userId: 'local',
    currentStreak: 0,
    longestStreak: 0,
    lastCompletedDate: null,
  });
  const [isCompleted, setIsCompleted] = useState<boolean>(false);
  const [userName, setUserName] = useState<string>('');
  const [refreshing, setRefreshing] = useState(false);

  const loadData = useCallback(async () => {
    // 1. Check onboarding
    const completed = await AsyncStorage.getItem(ONBOARDING_COMPLETED_KEY);
    if (!completed) {
      router.replace('/onboarding');
      return;
    }

    // 2. Load user onboarding profile
    const rawProfile = await AsyncStorage.getItem(ONBOARDING_STORAGE_KEY);
    if (rawProfile) {
      try {
        const parsed: OnboardingData = JSON.parse(rawProfile);
        if (parsed.name) {
          setUserName(parsed.name);
        }
      } catch {}
    }

    // 3. Load streak
    const currentStreak = await getUserStreak();
    setStreak(currentStreak);

    // 4. Load lessons
    const lessons = await fetchAllLessons();
    if (lessons.length > 0) {
      // Pick first lesson or one tailored to focus area
      const primary = lessons[0];
      setTodaysLesson(primary);
      const done = await isLessonCompleted(primary.id);
      setIsCompleted(done);
    }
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

  const getGreeting = () => {
    const hour = new Date().getHours();
    const timeOfDay = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';
    if (userName) {
      return `${timeOfDay}, ${userName} 🌱`;
    }
    return `${timeOfDay} 🌱`;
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
        {/* Header */}
        <View style={styles.header}>
          <Text style={styles.greeting}>{getGreeting()}</Text>
          <Text style={styles.date}>
            {new Date().toLocaleDateString('en-US', {
              weekday: 'long',
              day: 'numeric',
              month: 'long',
            })}
          </Text>
        </View>

        {/* Streak */}
        <View style={styles.streakRow}>
          <Text style={styles.streakEmoji}>{streak.currentStreak > 0 ? '🔥' : '🌱'}</Text>
          <Text style={styles.streakText}>
            {streak.currentStreak > 0
              ? `${streak.currentStreak} day streak`
              : 'Start your streak today'}
          </Text>
        </View>

        {/* Today's lesson card */}
        {todaysLesson && (
          <View style={styles.section}>
            <View style={styles.sectionHeaderRow}>
              <Text style={styles.sectionLabel}>TODAY'S LESSON</Text>
              {isCompleted && (
                <View style={styles.completedPill}>
                  <Text style={styles.completedPillText}>✓ Completed</Text>
                </View>
              )}
            </View>
            <TouchableOpacity
              style={[styles.lessonCard, isCompleted && styles.lessonCardCompleted]}
              activeOpacity={0.85}
              onPress={() => router.push(`/lesson/${todaysLesson.id}`)}
            >
              <View style={styles.categoryBadge}>
                <Text style={styles.categoryText}>
                  {todaysLesson.category === 'health' ? '❤️ Health & Body' : '💬 Communication'}
                </Text>
              </View>
              <Text style={styles.lessonTitle}>{todaysLesson.title}</Text>
              <Text style={styles.lessonHook} numberOfLines={2}>
                {todaysLesson.hook}
              </Text>
              <View style={styles.lessonFooter}>
                <Text style={styles.timeEstimate}>
                  {todaysLesson.estimatedMinutes} min read
                </Text>
                <Text style={[styles.startCta, isCompleted && styles.completedCta]}>
                  {isCompleted ? 'Review lesson →' : 'Start →'}
                </Text>
              </View>
            </TouchableOpacity>
          </View>
        )}

        {/* Quick explore */}
        <View style={styles.section}>
          <Text style={styles.sectionLabel}>EXPLORE TOPICS</Text>
          <View style={styles.categoryCards}>
            <TouchableOpacity
              style={[styles.categoryCard, { backgroundColor: '#FFEAEA' }]}
              activeOpacity={0.8}
              onPress={() => router.push('/(tabs)/explore')}
            >
              <Text style={styles.categoryCardEmoji}>❤️</Text>
              <Text style={styles.categoryCardLabel}>Health & Body</Text>
            </TouchableOpacity>
            <TouchableOpacity
              style={[styles.categoryCard, { backgroundColor: '#EAF0FF' }]}
              activeOpacity={0.8}
              onPress={() => router.push('/(tabs)/explore')}
            >
              <Text style={styles.categoryCardEmoji}>💬</Text>
              <Text style={styles.categoryCardLabel}>Communication</Text>
            </TouchableOpacity>
          </View>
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
    paddingBottom: Spacing.xxl,
  },
  header: {
    marginTop: Spacing.lg,
    marginBottom: Spacing.xs,
  },
  greeting: {
    fontSize: Typography.size.xxl,
    fontWeight: Typography.weight.bold,
    color: Colors.textPrimary,
  },
  date: {
    fontSize: Typography.size.sm,
    color: Colors.textSecondary,
    marginTop: 4,
  },
  streakRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: Spacing.xs,
    marginBottom: Spacing.lg,
    marginTop: Spacing.xs,
  },
  streakEmoji: {
    fontSize: 18,
  },
  streakText: {
    fontSize: Typography.size.sm,
    color: Colors.streakActive,
    fontWeight: Typography.weight.semibold,
  },
  section: {
    marginBottom: Spacing.xl,
  },
  sectionHeaderRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginBottom: Spacing.sm,
  },
  sectionLabel: {
    fontSize: Typography.size.xs,
    fontWeight: Typography.weight.semibold,
    color: Colors.textTertiary,
    letterSpacing: 1,
  },
  completedPill: {
    backgroundColor: Colors.primaryPale,
    paddingHorizontal: Spacing.sm,
    paddingVertical: 2,
    borderRadius: 12,
  },
  completedPillText: {
    fontSize: Typography.size.xs,
    color: Colors.primary,
    fontWeight: Typography.weight.semibold,
  },
  lessonCard: {
    backgroundColor: Colors.surface,
    borderRadius: 16,
    padding: Spacing.lg,
    borderWidth: 1,
    borderColor: Colors.border,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 2 },
    shadowOpacity: 0.06,
    shadowRadius: 8,
    elevation: 2,
  },
  lessonCardCompleted: {
    borderColor: Colors.primaryLight,
  },
  categoryBadge: {
    alignSelf: 'flex-start',
    backgroundColor: Colors.primaryPale,
    paddingHorizontal: Spacing.sm,
    paddingVertical: 4,
    borderRadius: 20,
    marginBottom: Spacing.sm,
  },
  categoryText: {
    fontSize: Typography.size.xs,
    color: Colors.primary,
    fontWeight: Typography.weight.medium,
  },
  lessonTitle: {
    fontSize: Typography.size.lg,
    fontWeight: Typography.weight.bold,
    color: Colors.textPrimary,
    lineHeight: Typography.size.lg * Typography.lineHeight.normal,
    marginBottom: Spacing.sm,
  },
  lessonHook: {
    fontSize: Typography.size.base,
    color: Colors.textSecondary,
    lineHeight: Typography.size.base * Typography.lineHeight.relaxed,
    marginBottom: Spacing.md,
  },
  lessonFooter: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
  },
  timeEstimate: {
    fontSize: Typography.size.sm,
    color: Colors.textTertiary,
  },
  startCta: {
    fontSize: Typography.size.base,
    color: Colors.primary,
    fontWeight: Typography.weight.semibold,
  },
  completedCta: {
    color: Colors.primaryLight,
  },
  categoryCards: {
    flexDirection: 'row',
    gap: Spacing.sm,
  },
  categoryCard: {
    flex: 1,
    borderRadius: 12,
    padding: Spacing.md,
    alignItems: 'center',
    gap: Spacing.xs,
  },
  categoryCardEmoji: {
    fontSize: 28,
  },
  categoryCardLabel: {
    fontSize: Typography.size.sm,
    fontWeight: Typography.weight.medium,
    color: Colors.textPrimary,
    textAlign: 'center',
  },
});
