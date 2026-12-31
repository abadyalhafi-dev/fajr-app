import 'dart:math' as math;

import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/strings.dart';
import '../services/compass_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/drawings.dart';
import '../widgets/ui.dart';

/// Qibla compass: shows the direction to the Kaaba from the saved location.
/// Both the bearing (adhan package) and the phone's direction
/// ([CompassService]) are measured from true north.
class QiblaScreen extends StatefulWidget {
  const QiblaScreen({super.key});

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  final StorageService _storage = StorageService();
  late final Stream<CompassReading> _compass =
      CompassService.readings(_storage.latitude, _storage.longitude);

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: context.palette.top,
        body: StreamBuilder<CompassReading>(
          stream: _compass,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              final error = snapshot.error;
              final missing =
                  error is PlatformException && error.code == 'no_compass';
              return QiblaView(
                  message:
                      tr(missing ? 'compass_unavailable' : 'compass_read_error'));
            }
            return QiblaView(reading: snapshot.data);
          },
        ),
      );
}

/// The screen's content for one compass reading.
class QiblaView extends StatefulWidget {
  /// Null while waiting for the first reading.
  final CompassReading? reading;

  /// Shown instead of the compass.
  final String? message;
  const QiblaView({super.key, this.reading, this.message});

  @override
  State<QiblaView> createState() => _QiblaViewState();
}

class _QiblaViewState extends State<QiblaView> {
  final StorageService _storage = StorageService();
  late final double _qibla =
      Qibla(Coordinates(_storage.latitude, _storage.longitude)).direction;

  bool _facing = false;

  @override
  void initState() {
    super.initState();
    _updateFacing();
  }

  @override
  void didUpdateWidget(QiblaView old) {
    super.didUpdateWidget(old);
    final before = _facing;
    _updateFacing();
    // A small tap in the hand on reaching the Qibla.
    if (_facing && !before) HapticFeedback.mediumImpact();
  }

  /// How far to turn: negative = left, positive = right, within ±180.
  double _turn(double heading) {
    final d = (_qibla - heading) % 360;
    return d > 180 ? d - 360 : d;
  }

  /// Facing means within 3 degrees, and only when the compass can be trusted.
  /// Reaching it takes a little more than keeping it, so the gold light does
  /// not flicker at the edge.
  void _updateFacing() {
    final reading = widget.reading;
    _facing = reading != null &&
        reading.state == CompassState.good &&
        _turn(reading.heading).abs() < (_facing ? 3 : 2.5);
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
    final reading = widget.reading;
    if (reading == null) {
      return const Center(
          child: CircularProgressIndicator(color: Palette.topAmber));
    }

    final heading = reading.heading;
    final turn = _turn(heading);
    final facing = _facing;
    final String instruction;
    if (facing) {
      instruction = tr('facing_qibla');
    } else if (turn.abs() < 3) {
      // Close, but the compass is not reliable enough to say so.
      instruction = reading.state == CompassState.good
          ? tr('almost_qibla')
          : tr('qibla_unsure');
    } else {
      instruction = tr(turn > 0 ? 'turn_right' : 'turn_left');
    }
    final shownHeading = (heading % 360).round() % 360;
    const quiet = TextStyle(
        fontSize: 16, height: 1.4, color: Palette.onTopMuted);

    return LayoutBuilder(
      builder: (context, box) {
        final dial =
            math.min(box.maxWidth - 60, box.maxHeight - 340).clamp(180.0, 340.0);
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
                          {'city': _storage.placeLabel}),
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
                  Text(instruction,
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
                  _CompassStatus(reading),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Says whether the compass can be trusted, and what to do if not.
class _CompassStatus extends StatelessWidget {
  final CompassReading reading;
  const _CompassStatus(this.reading);

  @override
  Widget build(BuildContext context) {
    final state = reading.state;
    if (state == CompassState.good) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const AppIcon(AppIcons.check, size: 20, color: Palette.onTopMuted),
          const SizedBox(width: 8),
          Flexible(
            child: Text(tr('compass_good'),
                style: const TextStyle(
                    fontSize: 15, height: 1.4, color: Palette.onTopMuted)),
          ),
        ],
      );
    }

    final disturbed = state == CompassState.disturbed;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0x5917132A),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Palette.topAmber, width: 1.5),
      ),
      child: Row(
        children: [
          const AppIcon(AppIcons.warning, size: 28, color: Palette.topAmber),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tr(disturbed ? 'compass_disturbed' : 'compass_uncalibrated'),
                    style: const TextStyle(
                        fontSize: 17,
                        height: 1.35,
                        fontWeight: FontWeight.w800,
                        color: Palette.onTop)),
                Text(tr(disturbed ? 'compass_disturbed_hint' : 'calibrate_hint'),
                    style: const TextStyle(
                        fontSize: 15, height: 1.4, color: Palette.onTopMuted)),
                if (disturbed)
                  Text(
                      '${reading.strength.round()} / '
                      '${reading.expectedStrength.round()} µT',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                          fontSize: 14, height: 1.4, color: Palette.onTopMuted)),
              ],
            ),
          ),
        ],
      ),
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
      old.heading != heading ||
      old.turn != turn ||
      old.facing != facing ||
      old.north != north;
}
