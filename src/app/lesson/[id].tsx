import React, { useState, useEffect } from 'react';
import {
  View,
  Text,
  StyleSheet,
  ScrollView,
  TouchableOpacity,
  Share,
  ActivityIndicator,
} from 'react-native';
import { useLocalSearchParams, router } from 'expo-router';
import { SafeAreaView } from 'react-native-safe-area-context';
import { Colors } from '@/constants/Colors';
import { Typography } from '@/constants/Typography';
import { Spacing } from '@/constants/Spacing';
import { Lesson } from '@/types';
import { fetchLessonById } from '@/utils/lessons';
import { markLessonCompleted, isLessonCompleted } from '@/utils/progress';

export default function LessonScreen() {
  const { id } = useLocalSearchParams<{ id: string }>();
  const [lesson, setLesson] = useState<Lesson | null>(null);
  const [loading, setLoading] = useState<boolean>(true);
  const [isCompleted, setIsCompleted] = useState<boolean>(false);
  const [currentSection, setCurrentSection] = useState<number>(0);

  useEffect(() => {
    let isMounted = true;
    async function loadLesson() {
      if (!id) return;
      const data = await fetchLessonById(id);
      const completed = await isLessonCompleted(id);
      if (isMounted) {
        setLesson(data);
        setIsCompleted(completed);
        setLoading(false);
      }
    }
    loadLesson();
    return () => {
      isMounted = false;
    };
  }, [id]);

  const handleMarkAsDone = async () => {
    if (!lesson) return;
    await markLessonCompleted(lesson.id);
    setIsCompleted(true);
  };

  const handleShare = async () => {
    if (!lesson) return;
    try {
      await Share.share({
        title: lesson.title,
        message: `💡 Today's 2-minute insight from AhaDay:\n\n"${lesson.takeaway}"\n\n— from "${lesson.title}"`,
      });
    } catch {}
  };

  if (loading) {
    return (
      <SafeAreaView style={[styles.container, styles.center]}>
        <ActivityIndicator size="large" color={Colors.primary} />
      </SafeAreaView>
    );
  }

  if (!lesson) {
    return (
      <SafeAreaView style={[styles.container, styles.center]}>
        <Text style={styles.errorText}>Lesson not found</Text>
        <TouchableOpacity style={styles.doneButton} onPress={() => router.back()}>
          <Text style={styles.doneButtonText}>Go Back</Text>
        </TouchableOpacity>
      </SafeAreaView>
    );
  }

  const totalSections = (lesson.sections?.length || 0) + 2;

  return (
    <SafeAreaView style={styles.container} edges={['top', 'bottom']}>
      {/* Progress bar */}
      <View style={styles.progressContainer}>
        <TouchableOpacity onPress={() => router.back()} style={styles.backButton}>
          <Text style={styles.backText}>✕</Text>
        </TouchableOpacity>
        <View style={styles.progressBar}>
          <View
            style={[
              styles.progressFill,
              { width: `${Math.min(100, ((currentSection + 1) / totalSections) * 100)}%` },
            ]}
          />
        </View>
        <Text style={styles.progressText}>
          {Math.min(currentSection + 1, totalSections)}/{totalSections}
        </Text>
      </View>

      <ScrollView
        contentContainerStyle={styles.scroll}
        showsVerticalScrollIndicator={false}
        onScroll={(e) => {
          const { contentOffset, contentSize, layoutMeasurement } = e.nativeEvent;
          const maxScroll = contentSize.height - layoutMeasurement.height;
          if (maxScroll > 0) {
            const progress = contentOffset.y / maxScroll;
            setCurrentSection(Math.min(totalSections - 1, Math.round(progress * (totalSections - 1))));
          }
        }}
        scrollEventThrottle={32}
      >
        {/* Category badge */}
        <View style={styles.categoryBadge}>
          <Text style={styles.categoryText}>
            {lesson.category === 'health' ? '❤️ Health & Body' : '💬 Communication'}
          </Text>
        </View>

        {/* Title */}
        <Text style={styles.title}>{lesson.title}</Text>
        <Text style={styles.timeEstimate}>{lesson.estimatedMinutes} min read</Text>

        {/* Hook */}
        <View style={styles.hookCard}>
          <Text style={styles.hookText}>{lesson.hook}</Text>
        </View>

        {/* Sections */}
        {lesson.sections?.map((section, index) => (
          <View key={index} style={styles.section}>
            <Text style={styles.sectionHeading}>{section.heading}</Text>
            <Text style={styles.sectionBody}>{section.body}</Text>
          </View>
        ))}

        {/* Example */}
        {lesson.example ? (
          <View style={styles.exampleCard}>
            <Text style={styles.exampleLabel}>Real-world example</Text>
            <Text style={styles.exampleText}>{lesson.example}</Text>
          </View>
        ) : null}

        {/* Common mistake */}
        {lesson.commonMistake ? (
          <View style={styles.mistakeCard}>
            <Text style={styles.mistakeLabel}>Common mistake</Text>
            <Text style={styles.mistakeText}>{lesson.commonMistake}</Text>
          </View>
        ) : null}

        {/* Reflection */}
        <View style={styles.reflectionCard}>
          <Text style={styles.reflectionLabel}>Think about this</Text>
          <Text style={styles.reflectionText}>{lesson.reflection}</Text>
        </View>

        {/* Takeaway */}
        <View style={styles.takeawayCard}>
          <Text style={styles.takeawayLabel}>Key takeaway</Text>
          <Text style={styles.takeawayText}>{lesson.takeaway}</Text>
        </View>

        {/* Source */}
        <Text style={styles.source}>Source: {lesson.source}</Text>

        {/* Action Buttons */}
        <View style={styles.actionButtons}>
          <TouchableOpacity
            style={[styles.doneButton, isCompleted && styles.doneButtonCompleted]}
            activeOpacity={0.85}
            onPress={handleMarkAsDone}
          >
            <Text style={styles.doneButtonText}>
              {isCompleted ? 'Completed ✓' : 'Mark as done ✓'}
            </Text>
          </TouchableOpacity>

          <TouchableOpacity
            style={styles.shareButton}
            activeOpacity={0.85}
            onPress={handleShare}
          >
            <Text style={styles.shareButtonText}>Share insight ↗</Text>
          </TouchableOpacity>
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
  center: {
    alignItems: 'center',
    justifyContent: 'center',
    padding: Spacing.xl,
  },
  errorText: {
    fontSize: Typography.size.lg,
    color: Colors.textSecondary,
    marginBottom: Spacing.md,
  },
  progressContainer: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: Spacing.screenPadding,
    paddingVertical: Spacing.sm,
    gap: Spacing.sm,
  },
  backButton: {
    width: 32,
    height: 32,
    alignItems: 'center',
    justifyContent: 'center',
  },
  backText: {
    fontSize: Typography.size.base,
    color: Colors.textSecondary,
  },
  progressBar: {
    flex: 1,
    height: 4,
    backgroundColor: Colors.border,
    borderRadius: 2,
    overflow: 'hidden',
  },
  progressFill: {
    height: '100%',
    backgroundColor: Colors.primary,
    borderRadius: 2,
  },
  progressText: {
    fontSize: Typography.size.xs,
    color: Colors.textTertiary,
    minWidth: 28,
    textAlign: 'right',
  },
  scroll: {
    paddingHorizontal: Spacing.screenPadding,
    paddingBottom: Spacing.xxl,
  },
  categoryBadge: {
    alignSelf: 'flex-start',
    backgroundColor: Colors.primaryPale,
    paddingHorizontal: Spacing.sm,
    paddingVertical: 4,
    borderRadius: 20,
    marginBottom: Spacing.md,
    marginTop: Spacing.sm,
  },
  categoryText: {
    fontSize: Typography.size.xs,
    color: Colors.primary,
    fontWeight: Typography.weight.medium,
  },
  title: {
    fontSize: Typography.size.xl,
    fontWeight: Typography.weight.bold,
    color: Colors.textPrimary,
    lineHeight: Typography.size.xl * Typography.lineHeight.normal,
    marginBottom: Spacing.xs,
  },
  timeEstimate: {
    fontSize: Typography.size.sm,
    color: Colors.textTertiary,
    marginBottom: Spacing.lg,
  },
  hookCard: {
    backgroundColor: Colors.primaryPale,
    borderRadius: 12,
    padding: Spacing.md,
    marginBottom: Spacing.lg,
  },
  hookText: {
    fontSize: Typography.size.md,
    color: Colors.primary,
    lineHeight: Typography.size.md * Typography.lineHeight.relaxed,
    fontWeight: Typography.weight.medium,
  },
  section: {
    marginBottom: Spacing.lg,
    paddingBottom: Spacing.lg,
    borderBottomWidth: 1,
    borderBottomColor: Colors.border,
  },
  sectionHeading: {
    fontSize: Typography.size.md,
    fontWeight: Typography.weight.semibold,
    color: Colors.textPrimary,
    marginBottom: Spacing.sm,
  },
  sectionBody: {
    fontSize: Typography.size.base,
    color: Colors.textSecondary,
    lineHeight: Typography.size.base * Typography.lineHeight.relaxed,
  },
  exampleCard: {
    backgroundColor: Colors.surface,
    borderRadius: 12,
    padding: Spacing.md,
    marginBottom: Spacing.md,
    borderWidth: 1,
    borderColor: Colors.border,
  },
  exampleLabel: {
    fontSize: Typography.size.xs,
    fontWeight: Typography.weight.semibold,
    color: Colors.textSecondary,
    marginBottom: 4,
    letterSpacing: 0.5,
  },
  exampleText: {
    fontSize: Typography.size.base,
    color: Colors.textPrimary,
    lineHeight: Typography.size.base * Typography.lineHeight.relaxed,
  },
  mistakeCard: {
    backgroundColor: '#FFF5F5',
    borderRadius: 12,
    padding: Spacing.md,
    marginBottom: Spacing.md,
    borderWidth: 1,
    borderColor: '#FED7D7',
  },
  mistakeLabel: {
    fontSize: Typography.size.xs,
    fontWeight: Typography.weight.semibold,
    color: Colors.error,
    marginBottom: 4,
    letterSpacing: 0.5,
  },
  mistakeText: {
    fontSize: Typography.size.base,
    color: Colors.textPrimary,
    lineHeight: Typography.size.base * Typography.lineHeight.relaxed,
  },
  reflectionCard: {
    backgroundColor: Colors.accentLight,
    borderRadius: 12,
    padding: Spacing.md,
    marginBottom: Spacing.md,
  },
  reflectionLabel: {
    fontSize: Typography.size.xs,
    fontWeight: Typography.weight.semibold,
    color: Colors.accent,
    letterSpacing: 0.5,
    marginBottom: Spacing.xs,
  },
  reflectionText: {
    fontSize: Typography.size.base,
    color: Colors.textPrimary,
    lineHeight: Typography.size.base * Typography.lineHeight.relaxed,
  },
  takeawayCard: {
    backgroundColor: Colors.surface,
    borderRadius: 12,
    padding: Spacing.md,
    marginBottom: Spacing.md,
    borderWidth: 1,
    borderColor: Colors.primaryLight,
  },
  takeawayLabel: {
    fontSize: Typography.size.xs,
    fontWeight: Typography.weight.semibold,
    color: Colors.primary,
    letterSpacing: 0.5,
    marginBottom: Spacing.xs,
  },
  takeawayText: {
    fontSize: Typography.size.base,
    color: Colors.textPrimary,
    lineHeight: Typography.size.base * Typography.lineHeight.relaxed,
    fontWeight: Typography.weight.medium,
  },
  source: {
    fontSize: Typography.size.xs,
    color: Colors.textTertiary,
    marginBottom: Spacing.xl,
  },
  actionButtons: {
    gap: Spacing.sm,
    marginTop: Spacing.sm,
  },
  doneButton: {
    backgroundColor: Colors.primary,
    borderRadius: 14,
    paddingVertical: Spacing.md,
    alignItems: 'center',
  },
  doneButtonCompleted: {
    backgroundColor: Colors.primaryLight,
  },
  doneButtonText: {
    fontSize: Typography.size.md,
    fontWeight: Typography.weight.bold,
    color: '#FFFFFF',
  },
  shareButton: {
    backgroundColor: Colors.surface,
    borderRadius: 14,
    paddingVertical: Spacing.md,
    alignItems: 'center',
    borderWidth: 1,
    borderColor: Colors.border,
  },
  shareButtonText: {
    fontSize: Typography.size.md,
    fontWeight: Typography.weight.semibold,
    color: Colors.primary,
  },
});
