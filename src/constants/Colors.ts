// AhaDay color palette
// Warm, calm, trustworthy — not gamified, not clinical

export const Colors = {
  // Primary brand
  primary: '#2D6A4F',       // deep green — growth, life
  primaryLight: '#52B788',  // medium green — progress
  primaryPale: '#D8F3DC',   // pale green — backgrounds, highlights

  // Accent
  accent: '#F4A261',        // warm amber — warmth, positivity
  accentLight: '#FFE8D6',   // pale amber — subtle highlights

  // Neutrals
  background: '#FAFAF8',    // warm off-white
  surface: '#FFFFFF',       // cards, modals
  border: '#E8E8E4',        // subtle dividers

  // Text
  textPrimary: '#1A1A1A',   // near-black
  textSecondary: '#6B6B6B', // medium grey
  textTertiary: '#A0A0A0',  // light grey, captions

  // Categories
  health: '#E63946',        // red — health, body
  communication: '#4361EE', // blue — communication, confidence

  // Feedback
  success: '#2D6A4F',
  warning: '#F4A261',
  error: '#E63946',

  // Streak / growth
  streakActive: '#F4A261',
  streakInactive: '#E8E8E4',
} as const;

export type ColorKey = keyof typeof Colors;
