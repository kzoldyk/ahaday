# AhaDay

AhaDay gives you one short, useful read each day. Open the app, scroll a
1 to 3 minute lesson, and leave knowing something practical about health,
people, money, or everyday life.

## Status

- Primary app: **Flutter** (`lib/`, `test/`, `web/`). This is the only maintained client.
- The old React Native/Expo code (`src/`, `app.json`, `package.json`) is kept for reference only.
- V1 is fully local-first. No account, no server, no sync; progress lives on-device in `shared_preferences`.

## Run and test

Requires Flutter 3.38 or newer.

```sh
flutter pub get
flutter run          # pick a device or Chrome
flutter analyze
flutter test
```

## Where things live

- Lessons: `lib/data/health_lessons.dart` and `lib/data/communication_lessons.dart`. They are combined in `lib/data/lessons.dart`, which also exports `pickNextLesson`.
- Screens: `lib/screens/` (Today, Explore, Growth, Lesson, Onboarding).
- Storage, streaks, and the cross-tab refresh signal: `lib/services/storage_service.dart`.
- Pillar labels, emoji, and colors: `CategoryMeta` in `lib/models/lesson.dart`.
