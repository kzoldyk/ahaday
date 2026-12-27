import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ahaday/main.dart';

void main() {
  test('resolveInitialOnboarding returns persisted value when available',
      () async {
    expect(
      await resolveInitialOnboarding(loader: () async => true),
      isTrue,
    );
    expect(
      await resolveInitialOnboarding(loader: () async => false),
      isFalse,
    );
  });

  test('resolveInitialOnboarding falls back to false and reports error on failure',
      () async {
    FlutterErrorDetails? reported;
    final previous = FlutterError.onError;
    FlutterError.onError = (details) => reported = details;
    addTearDown(() => FlutterError.onError = previous);

    final result = await resolveInitialOnboarding(
      loader: () => Future<bool>.error(StateError('prefs unavailable')),
    );

    expect(result, isFalse);
    expect(reported, isNotNull);
    expect(reported!.exception, isA<StateError>());
  });

  test('resolveInitialOnboarding falls back to false when storage hangs',
      () async {
    FlutterErrorDetails? reported;
    final previous = FlutterError.onError;
    FlutterError.onError = (details) => reported = details;
    addTearDown(() => FlutterError.onError = previous);

    final completer = Completer<bool>();
    final result = await resolveInitialOnboarding(
      loader: () => completer.future,
      timeout: const Duration(milliseconds: 20),
    );

    expect(result, isFalse);
    expect(reported, isNotNull);
    expect(reported!.exception, isA<TimeoutException>());
  });

  test('resolveInitialThemeMode returns valid mode or falls back to system',
      () async {
    final reported = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = reported.add;
    addTearDown(() => FlutterError.onError = previous);

    expect(
      await resolveInitialThemeMode(loader: () async => 'warm'),
      'warm',
    );
    expect(
      await resolveInitialThemeMode(loader: () async => 'unknown'),
      'system',
    );
    expect(
      await resolveInitialThemeMode(
        loader: () => Future<String>.error(StateError('prefs unavailable')),
      ),
      'system',
    );
    final completer = Completer<String>();
    expect(
      await resolveInitialThemeMode(
        loader: () => completer.future,
        timeout: const Duration(milliseconds: 20),
      ),
      'system',
    );
    expect(reported.length, 2);
    expect(reported[0].exception, isA<StateError>());
    expect(reported[1].exception, isA<TimeoutException>());
  });
}
