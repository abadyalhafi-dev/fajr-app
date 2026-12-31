import 'package:adhan/adhan.dart';
import 'package:hijri/hijri_calendar.dart';
import 'storage_service.dart';

/// One prayer of a day.
class PrayerSlot {
  final String key; // fajr, dhuhr, asr, maghrib, isha
  final DateTime time;

  PrayerSlot({
    required this.key,
    required this.time,
  });
}

/// Calculates prayer times fully offline, by the method of the saved place's country.
class PrayerService {
  final StorageService _storage = StorageService();

  /// The five prayers of a date, for the saved place and its method.
  List<PrayerSlot> prayersForDate(DateTime date) {
    PrayerTimes calculate(double latitude) => PrayerTimes(
          Coordinates(latitude, _storage.longitude),
          DateComponents(date.year, date.month, date.day),
          _storage.method.parameters(
            isHanafi: _storage.isHanafiAsr,
            isRamadan: _isRamadan(date),
            latitude: latitude,
          ),
        );

    PrayerTimes? pt;
    try {
      pt = calculate(_storage.latitude);
    } catch (_) {
      // Handled below.
    }
    // Near the poles the sun may not rise or set at all, or hardly does. Use
    // the times of the nearest place with a normal day.
    if (pt == null || !_isInOrder(pt)) {
      pt = calculate(_storage.latitude.clamp(-60.0, 60.0).toDouble());
    }

    PrayerSlot build(String key, DateTime t) {
      final adj = _storage.prayerAdjustment(key);
      return PrayerSlot(
        key: key,
        time: t.add(Duration(minutes: adj)),
      );
    }

    return [
      build('fajr', pt.fajr),
      build('dhuhr', pt.dhuhr),
      build('asr', pt.asr),
      build('maghrib', pt.maghrib),
      build('isha', pt.isha),
    ];
  }

  static bool _isInOrder(PrayerTimes t) =>
      t.fajr.isBefore(t.dhuhr) &&
      t.dhuhr.isBefore(t.asr) &&
      t.asr.isBefore(t.maghrib) &&
      t.maghrib.isBefore(t.isha);

  static bool _isRamadan(DateTime date) {
    try {
      return HijriCalendar.fromDate(date).hMonth == 9;
    } catch (_) {
      return false;
    }
  }

  /// Returns the next upcoming prayer (looks into tomorrow if needed).
  PrayerSlot nextPrayer([DateTime? at]) {
    final now = at ?? DateTime.now();
    final today = prayersForDate(now);
    for (final p in today) {
      if (p.time.isAfter(now)) return p;
    }
    // All of today's prayers passed -> return tomorrow's Fajr
    final tomorrow =
        prayersForDate(DateTime(now.year, now.month, now.day + 1));
    return tomorrow.first;
  }
}
