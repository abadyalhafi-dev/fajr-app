import 'dart:math' as math;

import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';

import '../data/cities.dart';
import '../l10n/strings.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/drawings.dart';
import '../widgets/ui.dart';

/// Qibla compass: shows the direction to the Kaaba from the saved location.
/// The bearing comes from the adhan package; the live heading comes from the
/// device magnetometer via flutter_compass.
class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  final Stream<CompassEvent>? _compass = FlutterCompass.events;

  @override
  Widget build(BuildContext context) {
    final compass = _compass;
    return Scaffold(
      backgroundColor: context.palette.top,
      body: compass == null
          ? QiblaView(message: tr('compass_unavailable'))
          : StreamBuilder<CompassEvent>(
              stream: compass,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return QiblaView(message: tr('compass_read_error'));
                }
                if (!snapshot.hasData) return const QiblaView();
                final heading = snapshot.data!.heading;
                return heading == null
                    ? QiblaView(message: tr('compass_unavailable'))
                    : QiblaView(heading: heading);
              },
            ),
    );
  }
}

/// The screen's content for one compass reading.
class QiblaView extends StatefulWidget {
  /// Where the phone points, in degrees from north. Null while waiting.
  final double? heading;

  /// Shown instead of the compass.
  final String? message;
  const QiblaView({super.key, this.heading, this.message});

  @override
  State<QiblaView> createState() => _QiblaViewState();
}

class _QiblaViewState extends State<QiblaView> {
  final StorageService _storage = StorageService();
  late final double _qibla =
      Qibla(Coordinates(_storage.latitude, _storage.longitude)).direction;

  /// How far to turn: negative = left, positive = right, within ±180.
  double _turn(double heading) {
    final d = (_qibla - heading) % 360;
    return d > 180 ? d - 360 : d;
  }

  static bool _facing(double turn) => turn.abs() < 5;

  @override
  void didUpdateWidget(QiblaView old) {
    super.didUpdateWidget(old);
    final before = old.heading, now = widget.heading;
    if (now == null || !_facing(_turn(now))) return;
    // A small tap in the hand on reaching the Qibla.
    if (before == null || !_facing(_turn(before))) {
      HapticFeedback.mediumImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: context.palette.top),
        const RepaintBoundary(child: CustomPaint(painter: PatternPainter())),
        SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                child: Row(
                  children: [
                    IconTile(
                        icon: AppIcons.back,
                        label: tr('go_back'),
                        onTop: true,
                        onTap: () => Navigator.maybePop(context)),
                    const SizedBox(width: 10),
                    Expanded(child: ScreenTitle(tr('qibla'))),
                  ],
                ),
              ),
              Expanded(child: _content()),
            ],
          ),
        ),
      ],
    );
  }

  Widget _content() {
    final message = widget.message;
    if (message != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 18, height: 1.6, color: Palette.onTop)),
        ),
      );
    }
    final heading = widget.heading;
    if (heading == null) {
      return const Center(
          child: CircularProgressIndicator(color: Palette.topAmber));
    }

    final turn = _turn(heading);
    final facing = _facing(turn);
    final shownHeading = (heading % 360).round() % 360;
    const quiet = TextStyle(
        fontSize: 16, height: 1.4, color: Palette.onTopMuted);

    return LayoutBuilder(
      builder: (context, box) {
        final dial =
            math.min(box.maxWidth - 60, box.maxHeight - 290).clamp(180.0, 340.0);
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                      trp('qibla_from',
                          {'city': displayCity(_storage.cityName)}),
                      textAlign: TextAlign.center,
                      style: quiet),
                  Text('${_qibla.round()}°',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                          fontSize: 34,
                          height: 1.3,
                          fontWeight: FontWeight.w800,
                          color: Palette.topAmber)),
                  const SizedBox(height: 10),
                  // Fixed mark: where the phone points.
                  CustomPaint(
                    size: const Size(28, 18),
                    painter: _MarkPainter(
                        facing ? Palette.topAmber : Palette.onTop),
                  ),
                  const SizedBox(height: 6),
                  Semantics(
                    label: tr('compass_label'),
                    child: CustomPaint(
                      size: Size.square(dial.toDouble()),
                      painter: _DialPainter(
                        heading: heading,
                        turn: turn,
                        facing: facing,
                        north: tr('north_letter'),
                        font: AppTheme.bodyFont(appLang.value),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                      tr(facing
                          ? 'facing_qibla'
                          : (turn > 0 ? 'turn_right' : 'turn_left')),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 24,
                          height: 1.35,
                          fontWeight: FontWeight.w800,
                          color: facing ? Palette.topAmber : Palette.onTop)),
                  const SizedBox(height: 4),
                  Text(trp('current_heading', {'d': '$shownHeading'}),
                      textAlign: TextAlign.center, style: quiet),
                  const SizedBox(height: 16),
                  Text(tr('calibrate_hint'),
                      textAlign: TextAlign.center,
                      style: quiet.copyWith(fontSize: 15)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MarkPainter extends CustomPainter {
  final Color color;
  const _MarkPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
      Path()
        ..moveTo(3, 2)
        ..lineTo(size.width - 3, 2)
        ..lineTo(size.width / 2, size.height - 2)
        ..close(),
      Paint()..color = color);

  @override
  bool shouldRepaint(_MarkPainter old) => old.color != color;
}

class _DialPainter extends CustomPainter {
  final double heading;
  final double turn;
  final bool facing;
  final String north;
  final String font;
  const _DialPainter({
    required this.heading,
    required this.turn,
    required this.facing,
    required this.north,
    required this.font,
  });

  static double _radians(double degrees) => degrees * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn for a 330 dial, then scaled to the size there is room for.
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / 330);

    canvas.drawCircle(
        Offset.zero, 160, Paint()..color = const Color(0x4717132A));
    canvas.drawCircle(
        Offset.zero,
        160,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = facing ? 4 : 2
          ..color = facing
              ? Palette.topAmber
              : Colors.white.withValues(alpha: 0.5));

    // The marks and the north letter turn with the world.
    canvas.save();
    canvas.rotate(_radians(-heading));
    for (int k = 0; k < 36; k++) {
      final major = k % 3 == 0;
      canvas.drawLine(
          const Offset(0, -150),
          Offset(0, major ? -128 : -136),
          Paint()
            ..strokeCap = StrokeCap.round
            ..strokeWidth = major ? 2.5 : 1.5
            ..color = Colors.white.withValues(alpha: major ? 0.9 : 0.45));
      canvas.rotate(_radians(10));
    }
    canvas.restore();

    drawStar(canvas, Offset.zero, 74,
        stroke: Colors.white.withValues(alpha: 0.35), strokeWidth: 1.5);

    final a = _radians(-heading - 90);
    final letter = TextPainter(
      text: TextSpan(
          text: north,
          style: TextStyle(
              fontFamily: font,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white)),
      textDirection: TextDirection.ltr,
    )..layout();
    letter.paint(
        canvas,
        Offset(108 * math.cos(a), 108 * math.sin(a)) -
            Offset(letter.width / 2, letter.height / 2));
    letter.dispose();

    // The way to the Kaaba.
    canvas.save();
    canvas.rotate(_radians(turn));
    canvas.drawLine(
        const Offset(0, -28),
        const Offset(0, -92),
        Paint()
          ..color = Palette.topAmber
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 5);
    canvas.translate(0, -118);
    drawStar(canvas, Offset.zero, 30, fill: Palette.topAmber);
    canvas.rotate(_radians(-turn)); // keeps the Kaaba upright
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(-11, -10, 22, 21), const Radius.circular(2)),
        Paint()..color = const Color(0xFF17132A));
    canvas.drawLine(
        const Offset(-11, -3),
        const Offset(11, -3),
        Paint()
          ..color = Palette.topAmber
          ..strokeWidth = 2.5);
    canvas.restore();

    drawStar(canvas, Offset.zero, 21.6, fill: Palette.topAmber);
  }

  @override
  bool shouldRepaint(_DialPainter old) =>
      old.heading != heading || old.turn != turn || old.north != north;
}
