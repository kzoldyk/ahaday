import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'constants/colors.dart';
import 'screens/main_tab_screen.dart';
import 'screens/onboarding_screen.dart';
import 'services/storage_service.dart';

/// Reads persisted onboarding status without letting a storage error or hung
/// platform channel block [runApp] on the launch screen indefinitely.
Future<bool> resolveInitialOnboarding({
  Future<bool> Function()? loader,
  Duration timeout = const Duration(seconds: 3),
}) async {
  try {
    return await (loader ?? StorageService.isOnboardingCompleted)()
        .timeout(timeout);
  } catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'ahaday startup',
        context: ErrorDescription('reading initial onboarding state'),
      ),
    );
    return false;
  }
}

/// Reads persisted theme mode with the same timeout and fallback guard as
/// [resolveInitialOnboarding].
Future<String> resolveInitialThemeMode({
  Future<String> Function()? loader,
  Duration timeout = const Duration(seconds: 3),
}) async {
  try {
    final mode = await (loader ?? StorageService.getThemeMode)()
        .timeout(timeout);
    return StorageService.validThemeModes.contains(mode) ? mode : 'system';
  } catch (error, stackTrace) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'ahaday startup',
        context: ErrorDescription('reading initial theme mode'),
      ),
    );
    return 'system';
  }
}

SystemUiOverlayStyle _overlayStyleFor(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
    statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final results = await Future.wait([
    resolveInitialOnboarding(),
    resolveInitialThemeMode(),
  ]);
  final isOnboarded = results[0] as bool;
  final themeMode = results[1] as String;

  final initialBrightness = themeMode == 'dark'
      ? Brightness.dark
      : (themeMode == 'light' || themeMode == 'warm')
          ? Brightness.light
          : WidgetsBinding.instance.platformDispatcher.platformBrightness;
  SystemChrome.setSystemUIOverlayStyle(_overlayStyleFor(initialBrightness));

  runApp(AhaDayApp(
    isOnboarded: isOnboarded,
    initialThemeMode: themeMode,
  ));
}

class AhaDayApp extends StatefulWidget {
  final bool isOnboarded;
  final String initialThemeMode;

  const AhaDayApp({
    super.key,
    required this.isOnboarded,
    this.initialThemeMode = 'system',
  });

  static const PageTransitionsTheme _pageTransitions = PageTransitionsTheme(
    builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    },
  );

  static ThemeData _buildTheme(AppPalette palette) {
    return ThemeData(
      useMaterial3: true,
      brightness: palette.brightness,
      scaffoldBackgroundColor: palette.bg,
      pageTransitionsTheme: _pageTransitions,
      extensions: [palette],
      colorScheme: ColorScheme.fromSeed(
        seedColor: palette.primary,
        brightness: palette.brightness,
        primary: palette.primary,
        onPrimary: palette.onPrimary,
        surface: palette.surface,
        onSurface: palette.textPrimary,
        error: palette.error,
      ),
      dividerColor: palette.border,
      appBarTheme: AppBarTheme(
        backgroundColor: palette.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: palette.textPrimary),
        titleTextStyle: TextStyle(
          color: palette.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  static ThemeData _lightTheme() => _buildTheme(AppPalette.light);
  static ThemeData _warmTheme() => _buildTheme(AppPalette.warm);
  static ThemeData _darkTheme() => _buildTheme(AppPalette.dark);

  @override
  State<AhaDayApp> createState() => _AhaDayAppState();
}

class _AhaDayAppState extends State<AhaDayApp> {
  late String _themeMode;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialThemeMode;
    StorageService.revision.addListener(_syncThemeMode);
  }

  @override
  void dispose() {
    StorageService.revision.removeListener(_syncThemeMode);
    super.dispose();
  }

  Future<void> _syncThemeMode() async {
    final mode = await StorageService.getThemeMode();
    if (!mounted || mode == _themeMode) return;
    setState(() => _themeMode = mode);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData light = _themeMode == 'warm'
        ? AhaDayApp._warmTheme()
        : AhaDayApp._lightTheme();
    final ThemeData dark = AhaDayApp._darkTheme();
    final ThemeMode mode = switch (_themeMode) {
      'light' || 'warm' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    return MaterialApp(
      title: 'AhaDay',
      debugShowCheckedModeBanner: false,
      theme: light,
      darkTheme: dark,
      themeMode: mode,
      builder: (context, child) {
        final brightness = Theme.of(context).brightness;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: _overlayStyleFor(brightness),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: widget.isOnboarded
          ? const MainTabScreen()
          : const OnboardingScreen(),
    );
  }
}
