// Lesson content types

export type Category = 'health' | 'communication';

export interface LessonSection {
  heading: string;
  body: string;
}

export interface Lesson {
  id: string;
  title: string;
  category: Category;
  tags: string[];
  estimatedMinutes: number;
  hook: string;
  sections: LessonSection[];
  example: string;
  commonMistake: string;
  reflection: string;
  takeaway: string;
  source: string;
  reviewDate: string;
  publishedAt: string;
}

// User progress types

export interface UserProgress {
  userId: string;
  lessonId: string;
  completedAt: string;
}

export interface UserStreak {
  userId: string;
  currentStreak: number;
  longestStreak: number;
  lastCompletedDate: string | null;
}

// Onboarding types

export type FocusArea = 'health' | 'communication' | 'both';
export type LessonTime = 'morning' | 'evening' | 'surprise';

export interface OnboardingData {
  focusArea: FocusArea;
  lessonTime: LessonTime;
  name?: string;
}
