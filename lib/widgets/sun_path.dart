import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'drawings.dart';

/// The arc the sun travels, with one star per prayer. In languages written
/// from the right, Fajr is on the right.
class SunPathPainter extends CustomPainter {
  /// 0 = Fajr … 4 = Isha.
  final int nextIndex;

  /// How far between the previous prayer and the next one, 0..1. Null at night,
  /// when the arc is empty.
  final double? progress;
  final bool rightToLeft;
  final Color background;

  const SunPathPainter({
    required this.nextIndex,
    required this.progress,
    required this.rightToLeft,
    required this.background,
  });

  /// Where each prayer sits on the arc, in degrees from its starting end.
  static const List<double> _angles = [8, 52, 96, 140, 172];

  @override
  void paint(Canvas canvas, Size size) {
    // Room for the largest star at the top and the text of the arc's ends.
    final center = Offset(size.width / 2, size.height - 54);
    final rx = size.width / 2 - 23;
    final ry = size.height - 84;
    final direction = rightToLeft ? 1.0 : -1.0;

    Offset at(double degrees) {
      final a = degrees * math.pi / 180;
      return center + Offset(direction * rx * math.cos(a), -ry * math.sin(a));
    }

    Path arc(double toDegrees) {
      final path = Path()..moveTo(at(0).dx, at(0).dy);
      for (double d = 2; d < toDegrees; d += 2) {
        path.lineTo(at(d).dx, at(d).dy);
      }
      return path..lineTo(at(toDegrees).dx, at(toDegrees).dy);
    }

    canvas.drawPath(
        arc(180),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);

    final p = progress;
    double? sun;
    if (p != null && nextIndex > 0) {
      final from = _angles[nextIndex - 1], to = _angles[nextIndex];
      sun = from + (to - from) * p.clamp(0.0, 1.0);
      canvas.drawPath(
          arc(sun),
          Paint()
            ..color = Palette.topAmber
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 3);
    }

    for (int i = 0; i < _angles.length; i++) {
      final isNext = i == nextIndex;
      final reached = isNext || (sun != null && i < nextIndex);
      drawStar(canvas, at(_angles[i]), isNext ? 15 : 10.2,
          fill: reached ? Palette.topAmber : background, stroke: Colors.white);
    }
    if (sun != null) {
      canvas.drawCircle(at(sun), 7, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(SunPathPainter old) =>
      old.nextIndex != nextIndex ||
      old.progress != progress ||
      old.rightToLeft != rightToLeft ||
      old.background != background;
}
