import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/prayer_service.dart';
import '../theme/app_theme.dart';
import 'drawings.dart';
import 'ui.dart';

/// The five prayers of a day side by side.
class PrayerStrip extends StatelessWidget {
  final List<PrayerSlot> prayers;

  /// The prayer to highlight, or null when the strip shows another day.
  final int? nextIndex;

  /// True after Isha, when the highlighted Fajr is tomorrow's.
  final bool nextIsTomorrow;

  const PrayerStrip({
    super.key,
    required this.prayers,
    this.nextIndex,
    this.nextIsTomorrow = false,
  });

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int i = 0; i < prayers.length; i++)
              Expanded(child: _cell(context, i)),
          ],
        ),
      );

  Widget _cell(BuildContext context, int i) {
    final p = context.palette;
    final slot = prayers[i];
    final isNext = i == nextIndex;
    final isPast =
        nextIndex != null && !isNext && (nextIsTomorrow || i < nextIndex!);
    final color = isNext ? p.strong : (isPast ? p.muted : p.text);
    final part = isNext && nextIsTomorrow
        ? tr('tomorrow')
        : dayPartLong(slot.time);

    Widget line(String text, double size, FontWeight weight) => FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(text,
              maxLines: 1,
              style: TextStyle(
                  fontSize: size,
                  height: 1.25,
                  fontWeight: weight,
                  color: color)),
        );

    return MergeSemantics(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 1),
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
        decoration: BoxDecoration(
          color: isNext ? p.soft : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            StarIcon(
              size: 18,
              fill: isNext ? p.amber : (isPast ? p.past : null),
              stroke: isNext || isPast ? null : p.line,
            ),
            const SizedBox(height: 6),
            line(tr('prayer_${slot.key}'), 16,
                isNext ? FontWeight.w800 : FontWeight.w500),
            const SizedBox(height: 5),
            line(clockText(slot.time), 17,
                isNext ? FontWeight.w800 : FontWeight.w700),
            const SizedBox(height: 5),
            line(part, 13, FontWeight.w400),
          ],
        ),
      ),
    );
  }
}
