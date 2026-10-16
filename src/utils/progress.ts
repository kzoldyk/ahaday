import AsyncStorage from '@react-native-async-storage/async-storage';
import { UserProgress, UserStreak } from '@/types';
import { supabase } from '@/utils/supabase';

const PROGRESS_KEY = '@ahaday_completed_lessons';
const STREAK_KEY = '@ahaday_user_streak';
const ANON_USER_KEY = '@ahaday_anon_user_id';

async function getOrCreateAnonUserId(): Promise<string> {
  let id = await AsyncStorage.getItem(ANON_USER_KEY);
  if (!id) {
    id = 'anon_' + Math.random().toString(36).substring(2, 12);
    await AsyncStorage.setItem(ANON_USER_KEY, id);
  }
  return id;
}

function getTodayString(): string {
  return new Date().toISOString().split('T')[0];
}

function getYesterdayString(): string {
  const d = new Date();
  d.setDate(d.getDate() - 1);
  return d.toISOString().split('T')[0];
}

export async function getUserStreak(): Promise<UserStreak> {
  try {
    const raw = await AsyncStorage.getItem(STREAK_KEY);
    if (raw) {
      const streak: UserStreak = JSON.parse(raw);
      // Check if streak was broken (last completed before yesterday)
      const today = getTodayString();
      const yesterday = getYesterdayString();
      if (
        streak.lastCompletedDate &&
        streak.lastCompletedDate !== today &&
        streak.lastCompletedDate !== yesterday
      ) {
        streak.currentStreak = 0;
        await AsyncStorage.setItem(STREAK_KEY, JSON.stringify(streak));
      }
      return streak;
    }
  } catch {
    // fallback
  }

  const defaultStreak: UserStreak = {
    userId: 'local',
    currentStreak: 0,
    longestStreak: 0,
    lastCompletedDate: null,
  };
  return defaultStreak;
}

export async function getCompletedLessons(): Promise<UserProgress[]> {
  try {
    const raw = await AsyncStorage.getItem(PROGRESS_KEY);
    if (raw) {
      return JSON.parse(raw);
    }
  } catch {
    // fallback
  }
  return [];
}

export async function isLessonCompleted(lessonId: string): Promise<boolean> {
  const list = await getCompletedLessons();
  return list.some((p) => p.lessonId === lessonId);
}

export async function markLessonCompleted(lessonId: string): Promise<UserStreak> {
  const userId = await getOrCreateAnonUserId();
  const today = getTodayString();
  const yesterday = getYesterdayString();

  // 1. Record progress
  const progressList = await getCompletedLessons();
  const alreadyDone = progressList.some((p) => p.lessonId === lessonId);

  if (!alreadyDone) {
    const newEntry: UserProgress = {
      userId,
      lessonId,
      completedAt: new Date().toISOString(),
    };
    progressList.unshift(newEntry);
    await AsyncStorage.setItem(PROGRESS_KEY, JSON.stringify(progressList));

    // Try sync to Supabase in background
    if (supabase) {
      (async () => {
        try {
          await supabase.from('user_progress').insert({
            user_id: userId,
            lesson_id: lessonId,
            completed_at: newEntry.completedAt,
          });
        } catch {}
      })();
    }
  }

  // 2. Update streak
  const streak = await getUserStreak();
  streak.userId = userId;

  if (streak.lastCompletedDate !== today) {
    if (streak.lastCompletedDate === yesterday) {
      streak.currentStreak += 1;
    } else {
      streak.currentStreak = 1;
    }
    streak.longestStreak = Math.max(streak.longestStreak, streak.currentStreak);
    streak.lastCompletedDate = today;

    await AsyncStorage.setItem(STREAK_KEY, JSON.stringify(streak));

    // Try sync streak to Supabase
    if (supabase) {
      (async () => {
        try {
          await supabase.from('user_streaks').upsert({
            user_id: userId,
            current_streak: streak.currentStreak,
            longest_streak: streak.longestStreak,
            last_completed_date: today,
            updated_at: new Date().toISOString(),
          });
        } catch {}
      })();
    }
  }

  return streak;
}
