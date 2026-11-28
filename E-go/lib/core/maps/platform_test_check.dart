import 'package:flutter/material.dart';

import 'platform_test_check_stub.dart'
    if (dart.library.io) 'platform_test_check_io.dart' as impl;

/// Returns `true` when running inside headless `flutter test` on a Dart VM,
/// where native MapLibre platform implementations are not registered.
bool get isFlutterTestEnvironment => impl.isFlutterTestEnvironment;

/// Checks if the app is running inside a [WidgetsBinding] test harness or VM
/// environment where native MapLibre views cannot attach.
bool shouldUseFallbackMapSurface(BuildContext context) =>
    isFlutterTestEnvironment;
