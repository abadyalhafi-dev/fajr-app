import 'package:alarm/alarm.dart';
import 'package:fajr_app/l10n/strings.dart';
import 'package:fajr_app/main_navigation.dart';
import 'package:fajr_app/screens/alarm_ringing_screen.dart';
import 'package:fajr_app/screens/alarm_settings_screen.dart';
import 'package:fajr_app/screens/calendar_screen.dart';
import 'package:fajr_app/screens/city_picker_screen.dart';
import 'package:fajr_app/screens/home_screen.dart';
import 'package:fajr_app/screens/method_screen.dart';
import 'package:fajr_app/screens/qibla_screen.dart';
import 'package:fajr_app/screens/settings_screen.dart';
import 'package:fajr_app/services/alarm_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// Draws every screen side by side into test/screens/, to look at before a
/// version goes to a phone. Run it with TZ=Asia/Qatar.

DateTime Function() _at(int hour, int minute, [int second = 20]) =>
    () => DateTime(2026, 12, 30, hour, minute, second);

Widget _tab(int index, Widget screen) => Scaffold(
      body: screen,
      bottomNavigationBar: AppNavigationBar(index: index, onTap: (_) {}),
    );

AlarmSettings _alarm(String payload) => AlarmSettings(
      id: 200001,
      dateTime: DateTime(2026, 12, 31, 4, payload.startsWith('pre') ? 40 : 55),
      assetAudioPath: 'assets/sounds/adhan_madinah.m4a',
      volumeSettings: const VolumeSettings.fixed(volume: 1),
      notificationSettings: const NotificationSettings(title: 'x', body: 'x'),
      payload: payload,
    );

List<Widget> _mainScreens() => [
      _tab(0, HomeScreen(clock: _at(13, 23))),
      _tab(1, CalendarScreen(clock: _at(13, 23))),
      _tab(2, AlarmSettingsScreen(clock: _at(13, 23))),
      _tab(3, const SettingsScreen()),
      Material(child: QiblaView(reading: compass(210))),
      AlarmRingingScreen(alarm: _alarm('main:fajr')),
    ];

List<Widget> _otherMoments() => [
      _tab(0, HomeScreen(clock: _at(3, 10))), // before Fajr
      _tab(0, HomeScreen(clock: _at(14, 41))), // between Asr and its iqama
      _tab(0, HomeScreen(clock: _at(21, 30))), // after Isha
      Material(child: QiblaView(reading: compass(252))),
      AlarmRingingScreen(alarm: _alarm('pre:fajr')),
      const CityPickerScreen(),
    ];

List<Widget> _newIn14() => [
      Material(child: QiblaView(reading: compass(210, accuracy: 0))),
      Material(child: QiblaView(reading: compass(252, strength: 96))),
      MethodScreen(clock: _at(13, 23)),
      const CityPickerScreen(),
    ];

Future<void> _draw(
  WidgetTester tester,
  String name,
  List<Widget> screens, {
  String lang = 'ar',
  Brightness brightness = Brightness.light,
  Size size = const Size(390, 844),
  double textScale = 1,
}) async {
  appLang.value = lang;
  const gap = 16.0;
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(
      gap + screens.length * (size.width + gap), size.height + gap * 2);
  addTearDown(tester.view.reset);
  addTearDown(() => appLang.value = 'ar');

  await tester.pumpWidget(Directionality(
    textDirection: TextDirection.ltr,
    child: ColoredBox(
      color: const Color(0xFF8A8A8A),
      child: Padding(
        padding: const EdgeInsets.all(gap),
        child: Row(
          children: [
            for (int i = 0; i < screens.length; i++) ...[
              if (i > 0) const SizedBox(width: gap),
              Phone(
                key: ValueKey(i),
                brightness: brightness,
                size: size,
                textScale: textScale,
                child: screens[i],
              ),
            ],
          ],
        ),
      ),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 300));
  await expectLater(
      find.byType(ColoredBox).first, matchesGoldenFile('screens/$name.png'));
  await tester.pumpWidget(const SizedBox()); // stops the clocks
}

void main() {
  setUpAll(loadFonts);
  setUp(() async {
    await sampleData();
    AlarmService().fajrSetUntil.value = DateTime(2027, 1, 28, 4, 57);
  });

  testWidgets('day', (t) => _draw(t, '1_day', _mainScreens()));
  testWidgets('night',
      (t) => _draw(t, '2_night', _mainScreens(), brightness: Brightness.dark));
  testWidgets(
      'other moments',
      (t) => _draw(t, '3_moments', _otherMoments(),
          brightness: Brightness.dark));
  // The whole of the two long pages.
  testWidgets(
      'long pages',
      (t) => _draw(
          t,
          '4_long',
          [
            _tab(1, CalendarScreen(clock: _at(13, 23))),
            _tab(2, AlarmSettingsScreen(clock: _at(13, 23))),
            _tab(3, const SettingsScreen()),
          ],
          size: const Size(390, 1300)));
  testWidgets('new in 1.4', (t) => _draw(t, '6_new', _newIn14()));
  // A small phone with large letters, in every language.
  for (final lang in kSupportedLangs) {
    testWidgets(
        'new in 1.4, small phone in $lang',
        (t) => _draw(t, '7_new_small_$lang', _newIn14(),
            lang: lang, size: const Size(360, 680), textScale: 1.3));
    testWidgets(
        'small phone in $lang',
        (t) => _draw(t, '5_small_$lang', _mainScreens(),
            lang: lang, size: const Size(360, 680), textScale: 1.3));
  }
}
