import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/alarm_plan.dart';
import '../services/alarm_service.dart';
import '../services/prayer_service.dart';
import '../services/ring_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/drawings.dart';

/// Full-screen UI shown while an alarm rings. The `alarm` package plays the
/// sound; this screen shows the message and a stop button. It is placed over
/// the whole app by main.dart for as long as [RingController] reports an alarm.
///
/// It looks the same day and night, dark enough for a dark room.
class AlarmRingingScreen extends StatelessWidget {
  final AlarmSettings alarm;
  const AlarmRingingScreen({super.key, required this.alarm});

  static const Color background = Color(0xFF241B4B);

  /// The prayer's own time. The pre-alarm rings earlier than that, so for it
  /// the time is looked up.
  DateTime _timeToShow(String key, bool isMain) {
    if (isMain || isTestAlarmId(alarm.id)) return alarm.dateTime;
    try {
      return PrayerService()
          .prayersForDate(alarm.dateTime)
          .firstWhere((p) => p.key == key)
          .time;
    } catch (_) {
      return alarm.dateTime;
    }
  }

  @override
  Widget build(BuildContext context) {
    final payload = alarm.payload ?? '';
    final isMain = !payload.startsWith(AlarmService.payloadPre);
    final key = payload.contains(':') ? payload.split(':').last : 'fajr';
    final time = _timeToShow(key, isMain);
    final String sentence;
    if (!isMain) {
      sentence = tr('get_ready');
    } else {
      sentence = tr(key == 'fajr' ? 'better_than_sleep' : 'come_to_prayer');
    }

    return Scaffold(
      backgroundColor: background,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const CustomPaint(painter: PatternPainter(opacity: 0.09)),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  flex: 9,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                    child: CustomPaint(
                      size: Size.infinite,
                      painter: _HorizonPainter(
                        prayerKey: key,
                        rightToLeft:
                            Directionality.of(context) == TextDirection.rtl,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 11,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                    // Shrinks to fit, so the button below is always in reach.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        children: [
                          Text(tr(isMain ? 'its_time' : 'almost_time'),
                              style: const TextStyle(
                                  fontSize: 20,
                                  height: 1.35,
                                  color: Palette.onTopMuted)),
                          Text(tr('prayer_$key'),
                              style: const TextStyle(
                                  fontFamily: AppTheme.headingFont,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 68,
                                  height: 1.25,
                                  color: Palette.onTop)),
                          Text(clockText(time),
                              textDirection: TextDirection.ltr,
                              style: const TextStyle(
                                  fontSize: 42,
                                  height: 1.25,
                                  fontWeight: FontWeight.w700,
                                  color: Palette.topAmber)),
                          const SizedBox(height: 12),
                          ValueListenableBuilder<bool>(
                            valueListenable:
                                RingController.instance.quietForCall,
                            builder: (context, quiet, _) => Text(
                                quiet ? tr('quiet_for_call') : sentence,
                                style: const TextStyle(
                                    fontSize: 21,
                                    height: 1.4,
                                    color: Palette.onTop)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 0, 28, 28),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Palette.topAmber,
                            foregroundColor: background,
                            minimumSize: const Size.fromHeight(72),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22)),
                          ),
                          onPressed: RingController.instance.stopRinging,
                          child: Text(tr('stop'),
                              style: TextStyle(
                                  fontFamily: AppTheme.bodyFont(appLang.value),
                                  fontSize: 25,
                                  height: 1.3,
                                  fontWeight: FontWeight.w800)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(tr('or_volume_key'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 16, color: Palette.onTopMuted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The sun's path over a horizon, with the star at the prayer that is due.
class _HorizonPainter extends CustomPainter {
  final String prayerKey;
  final bool rightToLeft;
  const _HorizonPainter({required this.prayerKey, required this.rightToLeft});

  // From the approved drawing, on a field 342 wide and 280 high.
  static const Map<String, Offset> _stars = {
    'fajr': Offset(302, 218),
    'dhuhr': Offset(251, 87),
    'asr': Offset(171, 50),
    'maghrib': Offset(91, 87),
    'isha': Offset(38, 196),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 342 < size.height / 280
        ? size.width / 342
        : size.height / 280;
    canvas.translate(
        (size.width - 342 * scale) / 2, size.height - 280 * scale);
    canvas.scale(scale);
    if (!rightToLeft) {
      canvas.translate(342, 0);
      canvas.scale(-1, 1);
    }

    canvas.drawArc(
        const Rect.fromLTRB(31, 50, 311, 470),
        3.14159265,
        3.14159265,
        false,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    canvas.drawLine(
        const Offset(0, 260),
        const Offset(342, 260),
        Paint()
          ..color = Palette.topAmber
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2);

    _stars.forEach((key, at) {
      if (key == prayerKey) return;
      drawStar(canvas, at, 12,
          fill: AlarmRingingScreen.background,
          stroke: const Color(0xFFCFC5E8),
          strokeWidth: 1.5);
    });
    final due = _stars[prayerKey] ?? _stars['fajr']!;
    drawStar(canvas, due, 40, stroke: Palette.topAmber, strokeWidth: 1.6);
    drawStar(canvas, due, 27, fill: Palette.topAmber);
  }

  @override
  bool shouldRepaint(_HorizonPainter old) =>
      old.prayerKey != prayerKey || old.rightToLeft != rightToLeft;
}
