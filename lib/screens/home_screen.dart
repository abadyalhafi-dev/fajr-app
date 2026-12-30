import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';

import '../data/cities.dart';
import '../l10n/strings.dart';
import '../services/prayer_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/drawings.dart';
import '../widgets/prayer_strip.dart';
import '../widgets/sun_path.dart';
import '../widgets/ui.dart';
import 'qibla_screen.dart';

class HomeScreen extends StatefulWidget {
  /// Replaced in tests to show the screen at a chosen time.
  final DateTime Function() clock;
  const HomeScreen({super.key, this.clock = DateTime.now});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PrayerService _prayer = PrayerService();
  final StorageService _storage = StorageService();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Everything is worked out again every second, so the screen stays right
    // after a change of settings, city or date.
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  static String _two(int n) => n.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final now = widget.clock();
    final today = _prayer.prayersForDate(now);
    final next = _prayer.nextPrayer(now);
    final todayIndex = today.indexWhere((p) => p.time.isAfter(now));
    final isTomorrow = todayIndex < 0;
    final nextIndex = isTomorrow ? 0 : todayIndex;

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          // The arc takes the height the phone has to spare.
          final top = MediaQuery.paddingOf(context).top;
          final arcHeight =
              (box.maxHeight - top - 365).clamp(214.0, 330.0).toDouble();
          return SingleChildScrollView(
            child: Column(
              children: [
                TopBlock(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 8),
                  child: Column(
                    children: [
                      _header(now),
                      const SizedBox(height: 8),
                      _sunPath(
                          now, today, next, nextIndex, isTomorrow, arcHeight),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                  child: Column(
                    children: [
                      PrayerStrip(
                        prayers: isTomorrow ? [next, ...today.skip(1)] : today,
                        nextIndex: nextIndex,
                        nextIsTomorrow: isTomorrow,
                      ),
                      const SizedBox(height: 14),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _iqamaCard(now, today, next)),
                            const SizedBox(width: 12),
                            Expanded(child: _qiblaCard()),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _header(DateTime now) {
    final hijri = HijriCalendar.fromDate(now);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScreenTitle(tr('app_title')),
              Text(displayCity(_storage.cityName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 15, height: 1.4, color: Palette.onTopMuted)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${hijri.hDay} ${hijriMonthName(hijri.hMonth)} ${hijri.hYear}',
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                      fontSize: 16,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: Palette.onTop)),
              Text(
                  '${weekdayName(now.weekday)} ${now.day} ${gregMonthName(now.month)}',
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                      fontSize: 14, height: 1.4, color: Palette.onTopMuted)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sunPath(DateTime now, List<PrayerSlot> today, PrayerSlot next,
      int nextIndex, bool isTomorrow, double height) {
    double? progress;
    if (nextIndex > 0) {
      final from = today[nextIndex - 1].time;
      final whole = next.time.difference(from).inSeconds;
      if (whole > 0) progress = now.difference(from).inSeconds / whole;
    }
    var left = next.time.difference(now);
    if (left.isNegative) left = Duration.zero;
    final countdown =
        '${left.inHours}:${_two(left.inMinutes % 60)}:${_two(left.inSeconds % 60)}';

    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: SunPathPainter(
          nextIndex: nextIndex,
          progress: progress,
          rightToLeft: Directionality.of(context) == TextDirection.rtl,
          background: context.palette.top,
        ),
        child: Padding(
          // Keeps the words inside the arc.
          padding: EdgeInsets.fromLTRB(62, height * 0.33, 62, 24),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                Text(tr('next_prayer'),
                    style: const TextStyle(
                        fontSize: 15, height: 1.35, color: Palette.onTopMuted)),
                Text(tr('prayer_${next.key}'),
                    style: const TextStyle(
                        fontFamily: AppTheme.headingFont,
                        fontWeight: FontWeight.w600,
                        fontSize: 44,
                        height: 1.25,
                        color: Palette.onTop)),
                Text(countdown,
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                        fontSize: 32,
                        height: 1.25,
                        letterSpacing: 1,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                        color: Palette.onTop)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Between an adhan and its iqama this counts down to the iqama. Otherwise it
  /// shows when the next iqama is.
  Widget _iqamaCard(DateTime now, List<PrayerSlot> today, PrayerSlot next) {
    DateTime iqama(PrayerSlot p) =>
        p.time.add(Duration(minutes: _storage.iqamaOffset(p.key)));

    for (final p in today.reversed) {
      if (now.isBefore(p.time) || !now.isBefore(iqama(p))) continue;
      final left = iqama(p).difference(now);
      return _InfoCard(
        icon: AppIcons.clock,
        label: trp('iqama_after', {'name': tr('prayer_${p.key}')}),
        value: '${left.inMinutes}:${_two(left.inSeconds % 60)}',
        highlighted: true,
      );
    }
    final time = iqama(next);
    return _InfoCard(
      icon: AppIcons.clock,
      label: trp('iqama_of', {'name': tr('prayer_${next.key}')}),
      value: '${clockText(time)} ${dayPartShort(time)}',
    );
  }

  Widget _qiblaCard() => _InfoCard(
        icon: AppIcons.qibla,
        label: tr('direction'),
        value: tr('qibla'),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(builder: (_) => const QiblaScreen()),
        ),
      );
}

class _InfoCard extends StatelessWidget {
  final AppIcons icon;
  final String label;
  final String value;
  final bool highlighted;
  final VoidCallback? onTap;
  const _InfoCard({
    required this.icon,
    required this.label,
    required this.value,
    this.highlighted = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: highlighted ? p.soft : p.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: highlighted ? p.line : p.edge),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 84),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              AppIcon(icon, size: 28, color: p.line),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: TextStyle(
                            fontSize: 14, height: 1.3, color: p.muted)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(value,
                          style: TextStyle(
                              fontSize: 20,
                              height: 1.25,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                              color: highlighted ? p.strong : p.text)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
