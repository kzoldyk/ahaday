# Todos

## Completed
- [x] Define product vision and core concept
- [x] Identify target user and core emotional goal ("I did something good for myself today")
- [x] Lock V1 categories: Health & Body Basics, Communication & Confidence
- [x] Define lesson format: chunked vertical scroll, progress bar, 5-6 sections, mark as done
- [x] Define onboarding: 3 tap-to-select screens, optional name, no forced signup
- [x] Define progress mechanic: growing plant/tree visual, streak tied to 1 lesson/day
- [x] Lock tech stack: React Native + Expo (iOS + Android + Web), Supabase, Sanity CMS
- [x] Define content structure: primary category + tags, "Explore by topic" tag browsing
- [x] Write 2 sample lessons (Health: minerals, Communication: freezing in conversation)
- [x] Scaffold Expo project (SDK 57, TypeScript, Node 22)
- [x] Install all dependencies (expo-router, supabase, asyncstorage, gesture-handler, reanimated)
- [x] Create folder structure (src/app, src/components, src/hooks, src/utils, src/constants, src/types)
- [x] Create constants (Colors.ts, Typography.ts, Spacing.ts)
- [x] Create TypeScript types (Lesson, UserProgress, UserStreak, OnboardingData)
- [x] Set up Supabase client (src/utils/supabase.ts with AsyncStorage)
- [x] Set up navigation shell (root layout, tabs layout, home, lesson detail, explore, progress)
- [x] Set up Supabase SQL schema (`supabase/schema.sql` with tables, RLS, indexes, and seed lessons)
- [x] Set up Sanity CMS schema matching Lesson type (`sanity/schemas/lesson.ts`)
- [x] Build onboarding screens (3 screens: focus area, lesson time, name) in `src/app/onboarding.tsx`
- [x] Build growth/streak visual component (`src/components/growth/PlantVisual.tsx`)
- [x] Connect lesson screen to real data fetch (`src/app/lesson/[id].tsx` + `src/utils/lessons.ts`)
- [x] Build explore screen with category browse + tag chips (`src/app/(tabs)/explore.tsx`)
- [x] Build progress/growth screen with streak history, plant visual, lessons completed (`src/app/(tabs)/progress.tsx`)
- [x] Implement mark-as-done logic with local-first streak calculation + Supabase sync (`src/utils/progress.ts`)
- [x] Add share button on lesson completion (native share sheet)
- [x] Write complete 20 Health lessons in `src/content/healthLessons.ts`
- [x] Write complete 20 Communication lessons in `src/content/communicationLessons.ts`
- [x] Interleave 40 full lessons into `src/utils/lessons.ts` repository
- [x] Configure web SPA bundling and verify export (`npx expo export -p web` -> `dist/`)
- [x] Build local Android debug APK (`ahaday.apk` / `android/app/build/outputs/apk/debug/app-debug.apk`)
- [x] TypeScript passes with zero errors (`npm run typecheck`)

## Up Next (ordered)
- [ ] Test APK on real Android device (`adb install ahaday.apk`)
- [ ] Deploy web export (`dist/`) to Cloudflare Pages (via `wrangler pages deploy dist`)
- [ ] Execute `supabase/schema.sql` on remote Supabase instance if deploying live backend
- [ ] Connect remote Sanity project credentials for production CMS syncing
- [ ] Internal testing with 5 real users
