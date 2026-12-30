import 'dart:convert';

import 'package:alarm/alarm.dart';
import 'package:fajr_app/services/alarm_plan.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, DateTime> _times(DateTime d) => {
      'fajr': DateTime(d.year, d.month, d.day, 4, 55),
      'dhuhr': DateTime(d.year, d.month, d.day, 11, 36),
      'asr': DateTime(d.year, d.month, d.day, 14, 34),
      'maghrib': DateTime(d.year, d.month, d.day, 16, 54),
      'isha': DateTime(d.year, d.month, d.day, 18, 24),
    };

List<PlannedAlarm> _plan(DateTime now,
        {Set<String> on = const {'fajr'}, bool pre = true}) =>
    buildAlarmPlan(
      now: now,
      prayerTimes: _times,
      isEnabled: on.contains,
      preAlarmEnabled: pre,
      preAlarmMinutes: 15,
    );

void main() {
  final evening = DateTime(2026, 12, 30, 20);

  test('sets a month of Fajr and two weeks of pre-alarms', () {
    final plan = _plan(evening);
    final fajr = plan.where((p) => !p.isPreAlarm).toList();
    expect(fajr.length, kFajrDaysAhead - 1); // today's has passed
    expect(plan.where((p) => p.isPreAlarm).length, kPreAlarmDaysAhead - 1);
    expect(fajr.first.time, DateTime(2026, 12, 31, 4, 55));
    expect(fajr.every((p) => isFajrAlarmId(p.id)), isTrue);
  });

  test('never plans the past, never repeats an ID, stays under the limit', () {
    final plan =
        _plan(evening, on: {'fajr', 'dhuhr', 'asr', 'maghrib', 'isha'});
    expect(plan.every((p) => p.time.isAfter(evening)), isTrue);
    expect(plan.map((p) => p.id).toSet().length, plan.length);
    expect(plan.any((p) => isTestAlarmId(p.id)), isFalse);
    expect(plan.length, lessThan(100)); // Android allows 500 per app
  });

  test('tomorrow keeps the same IDs, so correct alarms are left alone', () {
    final today = {for (final p in _plan(evening)) p.id: p.time};
    final tomorrow = _plan(evening.add(const Duration(days: 1)));
    final shared = tomorrow.where((p) => today.containsKey(p.id)).toList();
    expect(shared.length, greaterThan(35));
    expect(shared.every((p) => today[p.id] == p.time), isTrue);
  });

  test('between pre-alarm and adhan, the adhan is still planned', () {
    final plan = _plan(DateTime(2026, 12, 31, 4, 45));
    expect(plan.first.isPreAlarm, isFalse);
    expect(plan.first.time, DateTime(2026, 12, 31, 4, 55));
  });

  test('switched-off prayers are not planned', () {
    expect(_plan(evening, on: {}), isEmpty);
    expect(_plan(evening, pre: false).any((p) => p.isPreAlarm), isFalse);
  });

  test('an alarm read back from storage equals the one that was saved', () {
    final p = _plan(evening).first;
    for (final volume in [
      const VolumeSettings.fixed(volume: 0.8),
      // Not const: the library checks the duration in a way const can't do.
      VolumeSettings.fade(
          volume: 1.0, fadeDuration: const Duration(seconds: 5)),
    ]) {
      final alarm = AlarmSettings(
        id: p.id,
        dateTime: p.time,
        assetAudioPath: 'assets/sounds/pre_alarm.m4a',
        loopAudio: false,
        warningNotificationOnKill: false,
        allowSameSecondScheduling: true,
        volumeSettings: volume,
        notificationSettings: const NotificationSettings(
            title: 'الفجر', body: 'x', stopButton: 'إيقاف'),
        payload: 'pre:fajr',
      );
      final back = AlarmSettings.fromJson(
          jsonDecode(jsonEncode(alarm.toJson())) as Map<String, dynamic>);
      expect(back, alarm);
    }
  });
}
