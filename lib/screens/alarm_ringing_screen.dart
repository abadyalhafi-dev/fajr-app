import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../services/alarm_service.dart';
import '../services/ring_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/mosque_logo.dart';

/// Full-screen UI shown while an alarm rings. The `alarm` package plays the
/// sound; this screen shows the message and a stop button. It is placed over
/// the whole app by main.dart for as long as [RingController] reports an alarm.
class AlarmRingingScreen extends StatelessWidget {
  final AlarmSettings alarm;
  const AlarmRingingScreen({super.key, required this.alarm});

  @override
  Widget build(BuildContext context) {
    final payload = alarm.payload ?? '';
    final isMain = !payload.startsWith(AlarmService.payloadPre);
    final key = payload.contains(':') ? payload.split(':').last : 'fajr';
    final prayerName = tr('prayer_$key');

    return Scaffold(
      backgroundColor: AppTheme.alarmBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const SizedBox(height: 20),
              Column(
                children: [
                  const MosqueLogo(size: 140),
                  const SizedBox(height: 28),
                  Text(
                    isMain ? 'حان وقت $prayerName' : 'اقترب وقت $prayerName',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppTheme.alarmAccent,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isMain ? 'الصلاة خير من النوم' : 'استعد للصلاة',
                    style: const TextStyle(
                        color: AppTheme.alarmText, fontSize: 18),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'اضغط زر الصوت أو إيقاف لإيقاف المنبه',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.alarmMuted, fontSize: 13),
                  ),
                ],
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.alarmAccent,
                    foregroundColor: AppTheme.alarmBg,
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: RingController.instance.stopRinging,
                  child: const Text('إيقاف',
                      style: TextStyle(
                          fontSize: 22, fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
