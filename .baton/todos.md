# Todos

## Completed
- [x] Define product vision and core concept
- [x] Identify target user and core emotional goal ("I did something good for myself today")
- [x] Lock V1 categories: Health & Body Basics, Communication & Confidence
- [x] Define lesson format: chunked vertical scroll, progress bar, 5-6 sections, mark as done
- [x] Define onboarding: 3 tap-to-select screens, optional name, no forced signup
- [x] Define progress mechanic: growing plant/tree visual, streak tied to 1 lesson/day
- [x] Write 40 full curated lessons (20 Health + 20 Communication)
- [x] Complete React Native + Expo app with web export and Android APK (`ahaday.apk`)
- [x] Create isolated `feature/flutter` branch preserving React Native implementation
- [x] Initialize Flutter 3.38 project with Android, iOS, and Web platform support
- [x] Port AppColors and styling constants to Flutter (`lib/constants/colors.dart`)
- [x] Implement Dart models (`lib/models/lesson.dart`: Lesson, LessonSection, UserStreak, OnboardingData)
- [x] Port 20 Health lessons and 20 Communication lessons to Dart (`lib/data/`)
- [x] Build local SharedPreferences storage and streak tracking engine (`lib/services/storage_service.dart`)
- [x] Build multi-stage `PlantVisual` growth widget (`lib/widgets/plant_visual.dart`)
- [x] Build 3-step onboarding flow in Flutter (`lib/screens/onboarding_screen.dart`)
- [x] Build interactive Lesson viewer with scroll progress, mark-as-done, and native share (`lib/screens/lesson_screen.dart`)
- [x] Build Home feed with streak, dynamic greeting, and Today's Lesson (`lib/screens/home_screen.dart`)
- [x] Build Explore screen with category pills, tag chips, and lesson list (`lib/screens/explore_screen.dart`)
- [x] Build Progress/Growth screen with PlantVisual and completed lessons history (`lib/screens/progress_screen.dart`)
- [x] Build 3-tab bottom navigation (`lib/screens/main_tab_screen.dart`)
- [x] Pass `flutter analyze` with 0 issues
- [x] Pass `flutter test` with 100% pass rate
- [x] Build standalone Flutter Android APK (`ahaday-flutter.apk` / `build/app/outputs/flutter-apk/app-debug.apk`)

## Up Next (ordered)
- [ ] Test Flutter APK on real Android device (`adb install ahaday-flutter.apk`)
- [ ] Test Flutter Web build (`flutter build web`)
- [ ] Connect remote Supabase / backend sync if desired
- [ ] Compare performance and UX between React Native APK and Flutter APK
