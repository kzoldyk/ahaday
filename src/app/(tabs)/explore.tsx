import React, { useState, useCallback, useMemo } from 'react';
import { View, Text, StyleSheet, ScrollView, TouchableOpacity } from 'react-native';
import { SafeAreaView } from 'react-native-safe-area-context';
import { useFocusEffect, router } from 'expo-router';
import { Colors } from '@/constants/Colors';
import { Typography } from '@/constants/Typography';
import { Spacing } from '@/constants/Spacing';
import { Lesson, Category } from '@/types';
import { fetchAllLessons } from '@/utils/lessons';
import { getCompletedLessons } from '@/utils/progress';

export default function ExploreScreen() {
  const [lessons, setLessons] = useState<Lesson[]>([]);
  const [completedIds, setCompletedIds] = useState<Set<string>>(new Set());
  const [selectedCategory, setSelectedCategory] = useState<'all' | Category>('all');
  const [selectedTag, setSelectedTag] = useState<string>('all');

  const loadData = useCallback(async () => {
    const list = await fetchAllLessons();
    const progress = await getCompletedLessons();
    setLessons(list);
    setCompletedIds(new Set(progress.map((p) => p.lessonId)));
  }, []);

  useFocusEffect(
    useCallback(() => {
      loadData();
    }, [loadData])
  );

  const availableTags = useMemo(() => {
    const tags = new Set<string>();
    lessons.forEach((l) => {
      if (selectedCategory === 'all' || l.category === selectedCategory) {
        l.tags?.forEach((t) => tags.add(t));
      }
    });
    return ['all', ...Array.from(tags)];
  }, [lessons, selectedCategory]);

  const filteredLessons = useMemo(() => {
    return lessons.filter((l) => {
      const matchCategory = selectedCategory === 'all' || l.category === selectedCategory;
      const matchTag = selectedTag === 'all' || l.tags?.includes(selectedTag);
      return matchCategory && matchTag;
    });
  }, [lessons, selectedCategory, selectedTag]);

  return (
    <SafeAreaView style={styles.container} edges={['top']}>
      <ScrollView contentContainerStyle={styles.scroll} showsVerticalScrollIndicator={false}>
        <View style={styles.header}>
          <Text style={styles.title}>Explore</Text>
          <Text style={styles.subtitle}>Curated 2-minute daily wisdom</Text>
        </View>

        {/* Category Filter Pills */}
        <View style={styles.categoryPills}>
          <TouchableOpacity
            style={[
              styles.categoryPill,
              selectedCategory === 'all' && styles.categoryPillActive,
            ]}
            onPress={() => {
              setSelectedCategory('all');
              setSelectedTag('all');
            }}
          >
            <Text
              style={[
                styles.categoryPillText,
                selectedCategory === 'all' && styles.categoryPillTextActive,
              ]}
            >
              All Topics
            </Text>
          </TouchableOpacity>

          <TouchableOpacity
            style={[
              styles.categoryPill,
              selectedCategory === 'health' && styles.categoryPillActive,
            ]}
            onPress={() => {
              setSelectedCategory('health');
              setSelectedTag('all');
            }}
          >
            <Text
              style={[
                styles.categoryPillText,
                selectedCategory === 'health' && styles.categoryPillTextActive,
              ]}
            >
              ❤️ Health & Body
            </Text>
          </TouchableOpacity>

          <TouchableOpacity
            style={[
              styles.categoryPill,
              selectedCategory === 'communication' && styles.categoryPillActive,
            ]}
            onPress={() => {
              setSelectedCategory('communication');
              setSelectedTag('all');
            }}
          >
            <Text
              style={[
                styles.categoryPillText,
                selectedCategory === 'communication' && styles.categoryPillTextActive,
              ]}
            >
              💬 Communication
            </Text>
          </TouchableOpacity>
        </View>

        {/* Tag chips horizontal scroll */}
        {availableTags.length > 1 && (
          <ScrollView
            horizontal
            showsHorizontalScrollIndicator={false}
            contentContainerStyle={styles.tagChipsRow}
          >
            {availableTags.map((tag) => (
              <TouchableOpacity
                key={tag}
                style={[styles.tagChip, selectedTag === tag && styles.tagChipActive]}
                onPress={() => setSelectedTag(tag)}
              >
                <Text
                  style={[
                    styles.tagChipText,
                    selectedTag === tag && styles.tagChipTextActive,
                  ]}
                >
                  {tag === 'all' ? 'All Tags' : `#${tag}`}
                </Text>
              </TouchableOpacity>
            ))}
          </ScrollView>
        )}

        {/* Lessons List */}
        <View style={styles.list}>
          {filteredLessons.map((item) => {
            const isDone = completedIds.has(item.id);

            return (
              <TouchableOpacity
                key={item.id}
                style={[styles.card, isDone && styles.cardDone]}
                activeOpacity={0.8}
                onPress={() => router.push(`/lesson/${item.id}`)}
              >
                <View style={styles.cardHeader}>
                  <View style={styles.badge}>
                    <Text style={styles.badgeText}>
                      {item.category === 'health' ? '❤️ Health' : '💬 Communication'}
                    </Text>
                  </View>
                  {isDone ? (
                    <Text style={styles.doneStatus}>✓ Done</Text>
                  ) : (
                    <Text style={styles.minStatus}>{item.estimatedMinutes} min</Text>
                  )}
                </View>

                <Text style={styles.cardTitle}>{item.title}</Text>
                <Text style={styles.cardHook} numberOfLines={2}>
                  {item.hook}
                </Text>

                <View style={styles.cardFooter}>
                  <View style={styles.tagsPreview}>
                    {item.tags.slice(0, 3).map((t) => (
                      <Text key={t} style={styles.tagText}>
                        #{t}
                      </Text>
                    ))}
                  </View>
                  <Text style={styles.readLink}>Read →</Text>
                </View>
              </TouchableOpacity>
            );
          })}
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
    marginBottom: Spacing.md,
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
  categoryPills: {
    flexDirection: 'row',
    gap: Spacing.xs,
    marginBottom: Spacing.md,
  },
  categoryPill: {
    paddingHorizontal: Spacing.md,
    paddingVertical: Spacing.xs,
    borderRadius: 20,
    backgroundColor: Colors.surface,
    borderWidth: 1,
    borderColor: Colors.border,
  },
  categoryPillActive: {
    backgroundColor: Colors.primary,
    borderColor: Colors.primary,
  },
  categoryPillText: {
    fontSize: Typography.size.xs,
    fontWeight: Typography.weight.medium,
    color: Colors.textSecondary,
  },
  categoryPillTextActive: {
    color: '#FFFFFF',
    fontWeight: Typography.weight.bold,
  },
  tagChipsRow: {
    gap: Spacing.xs,
    marginBottom: Spacing.lg,
  },
  tagChip: {
    paddingHorizontal: Spacing.sm,
    paddingVertical: 4,
    borderRadius: 8,
    backgroundColor: Colors.surface,
    borderWidth: 1,
    borderColor: Colors.border,
  },
  tagChipActive: {
    backgroundColor: Colors.primaryPale,
    borderColor: Colors.primaryLight,
  },
  tagChipText: {
    fontSize: Typography.size.xs,
    color: Colors.textSecondary,
  },
  tagChipTextActive: {
    color: Colors.primary,
    fontWeight: Typography.weight.semibold,
  },
  list: {
    gap: Spacing.md,
  },
  card: {
    backgroundColor: Colors.surface,
    borderRadius: 16,
    padding: Spacing.md,
    borderWidth: 1,
    borderColor: Colors.border,
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 1 },
    shadowOpacity: 0.04,
    shadowRadius: 6,
    elevation: 1,
  },
  cardDone: {
    borderColor: Colors.primaryPale,
  },
  cardHeader: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    marginBottom: Spacing.xs,
  },
  badge: {
    backgroundColor: Colors.primaryPale,
    paddingHorizontal: Spacing.xs,
    paddingVertical: 2,
    borderRadius: 6,
  },
  badgeText: {
    fontSize: Typography.size.xs,
    color: Colors.primary,
    fontWeight: Typography.weight.medium,
  },
  doneStatus: {
    fontSize: Typography.size.xs,
    color: Colors.primary,
    fontWeight: Typography.weight.bold,
  },
  minStatus: {
    fontSize: Typography.size.xs,
    color: Colors.textTertiary,
  },
  cardTitle: {
    fontSize: Typography.size.md,
    fontWeight: Typography.weight.bold,
    color: Colors.textPrimary,
    marginBottom: 4,
  },
  cardHook: {
    fontSize: Typography.size.xs,
    color: Colors.textSecondary,
    lineHeight: Typography.size.xs * Typography.lineHeight.normal,
    marginBottom: Spacing.sm,
  },
  cardFooter: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    paddingTop: Spacing.xs,
    borderTopWidth: 1,
    borderTopColor: Colors.border,
  },
  tagsPreview: {
    flexDirection: 'row',
    gap: 6,
  },
  tagText: {
    fontSize: 10,
    color: Colors.textTertiary,
  },
  readLink: {
    fontSize: Typography.size.xs,
    fontWeight: Typography.weight.semibold,
    color: Colors.primary,
  },
});
