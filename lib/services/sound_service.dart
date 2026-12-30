import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'alarm_service.dart';
import 'storage_service.dart';

enum PickResult { changed, cancelled, notUsable }

/// Choosing and trying out the Fajr sounds.
class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  final StorageService _storage = StorageService();

  static const Duration _shortest = Duration(seconds: 10);
  static const Duration _longest = Duration(minutes: 10);

  // Played as an alarm, so it is heard at the phone's alarm volume even when
  // the media volume is off.
  static final AudioContext _asAlarm = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.alarm,
      audioFocus: AndroidAudioFocus.gainTransient,
    ),
  );

  /// Which sound is being tried out: true = pre-alarm, false = adhan,
  /// null = none.
  final ValueNotifier<bool?> playing = ValueNotifier<bool?>(null);

  AudioPlayer? _player;

  Future<void> listen({required bool isPreAlarm}) async {
    await stopListening();
    final player = AudioPlayer();
    _player = player;
    playing.value = isPreAlarm;
    player.onPlayerComplete.listen((_) {
      if (_player == player) stopListening();
    }, onError: (Object _) {});
    try {
      final chosen = _storage.customSoundPath(isPreAlarm: isPreAlarm);
      final Source source;
      if (chosen != null && File(chosen).existsSync()) {
        source = DeviceFileSource(chosen);
      } else {
        final asset =
            isPreAlarm ? AlarmService.preSound : AlarmService.mainSound;
        source = AssetSource(asset.replaceFirst('assets/', ''));
      }
      await player.play(source, volume: _storage.alarmVolume, ctx: _asAlarm);
      // Stopped while it was still loading.
      if (_player != player) await player.dispose();
    } catch (_) {
      if (_player == player) await stopListening();
    }
  }

  Future<void> stopListening() async {
    final player = _player;
    _player = null;
    playing.value = null;
    if (player == null) return;
    try {
      await player.dispose();
    } catch (_) {}
  }

  /// Lets the user choose a file, checks that it plays, and copies it into the
  /// app so it stays even if the original is deleted.
  Future<PickResult> pick({required bool isPreAlarm}) async {
    await stopListening();
    final picked = await FilePicker.platform.pickFiles(type: FileType.audio);
    final file = picked?.files.single;
    final source = file?.path;
    if (file == null || source == null) return PickResult.cancelled;

    if (!await _isUsable(source)) return PickResult.notUsable;

    final dir = await getApplicationDocumentsDirectory();
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final kind = isPreAlarm ? 'pre' : 'fajr';
    final extension = file.extension ?? 'mp3';
    final copy =
        await File(source).copy('${dir.path}/sound_${kind}_$stamp.$extension');

    final previous = _storage.customSoundPath(isPreAlarm: isPreAlarm);
    await _storage.setCustomSound(
        isPreAlarm: isPreAlarm, path: copy.path, name: file.name);
    await _applyThenDelete(previous);
    return PickResult.changed;
  }

  Future<void> useOriginal({required bool isPreAlarm}) async {
    await stopListening();
    final previous = _storage.customSoundPath(isPreAlarm: isPreAlarm);
    await _storage.clearCustomSound(isPreAlarm: isPreAlarm);
    await _applyThenDelete(previous);
  }

  /// The old file is deleted only when every alarm uses the new sound. An alarm
  /// that still points to a deleted file would be silent.
  Future<void> _applyThenDelete(String? previous) async {
    final failed = await AlarmService().rescheduleAll();
    if (previous == null || failed > 0) return;
    try {
      await File(previous).delete();
    } catch (_) {}
  }

  Future<bool> _isUsable(String path) async {
    final player = AudioPlayer();
    try {
      await player
          .setSource(DeviceFileSource(path))
          .timeout(const Duration(seconds: 15));
      final length = await player.getDuration();
      return length != null && length >= _shortest && length <= _longest;
    } catch (_) {
      return false;
    } finally {
      try {
        await player.dispose();
      } catch (_) {}
    }
  }
}
