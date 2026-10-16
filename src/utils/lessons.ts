import { Lesson, Category } from '@/types';
import { supabase } from '@/utils/supabase';
import { HEALTH_LESSONS } from '@/content/healthLessons';
import { COMMUNICATION_LESSONS } from '@/content/communicationLessons';

// Interleave health and communication lessons for a balanced daily flow
function interleaveLessons(listA: Lesson[], listB: Lesson[]): Lesson[] {
  const result: Lesson[] = [];
  const maxLen = Math.max(listA.length, listB.length);
  for (let i = 0; i < maxLen; i++) {
    if (i < listA.length) result.push(listA[i]);
    if (i < listB.length) result.push(listB[i]);
  }
  return result;
}

export const INITIAL_LESSONS: Lesson[] = interleaveLessons(
  HEALTH_LESSONS,
  COMMUNICATION_LESSONS
);

export async function fetchAllLessons(): Promise<Lesson[]> {
  try {
    if (supabase) {
      const { data, error } = await supabase
        .from('lessons')
        .select('*')
        .order('published_at', { ascending: false });

      if (!error && data && data.length > 0) {
        return data.map((item) => ({
          id: item.id,
          title: item.title,
          category: item.category as Category,
          tags: item.tags || [],
          estimatedMinutes: item.estimated_minutes,
          hook: item.hook,
          sections: item.sections || [],
          example: item.example || '',
          commonMistake: item.common_mistake || '',
          reflection: item.reflection,
          takeaway: item.takeaway,
          source: item.source,
          reviewDate: item.review_date || '',
          publishedAt: item.published_at,
        }));
      }
    }
  } catch {
    // Fall back to local lessons on network or config errors
  }
  return INITIAL_LESSONS;
}

export async function fetchLessonById(id: string): Promise<Lesson | null> {
  try {
    if (supabase) {
      const { data, error } = await supabase
        .from('lessons')
        .select('*')
        .eq('id', id)
        .single();

      if (!error && data) {
        return {
          id: data.id,
          title: data.title,
          category: data.category as Category,
          tags: data.tags || [],
          estimatedMinutes: data.estimated_minutes,
          hook: data.hook,
          sections: data.sections || [],
          example: data.example || '',
          commonMistake: data.common_mistake || '',
          reflection: data.reflection,
          takeaway: data.takeaway,
          source: data.source,
          reviewDate: data.review_date || '',
          publishedAt: data.published_at,
        };
      }
    }
  } catch {
    // Fall back
  }
  return INITIAL_LESSONS.find((l) => l.id === id) || null;
}
