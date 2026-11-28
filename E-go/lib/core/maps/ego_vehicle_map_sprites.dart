import 'dart:ui';

import 'package:flutter/material.dart' show Colors;

/// Canvas painters for E-GO's bespoke top-down map vehicle sprites.
///
/// Both sprites point straight UP (`0°` heading, clockwise rotation).
/// Designed with transparent backgrounds, crisp silhouettes, subtle drop
/// shadows, and E-GO's brand palette (#142B45 Deep Navy & #FFC928 Warm Yellow).
class EGoVehicleMapSprites {
  const EGoVehicleMapSprites._();

  static const String totoImageId = 'ego-toto-marker';
  static const String bikeImageId = 'ego-bike-marker';
  static const int spriteSize = 96;

  /// Top-down 3-wheel E-Rickshaw / Toto sprite (`0°` = facing north/up).
  static void paintToto(Canvas canvas) {
    const w = 96.0;
    const h = 96.0;
    canvas.save();

    // Soft ground shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(28, 17, 42, 66),
        const Radius.circular(14),
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    final tirePaint = Paint()..color = const Color(0xFF0F172A);
    final rimPaint = Paint()..color = const Color(0xFF94A3B8);

    // Front center tire
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(44, 11, 8, 14),
        const Radius.circular(3.5),
      ),
      tirePaint,
    );
    // Rear left & right tires
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(21, 56, 8, 17),
        const Radius.circular(3.5),
      ),
      tirePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(67, 56, 8, 17),
        const Radius.circular(3.5),
      ),
      tirePaint,
    );

    // Side mirrors
    final mirrorPaint = Paint()..color = const Color(0xFF142B45);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(21, 24, 7, 4),
        const Radius.circular(2),
      ),
      mirrorPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(68, 24, 7, 4),
        const Radius.circular(2),
      ),
      mirrorPaint,
    );

    // Lower chassis / Deep Navy nose fairing
    final bodyPath = Path()
      ..moveTo(48, 15)
      ..quadraticBezierTo(68, 16, 69, 32)
      ..lineTo(69, 73)
      ..quadraticBezierTo(69, 80, 61, 80)
      ..lineTo(35, 80)
      ..quadraticBezierTo(27, 80, 27, 73)
      ..lineTo(27, 32)
      ..quadraticBezierTo(28, 16, 48, 15)
      ..close();
    canvas.drawPath(bodyPath, Paint()..color = const Color(0xFF142B45));

    // Subtle white outer border for contrast on light map tiles
    canvas.drawPath(
      bodyPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    // Front windshield glass tint
    final windshieldPath = Path()
      ..moveTo(33, 25)
      ..quadraticBezierTo(48, 20, 63, 25)
      ..lineTo(61, 33)
      ..quadraticBezierTo(48, 30, 35, 33)
      ..close();
    canvas.drawPath(
      windshieldPath,
      Paint()..color = const Color(0xFFBCE3FA),
    );

    // Main Warm Yellow canopy roof
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(31, 33, 34, 42),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFFFFC928),
    );

    // Canopy roof rib / navy racing stripe detail
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(35, 39, 26, 4),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF142B45).withValues(alpha: 0.18),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(35, 51, 26, 4),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF142B45).withValues(alpha: 0.18),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(35, 63, 26, 4),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF142B45).withValues(alpha: 0.18),
    );

    // Headlight gleam at front
    canvas.drawCircle(
      const Offset(48, 17.5),
      2.4,
      Paint()..color = const Color(0xFFFFF59D),
    );

    // Rear bumper accents
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(31, 76, 8, 2.5),
        const Radius.circular(1),
      ),
      rimPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(57, 76, 8, 2.5),
        const Radius.circular(1),
      ),
      rimPaint,
    );

    assert(w == 96 && h == 96);
    canvas.restore();
  }

  /// Top-down 2-wheel Bike / Scooter sprite (`0°` = facing north/up).
  static void paintBike(Canvas canvas) {
    canvas.save();

    // Soft ground shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(37, 16, 24, 67),
        const Radius.circular(12),
      ),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.24)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
    );

    final tirePaint = Paint()..color = const Color(0xFF0F172A);

    // Front & rear tires
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(44, 11, 8, 18),
        const Radius.circular(4),
      ),
      tirePaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(44, 67, 8, 18),
        const Radius.circular(4),
      ),
      tirePaint,
    );

    // Exhaust muffler (right rear)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(53, 56, 4.5, 20),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF64748B),
    );

    // Handlebar crossbar + grips
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(28, 25, 40, 5.5),
        const Radius.circular(2.75),
      ),
      Paint()..color = const Color(0xFF142B45),
    );
    // White outline around handlebar ends
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(26, 25, 7, 5.5),
        const Radius.circular(2.5),
      ),
      Paint()..color = const Color(0xFFFFC928),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(63, 25, 7, 5.5),
        const Radius.circular(2.5),
      ),
      Paint()..color = const Color(0xFFFFC928),
    );

    // Fuel tank + front cowling (Warm Yellow with white halo)
    final fairingPath = Path()
      ..moveTo(48, 17)
      ..quadraticBezierTo(58, 20, 57, 36)
      ..lineTo(55, 50)
      ..lineTo(41, 50)
      ..lineTo(39, 36)
      ..quadraticBezierTo(38, 20, 48, 17)
      ..close();
    canvas.drawPath(fairingPath, Paint()..color = const Color(0xFFFFC928));
    canvas.drawPath(
      fairingPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Deep Navy seat & tail cowl
    final seatPath = Path()
      ..moveTo(41, 43)
      ..lineTo(55, 43)
      ..lineTo(54, 72)
      ..quadraticBezierTo(48, 76, 42, 72)
      ..close();
    canvas.drawPath(seatPath, Paint()..color = const Color(0xFF142B45));
    canvas.drawPath(
      seatPath,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    // Headlight lens at front tip
    canvas.drawCircle(
      const Offset(48, 20),
      2.6,
      Paint()..color = const Color(0xFFFFF9C4),
    );

    // Red tail light tip
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(44.5, 73, 7, 2.5),
        const Radius.circular(1.2),
      ),
      Paint()..color = const Color(0xFFEF4444),
    );

    canvas.restore();
  }
}
