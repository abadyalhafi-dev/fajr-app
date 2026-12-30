/// Decides which alarms should exist. Plain Dart with no phone calls, so it
/// can be checked by the tests in test/alarm_plan_test.dart.
library;

/// Fajr is set furthest ahead: it must keep ringing on a phone where nobody
/// opens the app. The rest are refreshed every time the app runs.
const int kFajrDaysAhead = 30;
const int kPreAlarmDaysAhead = 14;
const int kOtherDaysAhead = 7;

/// The alarm volume can't be set lower than this, so a slip of the finger
/// can't silence Fajr.
const double kMinAlarmVolume = 0.5;

const String kFajrPreKey = 'fajr_pre';

/// IDs from here up belong to the test alarms.
const int kTestIdStart = 900000;

const Map<String, int> _idBlocks = {
  kFajrPreKey: 100000,
  'fajr': 200000,
  'dhuhr': 300000,
  'asr': 400000,
  'maghrib': 500000,
  'isha': 600000,
};

/// One ID per prayer per calendar date. The same alarm keeps the same ID every
/// day, so refreshing the schedule leaves correct alarms untouched.
int alarmIdFor(String key, DateTime day) {
  final dayNumber = DateTime.utc(day.year, day.month, day.day)
          .millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
  return _idBlocks[key]! + dayNumber;
}

bool isFajrAlarmId(int id) => id >= 200000 && id < 300000;
bool isTestAlarmId(int id) => id >= kTestIdStart;

class PlannedAlarm {
  final int id;
  final String prayerKey;
  final bool isPreAlarm;
  final DateTime time;

  const PlannedAlarm({
    required this.id,
    required this.prayerKey,
    required this.isPreAlarm,
    required this.time,
  });
}

/// Every alarm that should be set as of [now], soonest first.
List<PlannedAlarm> buildAlarmPlan({
  required DateTime now,
  required Map<String, DateTime> Function(DateTime day) prayerTimes,
  required bool Function(String prayerKey) isEnabled,
  required bool preAlarmEnabled,
  required int preAlarmMinutes,
}) {
  final plan = <PlannedAlarm>[];

  void add(String key, DateTime day, DateTime time, {bool pre = false}) {
    if (!time.isAfter(now)) return;
    plan.add(PlannedAlarm(
      id: alarmIdFor(pre ? kFajrPreKey : key, day),
      prayerKey: key,
      isPreAlarm: pre,
      // Whole milliseconds, so a saved alarm compares equal to a new one.
      time: DateTime.fromMillisecondsSinceEpoch(time.millisecondsSinceEpoch),
    ));
  }

  // Starts from yesterday because Isha can fall after midnight in some places.
  for (int offset = -1; offset < kFajrDaysAhead; offset++) {
    final day = DateTime(now.year, now.month, now.day + offset);
    prayerTimes(day).forEach((key, time) {
      if (!isEnabled(key)) return;
      if (key == 'fajr') {
        add(key, day, time);
        if (preAlarmEnabled && offset < kPreAlarmDaysAhead) {
          add(key, day, time.subtract(Duration(minutes: preAlarmMinutes)),
              pre: true);
        }
      } else if (offset < kOtherDaysAhead) {
        add(key, day, time);
      }
    });
  }

  plan.sort((a, b) => a.time.compareTo(b.time));
  return plan;
}
