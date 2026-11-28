import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:e_go/app/theme/theme.dart';
import 'package:e_go/features/location/presentation/widgets/schedule_time_picker_dialog.dart';

Future<void> _loadFonts() async {
  await _loadFontFamily('Inter', const [
    'assets/fonts/Inter-Regular.ttf',
    'assets/fonts/Inter-Medium.ttf',
    'assets/fonts/Inter-SemiBold.ttf',
    'assets/fonts/Inter-Bold.ttf',
  ]);
  await _loadFontFamily('Manrope', const [
    'assets/fonts/manrope-regular.ttf',
    'assets/fonts/manrope-bold.ttf',
    'assets/fonts/manrope-extrabold.ttf',
  ]);
  await _loadMaterialIcons();
}

Future<void> _loadFontFamily(String family, List<String> assets) async {
  final loader = FontLoader(family);
  for (final asset in assets) {
    final file = File(asset);
    if (!file.existsSync()) continue;
    final bytes = await file.readAsBytes();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

Future<void> _loadMaterialIcons() async {
  final candidates = <String>[
    if (Platform.environment['FLUTTER_ROOT'] case final root?)
      '$root/bin/cache/artifacts/material_fonts/materialicons-regular.otf',
    _materialFontNearExecutable(),
  ];

  for (final candidate in candidates) {
    final file = File(candidate);
    if (!file.existsSync()) continue;
    final loader = FontLoader('MaterialIcons');
    final bytes = await file.readAsBytes();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
    await loader.load();
    return;
  }
}

String _materialFontNearExecutable() {
  var directory = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 7; i++) {
    final candidate = File(
      '${directory.path}${Platform.pathSeparator}bin'
      '${Platform.pathSeparator}cache${Platform.pathSeparator}artifacts'
      '${Platform.pathSeparator}material_fonts'
      '${Platform.pathSeparator}materialicons-regular.otf',
    );
    if (candidate.existsSync()) return candidate.path;
    directory = directory.parent;
  }
  return '';
}

/// Renders only the dialog widget (no LocationSelectionScreen background)
/// to avoid async data-loading loops that prevent pumpAndSettle from settling.
Widget _dialogHarness({
  required TimeOfDay time,
  required bool isDigital,
}) {
  return MaterialApp(
    theme: EGoTheme.light,
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      backgroundColor: const Color(0xFF091522),
      body: Center(
        child: ScheduleTimePickerDialog(
          initialTime: time,
          initialIsDigital: isDigital,
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture Centered Schedule Pickup Dialog - Analog Mode',
      (tester) async {
    await tester.runAsync(_loadFonts);

    final repaintKey = GlobalKey();
    const size = Size(393, 852);
    tester.view.physicalSize = size * 2.0;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      RepaintBoundary(
        key: repaintKey,
        child: _dialogHarness(
          time: const TimeOfDay(hour: 6, minute: 58),
          isDigital: false,
        ),
      ),
    );

    // Single pump — the analog clock has no AnimationController that would
    // prevent pumpAndSettle from finishing, but keeping it bounded is safer.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final boundary =
        repaintKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      expect(byteData, isNotNull);

      final outDir = Directory('test/screenshots');
      if (!outDir.existsSync()) outDir.createSync(recursive: true);
      await File('test/screenshots/schedule_pickup_analog_dialog.png')
          .writeAsBytes(byteData!.buffer.asUint8List());
    });
  });

  testWidgets('capture Centered Schedule Pickup Dialog - Digital Mode',
      (tester) async {
    await tester.runAsync(_loadFonts);

    final repaintKey = GlobalKey();
    const size = Size(393, 852);
    tester.view.physicalSize = size * 2.0;
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      RepaintBoundary(
        key: repaintKey,
        child: _dialogHarness(
          time: const TimeOfDay(hour: 6, minute: 58),
          isDigital: true,
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final boundary =
        repaintKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      expect(byteData, isNotNull);

      final outDir = Directory('test/screenshots');
      if (!outDir.existsSync()) outDir.createSync(recursive: true);
      await File('test/screenshots/schedule_pickup_digital_dialog.png')
          .writeAsBytes(byteData!.buffer.asUint8List());
    });
  });
}
