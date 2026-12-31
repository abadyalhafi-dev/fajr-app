import 'package:alarm/alarm.dart';
import 'package:fajr_app/data/cities.dart';
import 'package:fajr_app/l10n/strings.dart';
import 'package:fajr_app/screens/alarm_ringing_screen.dart';
import 'package:fajr_app/services/ring_controller.dart';
import 'package:fajr_app/widgets/drawings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

AlarmSettings _alarm(String payload) => AlarmSettings(
      id: 200001,
      dateTime: DateTime(2026, 12, 31, 4, 55),
      assetAudioPath: 'assets/sounds/adhan_madinah.m4a',
      volumeSettings: const VolumeSettings.fixed(volume: 1),
      notificationSettings: const NotificationSettings(title: 'x', body: 'x'),
      payload: payload,
    );

void main() {
  setUpAll(loadFonts);
  setUp(sampleData);
  tearDown(() => appLang.value = 'ar');

  test('every text exists in all five languages, with its blanks', () {
    final blank = RegExp(r'\{\w+\}');
    allStrings.forEach((key, texts) {
      final wanted = blank.allMatches(texts['ar']!).map((m) => m[0]).toSet();
      for (final lang in kSupportedLangs) {
        final text = texts[lang];
        expect(text, isNotNull, reason: '$key in $lang');
        expect(text!.trim(), isNotEmpty, reason: '$key in $lang');
        expect(blank.allMatches(text).map((m) => m[0]).toSet(), wanted,
            reason: '$key in $lang');
      }
    });
  });

  test('every icon can be drawn and stays inside its square', () {
    for (final icon in AppIcons.values) {
      final box = parsePath(icon.data).getBounds();
      expect(box.isEmpty && icon != AppIcons.minus, isFalse, reason: icon.name);
      expect(box.left >= 0 && box.top >= 0, isTrue, reason: icon.name);
      expect(box.right <= 24 && box.bottom <= 24, isTrue, reason: icon.name);
    }
  });

  test('clock times', () {
    expect(clockText(DateTime(2026, 1, 1, 0, 5)), '12:05');
    expect(clockText(DateTime(2026, 1, 1, 12, 0)), '12:00');
    expect(clockText(DateTime(2026, 1, 1, 16, 54)), '4:54');
    expect(dayPartShort(DateTime(2026, 1, 1, 11, 38)), 'ص');
    expect(dayPartShort(DateTime(2026, 1, 1, 12, 0)), 'م');
  });

  test('city names follow the language', () {
    expect(displayCity('الدوحة'), 'الدوحة');
    appLang.value = 'en';
    expect(displayCity('الدوحة'), 'Doha');
    expect(displayCity('مكان غير معروف'), 'مكان غير معروف');
  });

  testWidgets('the alarm screen says when a call holds the sound',
      (tester) async {
    await tester.pumpWidget(
        Phone(child: AlarmRingingScreen(alarm: _alarm('main:fajr'))));
    expect(find.text(tr('better_than_sleep')), findsOneWidget);
    RingController.instance.quietForCall.value = true;
    addTearDown(() => RingController.instance.quietForCall.value = false);
    await tester.pump();
    expect(find.text(tr('quiet_for_call')), findsOneWidget);
    expect(find.text(tr('stop')), findsOneWidget);
  });

  // The one screen that must always work.
  for (final lang in kSupportedLangs) {
    for (final payload in ['main:fajr', 'pre:fajr', 'main:isha', '']) {
      testWidgets('alarm screen in $lang for "$payload"', (tester) async {
        appLang.value = lang;
        // A small phone with large letters is the hardest case.
        for (final size in const [Size(390, 844), Size(320, 560)]) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          await tester.pumpWidget(Phone(
            size: size,
            textScale: 1.3,
            child: AlarmRingingScreen(alarm: _alarm(payload)),
          ));
          await tester.pump();
          expect(tester.takeException(), isNull);
          final button = find.byType(FilledButton);
          expect(button, findsOneWidget);
          expect(find.text(tr('stop')), findsOneWidget);
          final box = tester.getRect(button);
          expect(box.bottom <= size.height, isTrue);
          expect(box.height >= 60, isTrue);
        }
        addTearDown(tester.view.reset);
      });
    }
  }
}
