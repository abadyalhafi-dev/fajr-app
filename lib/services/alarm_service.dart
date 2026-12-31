import 'dart:async';
import 'dart:io';

import 'package:alarm/alarm.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../l10n/strings.dart';
import 'alarm_plan.dart';
import 'on_top_permission.dart';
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
  // Replace a recording under its old name: alarms already set on a phone point
  // to that name, and would ring in silence if it were gone after an update.
  static const String mainSound = 'assets/sounds/adhan_madinah.m4a';
  static const String preSound = 'assets/sounds/pre_alarm.m4a';

  // Payload prefixes so the UI knows which screen text to show.
  static const String payloadMain = 'main:';
  static const String payloadPre = 'pre:';

  static const int _testPreId = kTestIdStart + 1;
  static const int _testMainId = kTestIdStart + 2;

  /// Time of the last Fajr alarm currently set, or null if there is none.
  final ValueNotifier<DateTime?> fajrSetUntil = ValueNotifier<DateTime?>(null);

  /// How many alarms could not be set in the last pass. 0 = all fine.
  final ValueNotifier<int> failedCount = ValueNotifier<int>(0);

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

  /// True when Android allows everything the alarm needs.
  Future<bool> hasAllPermissions() async =>
      await Permission.notification.isGranted &&
      await Permission.scheduleExactAlarm.isGranted &&
      await Permission.ignoreBatteryOptimizations.isGranted &&
      await canAppearOnTop();

  // ---------------- Scheduling ----------------

  Timer? _soon;

  /// Applies a changed setting to the alarms. Waits a moment first, so ten
  /// quick taps cause one update instead of ten.
  void applySoon() {
    _soon?.cancel();
    _soon = Timer(const Duration(milliseconds: 400), _applyNow);
  }

  /// Called when the app goes to the background, so a change made just before
  /// leaving is not lost.
  void applyPending() {
    if (_soon?.isActive ?? false) {
      _soon!.cancel();
      _applyNow();
    }
  }

  Future<void> _applyNow() async {
    try {
      await rescheduleAll();
    } catch (_) {
      // Tried again the next time the app is opened.
    }
  }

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
      failedCount.value = failed;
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
          title: trp('notify_almost', {'name': tr('prayer_${p.prayerKey}')}),
          isPreAlarm: true,
          prayerKey: p.prayerKey,
        )
      : _buildAlarm(
          id: p.id,
          when: p.time,
          title: trp('notify_time', {'name': tr('prayer_${p.prayerKey}')}),
          isPreAlarm: false,
          prayerKey: p.prayerKey,
        );

  /// The sound for one alarm. A chosen file is used only if it is really there;
  /// a missing file would make the alarm ring in silence.
  String _soundFor({required bool isPreAlarm, required String prayerKey}) {
    final builtIn = isPreAlarm ? preSound : mainSound;
    if (prayerKey != 'fajr') return builtIn;
    final chosen = _storage.customSoundPath(isPreAlarm: isPreAlarm);
    if (chosen == null) return builtIn;
    try {
      final file = File(chosen);
      if (file.existsSync() && file.lengthSync() > 0) return chosen;
    } catch (_) {}
    return builtIn;
  }

  AlarmSettings _buildAlarm({
    required int id,
    required DateTime when,
    required String title,
    required bool isPreAlarm,
    required String prayerKey,
  }) {
    final volume = _storage.alarmVolume;
    final sound = _soundFor(isPreAlarm: isPreAlarm, prayerKey: prayerKey);
    return AlarmSettings(
      id: id,
      dateTime: when,
      assetAudioPath: sound,
      loopAudio: false,
      vibrate: _storage.vibrationEnabled,
      warningNotificationOnKill: false,
      androidFullScreenIntent: true,
      // If another alarm is still sounding, wait for it instead of being
      // dropped. The library's name for this is misleading.
      allowSameSecondScheduling: true,
      // The pre-alarm sound that comes with the app already rises gently.
      volumeSettings: sound == preSound
          ? VolumeSettings.fixed(volume: volume)
          : VolumeSettings.fade(
              volume: volume,
              fadeDuration: const Duration(seconds: 5),
            ),
      notificationSettings: NotificationSettings(
        title: title,
        body: tr('notify_body'),
        stopButton: tr('stop'),
        icon: 'ic_notification',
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
      title: trp('notify_almost', {'name': tr('prayer_fajr')}),
      isPreAlarm: true,
      prayerKey: 'fajr',
    ));
    final main = await _trySet(_buildAlarm(
      id: _testMainId,
      when: now.add(const Duration(minutes: 3)),
      title: trp('notify_time', {'name': tr('prayer_fajr')}),
      isPreAlarm: false,
      prayerKey: 'fajr',
    ));
    return pre && main;
  }
}
