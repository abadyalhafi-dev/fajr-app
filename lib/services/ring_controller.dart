import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'alarm_service.dart';

/// Knows which alarm is ringing right now. The alarm screen is shown whenever
/// [ringing] is not null, so it appears however the app was started and goes
/// away however the alarm ended.
///
/// The phone itself is the source of truth. The library's messages only tell
/// us when to look, because they are missed when the app is still starting.
class RingController {
  RingController._();
  static final RingController instance = RingController._();

  static const MethodChannel _channel = MethodChannel('fajr_app/volume');

  final ValueNotifier<AlarmSettings?> ringing =
      ValueNotifier<AlarmSettings?>(null);
  bool get isRinging => ringing.value != null;

  /// True while a phone call holds back the sound. See RingGuard.kt.
  final ValueNotifier<bool> quietForCall = ValueNotifier<bool>(false);

  bool _listening = false;
  bool _stopping = false;
  Timer? _watch;

  /// Longer than the adhan recording (4 minutes 6 seconds).
  static const Duration _longestAlarm = Duration(minutes: 5);

  void listen() {
    if (_listening) return;
    _listening = true;

    // Volume keys, forwarded by MainActivity, stop a ringing alarm.
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'volumeButtonPressed') await stopRinging();
      if (call.method == 'quietForCall') {
        quietForCall.value = call.arguments == true;
      }
    });

    Alarm.ringing.listen((_) => _onLibraryUpdate());
  }

  /// Asks the phone what is ringing and shows it. Returns false if nothing is.
  Future<bool> refresh() async {
    try {
      final soon = DateTime.now().add(const Duration(seconds: 1));
      final due = [
        for (final a in await Alarm.getAlarms())
          if (a.dateTime.isBefore(soon)) a
      ]..sort((a, b) => b.dateTime.compareTo(a.dateTime));
      for (final a in due) {
        if (await Alarm.isRinging(a.id)) {
          _show(a);
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  Future<void> stopRinging() async {
    final alarm = ringing.value;
    if (alarm == null || _stopping) return;
    _stopping = true;
    try {
      await Alarm.stop(alarm.id);
    } catch (_) {
    } finally {
      _stopping = false;
    }
    // True if the stop failed, or if a waiting alarm has started.
    if (!await refresh()) _clear();
  }

  Future<void> _onLibraryUpdate() async {
    // Scheduling causes many of these messages while nothing is ringing.
    if (!isRinging && Alarm.ringing.value.alarms.isEmpty) return;
    if (await refresh()) return;
    // Read now, not before the wait: the alarm may have been stopped meanwhile.
    final reported = Alarm.ringing.value.alarms.toList();
    if (reported.isEmpty) {
      _clear();
    } else {
      // Reported but no sound playing. Show it anyway so it can be stopped: it
      // may still be vibrating.
      reported.sort((a, b) => b.dateTime.compareTo(a.dateTime));
      _show(reported.first);
    }
  }

  void _show(AlarmSettings alarm) {
    if (ringing.value?.id != alarm.id) {
      ringing.value = alarm;
      _askIfQuiet();
    }
    _watch ??= Timer.periodic(const Duration(seconds: 5), (_) => _check());
  }

  /// The call may have been noticed before this app's screen existed.
  Future<void> _askIfQuiet() async {
    try {
      quietForCall.value =
          await _channel.invokeMethod<bool>('isQuietForCall') ?? false;
    } catch (_) {}
  }

  /// Safety net: closes the screen if the alarm ended without telling us. It
  /// waits until the alarm must be over, so it can never cut one short.
  Future<void> _check() async {
    final alarm = ringing.value;
    if (alarm == null || _stopping) return;
    if (DateTime.now().difference(alarm.dateTime) < _longestAlarm) return;
    if (await refresh()) return;
    if (ringing.value?.id == alarm.id) await stopRinging();
  }

  void _clear() {
    _watch?.cancel();
    _watch = null;
    quietForCall.value = false;
    if (ringing.value == null) return;
    ringing.value = null;
    // An alarm just finished: top the schedule up again.
    Future.delayed(const Duration(seconds: 1), () async {
      if (isRinging) return;
      try {
        await AlarmService().rescheduleAll();
      } catch (_) {}
    });
  }
}
