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
}
