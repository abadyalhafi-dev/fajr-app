import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/alarm_plan.dart';
import '../services/alarm_service.dart';
import '../services/prayer_service.dart';
import '../services/sound_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/drawings.dart';
import '../widgets/ui.dart';

/// The Alarm tab. Every change is saved and applied to the alarms by itself.
class AlarmSettingsScreen extends StatefulWidget {
  /// False while another tab is showing.
  final bool isOpen;

  /// Replaced in tests to show the screen at a chosen time.
  final DateTime Function() clock;
  const AlarmSettingsScreen(
      {super.key, this.isOpen = true, this.clock = DateTime.now});

  @override
  State<AlarmSettingsScreen> createState() => _AlarmSettingsScreenState();
}

class _AlarmSettingsScreenState extends State<AlarmSettingsScreen> {
  final StorageService _storage = StorageService();
  final AlarmService _alarm = AlarmService();
  final PrayerService _prayer = PrayerService();
  final SoundService _sounds = SoundService.instance;

  static const List<String> _prayerKeys = [
    'fajr',
    'dhuhr',
    'asr',
    'maghrib',
    'isha',
  ];

  // These follow the finger; saved when the slider is released.
  late double _volume = _storage.alarmVolume;
  late double _preMinutes = _storage.preAlarmMinutes.toDouble();

  bool _choosing = false;

  @override
  void didUpdateWidget(AlarmSettingsScreen old) {
    super.didUpdateWidget(old);
    if (old.isOpen && !widget.isOpen) {
      // After this frame: stopping changes what this screen shows.
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _sounds.stopListening());
    }
  }

  /// Shows a changed setting at once, then applies it to the alarms.
  void _changed(Future<void> saving) {
    setState(() {});
    saving.then((_) => _alarm.applySoon(), onError: (Object e) {
      if (mounted) {
        showMessage(context, '${tr('error_prefix')}$e', isError: true);
      }
    });
  }

  Future<void> _startTest() async {
    await _sounds.stopListening();
    var started = false;
    try {
      await _alarm.requestPermissions();
      started = await _alarm.scheduleTest();
    } catch (_) {}
    if (!mounted) return;
    if (started) {
      showMessage(context, tr('test_started'));
    } else {
      showMessage(context, trp('alarms_failed', {'n': '1'}), isError: true);
    }
  }

  Future<void> _chooseSound({required bool isPreAlarm}) async {
    if (_choosing) return;
    _choosing = true;
    try {
      if (_storage.customSoundPath(isPreAlarm: isPreAlarm) != null) {
        final original = await _askOriginalOrFile();
        if (original == null) return;
        if (original) {
          await _sounds.useOriginal(isPreAlarm: isPreAlarm);
          if (mounted) showMessage(context, tr('sound_changed'));
          return;
        }
      }
      final result = await _sounds.pick(isPreAlarm: isPreAlarm);
      if (!mounted) return;
      switch (result) {
        case PickResult.changed:
          showMessage(context, tr('sound_changed'));
        case PickResult.notUsable:
          showMessage(context, tr('sound_not_usable'), isError: true);
        case PickResult.cancelled:
          break;
      }
    } catch (_) {
      if (mounted) showMessage(context, tr('sound_not_usable'), isError: true);
    } finally {
      _choosing = false;
      if (mounted) setState(() {});
    }
  }

  /// True = original sound, false = a file, null = closed without choosing.
  Future<bool?> _askOriginalOrFile() => showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        builder: (sheet) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SettingRow(
                  leading: AppIcon(AppIcons.folder, color: sheet.palette.line),
                  title: tr('from_phone'),
                  onTap: () => Navigator.pop(sheet, false),
                ),
                SettingRow(
                  leading: AppIcon(AppIcons.volume, color: sheet.palette.line),
                  title: tr('back_to_original'),
                  divider: true,
                  onTap: () => Navigator.pop(sheet, true),
                ),
              ],
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          TopBlock(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ScreenTitle(tr('alarm_title')),
                const SizedBox(height: 12),
                _status(),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              children: [
                _failedCard(),
                _prayersCard(),
                const SizedBox(height: 14),
                _preAlarmCard(),
                const SizedBox(height: 14),
                _volumeCard(),
                const SizedBox(height: 14),
                _soundsCard(),
                const SizedBox(height: 14),
                PillButton(
                  text: tr('test_alarm'),
                  icon: AppIcons.alarm,
                  onTap: _startTest,
                ),
                const SizedBox(height: 12),
                Text(tr('saves_itself'),
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontSize: 14, color: context.palette.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// When the next Fajr alarm rings, and how far ahead alarms are set.
  Widget _status() {
    final on = _storage.isPrayerAlarmEnabled('fajr');
    final String title;
    if (on) {
      final now = widget.clock();
      var fajr = _prayer.prayersForDate(now).first.time;
      final isToday = fajr.isAfter(now);
      if (!isToday) {
        fajr = _prayer
            .prayersForDate(DateTime(now.year, now.month, now.day + 1))
            .first
            .time;
      }
      title = '${tr('prayer_fajr')} ${tr(isToday ? 'today' : 'tomorrow')} '
          '${clockText(fajr)} ${dayPartShort(fajr)}';
    } else {
      title = tr('fajr_alarm_off');
    }

    return Row(
      children: [
        StarIcon(
            size: 46,
            fill: on ? Palette.topAmber : null,
            stroke: on ? null : Palette.onTopMuted),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 22,
                      height: 1.3,
                      fontWeight: FontWeight.w800,
                      color: Palette.onTop)),
              if (on)
                ValueListenableBuilder<DateTime?>(
                  valueListenable: _alarm.fajrSetUntil,
                  builder: (context, until, _) => until == null
                      ? const SizedBox.shrink()
                      : Text(
                          trp('fajr_set_until', {
                            'd': '${until.day} ${gregMonthName(until.month)}',
                          }),
                          style: const TextStyle(
                              fontSize: 15,
                              height: 1.35,
                              color: Palette.onTopMuted)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// Stays on screen for as long as some alarms are not set.
  Widget _failedCard() => ValueListenableBuilder<int>(
        valueListenable: _alarm.failedCount,
        builder: (context, failed, _) => failed == 0
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: AppCard(
                  child: SettingRow(
                    leading: AppIcon(AppIcons.warning,
                        size: 28, color: context.palette.error),
                    title: trp('alarms_failed', {'n': '$failed'}),
                    subtitle: tr('try_again'),
                    bold: true,
                    onTap: _alarm.applySoon,
                  ),
                ),
              ),
      );

  Widget _prayersCard() {
    final p = context.palette;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardTitle(tr('prayers_adhan')),
          for (final key in _prayerKeys)
            Builder(builder: (context) {
              final on = _storage.isPrayerAlarmEnabled(key);
              final name = tr('prayer_$key');
              return SettingRow(
                leading: StarIcon(
                    size: 18,
                    fill: on ? p.amber : null,
                    stroke: on ? null : p.line),
                title: name,
                bold: on,
                divider: key != 'fajr',
                trailing: AppSwitch(
                  value: on,
                  label: name,
                  onChanged: (v) =>
                      _changed(_storage.setPrayerAlarmEnabled(key, v)),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _preAlarmCard() {
    final on = _storage.preAlarmEnabled;
    String words(double minutes) =>
        trp('prealarm_before', {'n': '${minutes.round()}'});
    return AppCard(
      child: Column(
        children: [
          SettingRow(
            title: tr('fajr_prealarm'),
            subtitle: words(_preMinutes),
            bold: true,
            trailing: AppSwitch(
              value: on,
              label: tr('fajr_prealarm'),
              onChanged: (v) => _changed(_storage.setPreAlarmEnabled(v)),
            ),
          ),
          if (on)
            StarSlider(
              value: _preMinutes,
              min: 5,
              max: 45,
              divisions: 8,
              describe: words,
              onChanged: (v) => setState(() => _preMinutes = v),
              onChangeEnd: (v) =>
                  _changed(_storage.setPreAlarmMinutes(v.round())),
            ),
        ],
      ),
    );
  }

  Widget _volumeCard() {
    final p = context.palette;
    String words(double volume) => '${(volume * 100).round()}%';
    return AppCard(
      child: Column(
        children: [
          SettingRow(
            leading: AppIcon(AppIcons.volume, size: 26, color: p.line),
            title: tr('alarm_volume'),
            subtitle: tr('alarm_volume_note'),
            bold: true,
            trailing: Text(words(_volume),
                textDirection: TextDirection.ltr,
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: p.brand)),
          ),
          StarSlider(
            value: _volume,
            min: kMinAlarmVolume,
            max: 1,
            divisions: 5,
            describe: words,
            onChanged: (v) => setState(() => _volume = v),
            onChangeEnd: (v) => _changed(_storage.setAlarmVolume(v)),
          ),
          SettingRow(
            leading: AppIcon(AppIcons.vibration, size: 26, color: p.line),
            title: tr('vibration_on_alarm'),
            divider: true,
            trailing: AppSwitch(
              value: _storage.vibrationEnabled,
              label: tr('vibration_on_alarm'),
              onChanged: (v) => _changed(_storage.setVibrationEnabled(v)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _soundsCard() => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CardTitle(tr('sounds')),
            _soundRow(isPreAlarm: false),
            _soundRow(isPreAlarm: true),
          ],
        ),
      );

  Widget _soundRow({required bool isPreAlarm}) => ValueListenableBuilder<bool?>(
        valueListenable: _sounds.playing,
        builder: (context, playing, _) {
          final isPlaying = playing == isPreAlarm;
          return SettingRow(
            title: tr(isPreAlarm ? 'prealarm_sound' : 'fajr_adhan_sound'),
            subtitle: _storage.customSoundName(isPreAlarm: isPreAlarm) ??
                tr(isPreAlarm ? 'sound_gentle' : 'sound_madinah'),
            divider: isPreAlarm,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconTile(
                  icon: isPlaying ? AppIcons.stop : AppIcons.play,
                  label: tr(isPlaying ? 'stop_listening' : 'listen'),
                  onTap: () => isPlaying
                      ? _sounds.stopListening()
                      : _sounds.listen(isPreAlarm: isPreAlarm),
                ),
                const SizedBox(width: 8),
                IconTile(
                  icon: AppIcons.folder,
                  label: tr('choose_sound'),
                  onTap: () => _chooseSound(isPreAlarm: isPreAlarm),
                ),
              ],
            ),
          );
        },
      );
}
