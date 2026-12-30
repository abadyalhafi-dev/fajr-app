import 'package:alarm/alarm.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import 'alarm_plan.dart';
import 'prayer_service.dart';
import 'storage_service.dart';

/// Alarm engine built on the `alarm` package (v5).
/// Plays a bundled sound through a native foreground service, wakes the
/// screen, and fires even if the app is killed.
class AlarmService {
  static final AlarmService _instance = AlarmService._internal();
  factory AlarmService() => _instance;
  AlarmService._internal();

  final PrayerService _prayer = PrayerService();
  final StorageService _storage = StorageService();

  // Bundled sounds (must exist in assets/sounds/).
  static const String _mainSound = 'assets/sounds/adhan_madinah.m4a';
  static const String _preSound = 'assets/sounds/pre_alarm.m4a';

  // Payload prefixes so the UI knows which screen text to show.
  static const String payloadMain = 'main:';
  static const String payloadPre = 'pre:';

  static const int _testPreId = kTestIdStart + 1;
  static const int _testMainId = kTestIdStart + 2;

  /// Time of the last Fajr alarm currently set, or null if there is none.
  final ValueNotifier<DateTime?> fajrSetUntil = ValueNotifier<DateTime?>(null);

  Future<void>? _init;

  /// Starts the alarm library. Safe to call more than once.
  Future<void> init() async {
    final pending = _init ??= Alarm.init();
    try {
      await pending;
    } catch (_) {
      _init = null; // let the next call try again
      rethrow;
    }
  }

  Future<void> requestPermissions() async {
    if (await Permission.notification.isDenied) {
      await Permission.notification.request();
    }
    if (await Permission.scheduleExactAlarm.isDenied) {
      await Permission.scheduleExactAlarm.request();
    }
    if (await Permission.ignoreBatteryOptimizations.isDenied) {
      await Permission.ignoreBatteryOptimizations.request();
    }
  }

  // ---------------- Scheduling ----------------

  Future<int>? _running;
  bool _runAgain = false;

  /// Brings the phone's alarms in line with the settings and returns how many
  /// could not be set (0 = everything is fine).
  ///
  /// Only one pass runs at a time. A call made during a pass makes it run once
  /// more, so the last change always wins.
  Future<int> rescheduleAll() {
    final running = _running;
    if (running != null) {
      _runAgain = true;
      return running;
    }
    return _running = _runPasses();
  }

  Future<int> _runPasses() async {
    try {
      int failed;
      do {
        _runAgain = false;
        failed = await _syncOnce();
      } while (_runAgain);
      return failed;
    } finally {
      _running = null;
    }
  }

  /// One pass. Alarms that are already right are left alone, new ones are set
  /// before old ones are removed, and one failure never stops the rest.
  Future<int> _syncOnce() async {
    try {
      await init();
    } catch (_) {
      // Setting alarms works without it; only the live ringing state is lost.
    }

    final now = DateTime.now();
    final plan = buildAlarmPlan(
      now: now,
      prayerTimes: (day) =>
          {for (final p in _prayer.prayersForDate(day)) p.key: p.time},
      isEnabled: _storage.isPrayerAlarmEnabled,
      preAlarmEnabled: _storage.preAlarmEnabled,
      preAlarmMinutes: _storage.preAlarmMinutes,
    );
    final wanted = {for (final p in plan) p.id: _settingsFor(p)};
    final existing = {for (final a in await _savedAlarms()) a.id: a};

    int failed = 0;
    for (final alarm in wanted.values) {
      final old = existing[alarm.id];
      if (old == alarm) continue;
      // Replacing an alarm stops it first, so never replace a ringing one.
      if (old != null && !old.dateTime.isAfter(now)) {
        if (await Alarm.isRinging(old.id)) continue;
      }
      if (!await _trySet(alarm)) failed++;
    }

    for (final old in existing.values) {
      if (wanted.containsKey(old.id) || isTestAlarmId(old.id)) continue;
      // Due already: it is ringing or about to. The library cleans up after it.
      if (!old.dateTime.isAfter(now)) continue;
      try {
        await Alarm.stop(old.id);
      } catch (_) {}
    }

    await _updateFajrSetUntil();
    return failed;
  }

  Future<List<AlarmSettings>> _savedAlarms() async {
    try {
      return await Alarm.getAlarms();
    } catch (_) {
      return const []; // unreadable list: set everything again
    }
  }

  Future<bool> _trySet(AlarmSettings alarm) async {
    for (int attempt = 0; attempt < 2; attempt++) {
      try {
        if (await Alarm.set(alarmSettings: alarm)) return true;
      } catch (_) {}
    }
    return false;
  }

  Future<void> _updateFajrSetUntil() async {
    DateTime? last;
    for (final a in await _savedAlarms()) {
      if (!isFajrAlarmId(a.id)) continue;
      if (last == null || a.dateTime.isAfter(last)) last = a.dateTime;
    }
    fajrSetUntil.value = last;
  }

  AlarmSettings _settingsFor(PlannedAlarm p) => p.isPreAlarm
      ? _buildAlarm(
          id: p.id,
          when: p.time,
          title: 'اقترب وقت الفجر',
          isPreAlarm: true,
          prayerKey: p.prayerKey,
        )
      : _buildAlarm(
          id: p.id,
          when: p.time,
          title: 'حان وقت ${PrayerService.arabicNames[p.prayerKey]}',
          isPreAlarm: false,
          prayerKey: p.prayerKey,
        );

  AlarmSettings _buildAlarm({
    required int id,
    required DateTime when,
    required String title,
    required bool isPreAlarm,
    required String prayerKey,
  }) {
    final volume = _storage.alarmVolume;
    return AlarmSettings(
      id: id,
      dateTime: when,
      assetAudioPath: isPreAlarm ? _preSound : _mainSound,
      loopAudio: false,
      vibrate: _storage.vibrationEnabled,
      warningNotificationOnKill: false,
      androidFullScreenIntent: true,
      // If another alarm is still sounding, wait for it instead of being
      // dropped. The library's name for this is misleading.
      allowSameSecondScheduling: true,
      // The pre-alarm sound already rises gently by itself.
      volumeSettings: isPreAlarm
          ? VolumeSettings.fixed(volume: volume)
          : VolumeSettings.fade(
              volume: volume,
              fadeDuration: const Duration(seconds: 5),
            ),
      notificationSettings: NotificationSettings(
        title: title,
        body: 'اضغط لإيقاف المنبه',
        stopButton: 'إيقاف',
      ),
      payload: '${isPreAlarm ? payloadPre : payloadMain}$prayerKey',
    );
  }

  // ---------------- Test ----------------

  /// Rings the pre-alarm in 1 minute and the adhan in 3, using exactly the
  /// same path as the real alarms. Returns false if either could not be set.
  Future<bool> scheduleTest() async {
    try {
      await init();
    } catch (_) {}
    final now = DateTime.fromMillisecondsSinceEpoch(
        DateTime.now().millisecondsSinceEpoch);
    final pre = await _trySet(_buildAlarm(
      id: _testPreId,
      when: now.add(const Duration(minutes: 1)),
      title: 'تجربة التنبيه المبكر',
      isPreAlarm: true,
      prayerKey: 'fajr',
    ));
    final main = await _trySet(_buildAlarm(
      id: _testMainId,
      when: now.add(const Duration(minutes: 3)),
      title: 'تجربة الأذان',
      isPreAlarm: false,
      prayerKey: 'fajr',
    ));
    return pre && main;
  }
}
