import 'package:fajr_app/data/cities.dart';
import 'package:fajr_app/data/prayer_methods.dart';
import 'package:fajr_app/l10n/strings.dart';
import 'package:fajr_app/screens/city_picker_screen.dart';
import 'package:fajr_app/screens/method_screen.dart';
import 'package:fajr_app/screens/qibla_screen.dart';
import 'package:fajr_app/services/prayer_service.dart';
import 'package:fajr_app/services/storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

final StorageService _storage = StorageService();

CityEntry _city(String en) => [
      for (final country in kCountries)
        for (final city in country.cities)
          if (city.en == en) city
    ].single;

Future<void> _goTo(CityEntry city) =>
    _storage.saveLocation(city.lat, city.lng, city.ar);

List<String> _found(String query) =>
    [for (final f in findCities(query)) f.city.en];

void main() {
  setUpAll(loadFonts);
  setUp(sampleData);
  tearDown(() => appLang.value = 'ar');

  test('every city belongs to its own country', () {
    for (final country in kCountries) {
      expect(country.code, matches(RegExp(r'^[A-Z]{2}$')));
      for (final city in country.cities) {
        final near = nearestCity(city.lat, city.lng);
        expect(near.city.en, city.en);
        expect(near.country.code, country.code, reason: city.en);
      }
    }
    expect(kCountries.map((c) => c.code).toSet().length, kCountries.length);
  });

  test('searching goes through all countries', () {
    expect(_found('phuket'), ['Phuket']);
    expect(_found('بوكيت'), ['Phuket']);
    expect(_found('تايلند'), contains('Bangkok'));
    expect(_found('Thai'), contains('Krabi'));
    expect(_found('ام قرن'), ['Umm Qarn – Al Daayen']);
    expect(_found('الضعاين'), ['Umm Qarn – Al Daayen']);
    expect(_found('Um Garn'), ['Umm Qarn – Al Daayen']);
    expect(_found('daayen'), ['Umm Qarn – Al Daayen']);
    expect(_found('اسطنبول'), contains('Istanbul'));
    expect(_found('zzzz'), isEmpty);
    expect(_found('  '), isEmpty);
  });

  test('a place far from every city has no wrong name', () {
    expect(nearestCity(-50, -140).km > 1000, isTrue);
    expect(displayCity(kUnnamedPlace), tr('my_location'));
  });

  test('the method follows the country, and a choice stays in its country',
      () async {
    await _goTo(_city('Doha'));
    expect(_storage.country.code, 'QA');
    expect(_storage.method.id, 'qatar');

    await _goTo(_city('Istanbul'));
    expect(_storage.method.id, 'turkey');
    await _storage.setChosenMethodId('mwl');
    await _storage.setHanafiAsr(true);
    expect(_storage.method.id, 'mwl');

    await _goTo(_city('Phuket'));
    expect(_storage.method.id, 'mwl');
    expect(_storage.chosenMethodId, isNull);
    expect(_storage.isHanafiAsr, isFalse);

    await _goTo(_city('Doha'));
    expect(_storage.method.id, 'qatar');

    await _goTo(_city('Istanbul'));
    expect(_storage.chosenMethodId, 'mwl');
    expect(_storage.isHanafiAsr, isTrue);
    await _storage.setChosenMethodId(null);
    expect(_storage.method.id, 'turkey');

    await _goTo(_city('Karachi'));
    expect(_storage.isHanafiAsr, isTrue);
  });

  test('the corrections made before 1.4 stay in Qatar', () async {
    expect(_storage.prayerAdjustment('dhuhr'), 2);
    expect(_storage.prayerAdjustment('asr'), 2);
    await _goTo(_city('Phuket'));
    expect(_storage.prayerAdjustment('dhuhr'), 0);
    await _storage.setPrayerAdjustment('dhuhr', 5);
    await _goTo(_city('Umm Qarn – Al Daayen'));
    expect(_storage.prayerAdjustment('dhuhr'), 2);
    // Starting the app again must not bring the old values back.
    await _storage.setPrayerAdjustment('dhuhr', 0);
    await _storage.init();
    expect(_storage.prayerAdjustment('dhuhr'), 0);
    expect(_storage.prayerAdjustment('asr'), 2);
  });

  test('times agree with the published tables', () async {
    // Diyanet, JAKIM and halaltrip.com, in local time.
    const published = [
      ('Istanbul', 12, 21, 3, ['6:46', '13:07', '15:25', '17:46', '19:12']),
      ('Trabzon', 8, 27, 3, ['4:02', '12:28', '16:12', '19:12', '20:38']),
      ('Bangkok', 12, 25, 7, ['5:22', '12:18', '15:33', '17:57', '19:09']),
      ('Phuket', 12, 24, 7, ['5:21', '12:26', '15:47', '18:16', '19:27']),
      ('Johor Bahru', 12, 24, 8, ['5:48', '13:05', '16:29', '19:05', '20:20']),
    ];
    for (final (name, month, day, zone, times) in published) {
      await _goTo(_city(name));
      final prayers =
          PrayerService().prayersForDate(DateTime(2026, month, day));
      for (int i = 0; i < 5; i++) {
        final parts = times[i].split(':').map(int.parse).toList();
        final wanted =
            DateTime.utc(2026, month, day, parts[0] - zone, parts[1]);
        final apart = prayers[i].time.difference(wanted).inMinutes.abs();
        expect(apart <= 3, isTrue,
            reason: '$name ${prayers[i].key}: ${prayers[i].time.toUtc()}');
      }
    }
  });

  test('five times in order, on the right day, in every city', () async {
    final service = PrayerService();
    final dates = [
      for (final month in [2, 3, 6, 9, 12]) DateTime(2027, month, 21)
    ];
    for (final country in kCountries) {
      for (final city in country.cities) {
        await _goTo(city);
        for (final date in dates) {
          final times = [for (final p in service.prayersForDate(date)) p.time];
          for (int i = 1; i < 5; i++) {
            expect(times[i].isAfter(times[i - 1]), isTrue,
                reason: '${city.en} $date $times');
          }
          // By the sun, noon is close to 12 and Fajr is after midnight.
          final sunClock = Duration(minutes: (city.lng * 4).round());
          final noon = times[1].toUtc().add(sunClock);
          expect((noon.day, noon.hour == 11 || noon.hour == 12), (21, true),
              reason: '${city.en} $date');
          final fajr = times[0].toUtc().add(sunClock);
          expect(fajr.day, 21, reason: '${city.en} $date $fajr');
        }
      }
    }
  });

  test('every method gives times everywhere, even near the poles', () async {
    final service = PrayerService();
    const places = [
      (25.3, 51.5), (51.5, -0.1), (59.9, 10.8), (69.6, 18.9), (78.2, 15.6), //
      (-54.8, -68.3), (0.0, 0.0),
    ];
    for (final (lat, lng) in places) {
      await _storage.saveLocation(lat, lng, kUnnamedPlace);
      for (final method in kPrayerMethods) {
        await _storage.setChosenMethodId(method.id);
        for (int month = 1; month <= 12; month++) {
          final times = [
            for (final p in service.prayersForDate(DateTime(2027, month, 21)))
              p.time
          ];
          for (int i = 1; i < 5; i++) {
            expect(times[i].isBefore(times[i - 1]), isFalse,
                reason: '$lat ${method.id} month $month $times');
          }
        }
      }
    }
  });

  testWidgets('the city screen finds a city in another country',
      (tester) async {
    await tester.pumpWidget(const Phone(child: CityPickerScreen()));
    expect(find.text('الدوحة'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'بوكيت');
    await tester.pump();
    expect(find.text('تايلند'), findsOneWidget);
    expect(find.text('الدوحة'), findsNothing);
  });

  testWidgets('the method screen names the country', (tester) async {
    await tester.pumpWidget(const Phone(child: MethodScreen()));
    expect(find.text(trp('method_automatic', {'country': 'قطر'})),
        findsOneWidget);
  });

  testWidgets('gold only when close and when the compass is good',
      (tester) async {
    Future<void> show(double heading,
            {double strength = 44, int accuracy = 3}) =>
        tester.pumpWidget(Phone(
            child: Material(
                child: QiblaView(
                    reading: compass(heading,
                        strength: strength, accuracy: accuracy)))));

    const qibla = 252.6; // from Doha
    await show(qibla + 4.5);
    expect(find.text(tr('turn_left')), findsOneWidget);
    await show(qibla - 2.8);
    expect(find.text(tr('almost_qibla')), findsOneWidget);
    await show(qibla - 1);
    expect(find.text(tr('facing_qibla')), findsOneWidget);
    await show(qibla - 2.8); // keeps the gold until 3 degrees
    expect(find.text(tr('facing_qibla')), findsOneWidget);
    await show(qibla, accuracy: 1);
    expect(find.text(tr('facing_qibla')), findsNothing);
    expect(find.text(tr('qibla_unsure')), findsOneWidget);
    expect(find.text(tr('compass_uncalibrated')), findsOneWidget);
    await show(qibla, strength: 90);
    expect(find.text(tr('facing_qibla')), findsNothing);
    expect(find.text(tr('compass_disturbed')), findsOneWidget);
  });
}
