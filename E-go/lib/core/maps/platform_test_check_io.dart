import 'dart:io' show Platform;

bool get isFlutterTestEnvironment =>
    Platform.environment['FLUTTER_TEST'] == 'true';
