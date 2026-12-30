import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The app's own drawings: the eight-point star, the background pattern and
/// the icons. They are stored as short path texts, the same ones used in the
/// approved design, and drawn at any size.

/// Turns a path text into a [Path]. Understands the commands used in this app:
/// M L H V C A Z, capital letters only (absolute positions).
Path parsePath(String data) {
  final tokens = RegExp(r'[MLHVCAZ]|-?\d*\.?\d+')
      .allMatches(data)
      .map((m) => m.group(0)!)
      .toList();
  final path = Path();
  double x = 0, y = 0;
  String command = 'M';
  int i = 0;
  double next() => double.parse(tokens[i++]);

  while (i < tokens.length) {
    if (RegExp(r'^[A-Z]$').hasMatch(tokens[i])) {
      command = tokens[i++];
      if (command == 'Z') {
        path.close();
        continue;
      }
    }
    switch (command) {
      case 'M':
        x = next();
        y = next();
        path.moveTo(x, y);
        command = 'L'; // more numbers after M are lines
      case 'L':
        x = next();
        y = next();
        path.lineTo(x, y);
      case 'H':
        x = next();
        path.lineTo(x, y);
      case 'V':
        y = next();
        path.lineTo(x, y);
      case 'C':
        final x1 = next(), y1 = next(), x2 = next(), y2 = next();
        x = next();
        y = next();
        path.cubicTo(x1, y1, x2, y2, x, y);
      case 'A':
        final rx = next(), ry = next(), rotation = next();
        final large = next() != 0, clockwise = next() != 0;
        x = next();
        y = next();
        path.arcToPoint(Offset(x, y),
            radius: Radius.elliptical(rx, ry),
            rotation: rotation,
            largeArc: large,
            clockwise: clockwise);
      default:
        throw FormatException('Unexpected path command $command', data);
    }
  }
  return path;
}

/// The eight-point star, centred on 0,0 and 24 wide.
final Path starPath = parsePath(
    'M12 0 8.5 3.5 8.5 8.5 3.5 8.5 0 12 -3.5 8.5 -8.5 8.5 -8.5 3.5 -12 0 '
    '-8.5 -3.5 -8.5 -8.5 -3.5 -8.5 0 -12 3.5 -8.5 8.5 -8.5 8.5 -3.5Z');

/// Draws the star at [center], [radius] from centre to tip.
void drawStar(Canvas canvas, Offset center, double radius,
    {Color? fill, Color? stroke, double strokeWidth = 1.6}) {
  final scale = radius / 12;
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  if (fill != null) canvas.drawPath(starPath, Paint()..color = fill);
  if (stroke != null) {
    canvas.drawPath(
        starPath,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.miter
          ..strokeWidth = strokeWidth / scale);
  }
  canvas.restore();
}

class StarIcon extends StatelessWidget {
  final double size;
  final Color? fill;
  final Color? stroke;
  const StarIcon({super.key, required this.size, this.fill, this.stroke});

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _StarPainter(fill, stroke)),
      );
}

class _StarPainter extends CustomPainter {
  final Color? fill;
  final Color? stroke;
  const _StarPainter(this.fill, this.stroke);

  @override
  void paint(Canvas canvas, Size size) => drawStar(
      canvas, size.center(Offset.zero), size.width * 12 / 26,
      fill: fill, stroke: stroke, strokeWidth: size.width * 2 / 26);

  @override
  bool shouldRepaint(_StarPainter old) =>
      old.fill != fill || old.stroke != stroke;
}

/// The faint star pattern on the purple areas.
class PatternPainter extends CustomPainter {
  final double opacity;
  const PatternPainter({this.opacity = 0.10});

  static const double _cell = 52;

  static final Path _tile = () {
    const outer = _cell / 2;
    final inner = outer * math.cos(math.pi / 4) / math.cos(math.pi / 8);
    final path = Path();
    for (int k = 0; k < 16; k++) {
      final r = k.isEven ? outer : inner;
      final a = k * math.pi / 8;
      final x = outer + r * math.cos(a), y = outer + r * math.sin(a);
      k == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    return path..close();
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (double y = 0; y < size.height; y += _cell) {
      for (double x = 0; x < size.width; x += _cell) {
        canvas.drawPath(_tile.shift(Offset(x, y)), paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PatternPainter old) => old.opacity != opacity;
}

enum AppIcons {
  home('M4 21V12C4 7.5 9.5 7 12 3 14.5 7 20 7.5 20 12V21Z'),
  calendar('M7 5H17A3 3 0 0 1 20 8V18A3 3 0 0 1 17 21H7A3 3 0 0 1 4 18V8'
      'A3 3 0 0 1 7 5ZM4 10H20M8 3V6M16 3V6'),
  alarm('M4 13A8 8 0 0 1 20 13A8 8 0 0 1 4 13ZM12 9V13L15 15M4 5 6.5 3'
      'M20 5 17.5 3'),
  settings('M4 7H6.5M11.5 7H20M4 17H12.5M17.5 17H20'
      'M6.5 7A2.5 2.5 0 0 1 11.5 7A2.5 2.5 0 0 1 6.5 7Z'
      'M12.5 17A2.5 2.5 0 0 1 17.5 17A2.5 2.5 0 0 1 12.5 17Z'),
  qibla('M3 12A9 9 0 0 1 21 12A9 9 0 0 1 3 12Z'
      'M12 6.5 14.2 12 12 17.5 9.8 12Z'),
  clock('M3 12A9 9 0 0 1 21 12A9 9 0 0 1 3 12ZM12 7V12L15 14'),
  plus('M12 5V19M5 12H19'),
  minus('M5 12H19'),
  play('M8 5.5V18.5L18.5 12Z'),
  stop('M7 7H17V17H7Z'),
  folder('M3 18V6.5A1.5 1.5 0 0 1 4.5 5H9L11.5 8H19.5A1.5 1.5 0 0 1 21 9.5V18'
      'A1.5 1.5 0 0 1 19.5 19.5H4.5A1.5 1.5 0 0 1 3 18Z'),
  vibration('M10 4H14A2 2 0 0 1 16 6V18A2 2 0 0 1 14 20H10A2 2 0 0 1 8 18V6'
      'A2 2 0 0 1 10 4ZM4.5 9V15M19.5 9V15'),
  volume('M4 10V14H7.5L12 18V6L7.5 10ZM15.5 9.5A4 4 0 0 1 15.5 14.5'
      'M18 7A7.5 7.5 0 0 1 18 17'),
  pin('M12 21C7.5 16.5 5 13.5 5 10A7 7 0 0 1 19 10C19 13.5 16.5 16.5 12 21Z'
      'M9.5 10A2.5 2.5 0 0 1 14.5 10A2.5 2.5 0 0 1 9.5 10Z'),
  gps('M6 12A6 6 0 0 1 18 12A6 6 0 0 1 6 12ZM12 3V6M12 18V21M3 12H6M18 12H21'),
  shield('M12 3 19.5 6V11.5C19.5 16 16.5 19.5 12 21 7.5 19.5 4.5 16 4.5 11.5V6Z'
      'M9 12 11.2 14.2 15.2 10'),
  calculator('M7.5 3H16.5A2.5 2.5 0 0 1 19 5.5V18.5A2.5 2.5 0 0 1 16.5 21H7.5'
      'A2.5 2.5 0 0 1 5 18.5V5.5A2.5 2.5 0 0 1 7.5 3ZM8.5 7.5H15.5'
      'M8.5 12H9M12 12H12.5M15 12H15.5M8.5 16H9M12 16H12.5M15 16H15.5'),
  globe('M3 12A9 9 0 0 1 21 12A9 9 0 0 1 3 12ZM3 12H21'
      'M12 3C15 6 15 18 12 21M12 3C9 6 9 18 12 21'),
  bin('M5 7H19M10 7V4.5H14V7M7 7 8 20H16L17 7'),
  search('M4 10.5A6.5 6.5 0 0 1 17 10.5A6.5 6.5 0 0 1 4 10.5ZM15.5 15.5 20 20'),
  check('M5 12.5 10 17.5 19 7'),
  down('M5 9 12 16 19 9'),
  warning('M12 4 21 20H3ZM12 10V14.5M12 17.2V17.4'),

  /// Points towards the start of a line of text: right in Arabic, left in
  /// English.
  back('M15 5 8 12 15 19', followsText: true),
  forward('M9 5 16 12 9 19', followsText: true);

  final String data;
  final bool followsText;
  const AppIcons(this.data, {this.followsText = false});
}

final Map<AppIcons, Path> _iconPaths = {};

class AppIcon extends StatelessWidget {
  final AppIcons icon;
  final Color color;
  final double size;
  final double strokeWidth;
  const AppIcon(this.icon,
      {super.key, required this.color, this.size = 24, this.strokeWidth = 1.9});

  @override
  Widget build(BuildContext context) {
    final mirrored = icon.followsText &&
        Directionality.of(context) == TextDirection.rtl;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
          painter: _IconPainter(icon, color, strokeWidth, mirrored)),
    );
  }
}

class _IconPainter extends CustomPainter {
  final AppIcons icon;
  final Color color;
  final double strokeWidth;
  final bool mirrored;
  const _IconPainter(this.icon, this.color, this.strokeWidth, this.mirrored);

  @override
  void paint(Canvas canvas, Size size) {
    final path = _iconPaths[icon] ??= parsePath(icon.data);
    canvas.scale(size.width / 24);
    if (mirrored) {
      canvas.translate(24, 0);
      canvas.scale(-1, 1);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.icon != icon ||
      old.color != color ||
      old.strokeWidth != strokeWidth ||
      old.mirrored != mirrored;
}
