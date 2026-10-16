# Baton Pass

## Current Task
Native Android build complete. Debug APK generated and ready for direct installation on physical Android devices.

## Completed
- `ahaday.apk`: Standalone installable Android APK copied to project root (also at `android/app/build/outputs/apk/debug/app-debug.apk`).
- Fixed Android icon assets in `app.json`: Corrected `adaptiveIcon.foregroundImage` and `monochromeImage` paths.
- Built native Android bundle via `./gradlew assembleDebug` using Java 17 and Android SDK 36.
- Full 40 lessons (20 Health + 20 Communication) bundled into native build.
- `eas.json`: Configured for cloud APK/AAB builds whenever needed.
- `npm run typecheck`: Passes with 0 errors.

## Next Steps
1. Install APK on connected Android phone: `adb install ahaday.apk`.
2. Deploy web export (`dist/`) to Cloudflare Pages.
3. Apply `supabase/schema.sql` to production Supabase project.

## Files to Inspect
- `ahaday.apk` — Ready-to-install Android application file.
- `android/app/build/outputs/apk/debug/app-debug.apk` — Generated Gradle APK output.
- `eas.json` — EAS cloud build configurations.
- `app.json` — Android native configuration.

## Changed Files
- `ahaday.apk`: Copied compiled APK to project root.
- `app.json`: Fixed adaptive icon paths.
- `.gitignore`: Added `*.apk` and `*.aab`.
- `eas.json`: Created EAS build configuration.
- `.baton/todos.md`: Updated checklist.
- `.baton/current-task.md`: Updated active task state.

## Do Not Touch
- Do not edit files inside `android/` manually — configure native behavior in `app.json`.
- Do not add paywalls, coins, or leaderboards.
- Do not force account creation before user completes first lesson.

## Verification
- Gradle build succeeded in 7m 8s with 489 tasks.
- `ahaday.apk` verified on disk (212MB).
