import 'dart:io';

import 'package:fajr_app/l10n/strings.dart';
import 'package:fajr_app/services/compass_service.dart';
import 'package:fajr_app/services/storage_service.dart';
import 'package:fajr_app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tests use blank boxes for letters unless the real fonts are loaded.
Future<void> loadFonts() async {
  const files = {
    'Tajawal': ['Regular', 'Medium', 'Bold', 'ExtraBold'],
    'Vazirmatn': ['Regular', 'Medium', 'Bold', 'ExtraBold'],
    'ReemKufi': ['SemiBold'],
  };
  for (final entry in files.entries) {
    final loader = FontLoader(entry.key);
    for (final weight in entry.value) {
      final bytes =
          File('assets/fonts/${entry.key}-$weight.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

/// Doha, with the corrections and an event like the ones in the drawings.
Future<void> sampleData() async {
  SharedPreferences.setMockInitialValues({
    'adjust_dhuhr': 2,
    'adjust_asr': 2,
    'personal_events':
        '[{"id":"1","date":"2026-12-30","title":"اجتماع العائلة","note":"بعد صلاة المغرب"},'
            '{"id":"2","date":"2026-12-18","title":"اليوم الوطني","note":""}]',
  });
  await StorageService().init();
}

/// A compass reading in Doha, where the field is normally 44 microtesla.
CompassReading compass(double heading,
        {double strength = 44, int accuracy = 3}) =>
    CompassReading(
        heading: heading,
        strength: strength,
        expectedStrength: 44,
        accuracy: accuracy);

/// One phone screen with the app's own look around [child].
class Phone extends StatelessWidget {
  final Widget child;
  final Brightness brightness;
  final Size size;
  final double textScale;
  const Phone({
    super.key,
    required this.child,
    this.brightness = Brightness.light,
    this.size = const Size(390, 844),
    this.textScale = 1,
  });

  @override
  Widget build(BuildContext context) {
    final lang = appLang.value;
    return SizedBox.fromSize(
      size: size,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.build(brightness, lang),
        locale: Locale(lang == 'ckb' ? 'ar' : lang),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('ar'),
          Locale('en'),
          Locale('fa'),
          Locale('tr'),
        ],
        builder: (context, app) => MediaQuery(
          data: MediaQueryData(
            size: size,
            padding: const EdgeInsets.only(top: 28),
            platformBrightness: brightness,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Directionality(
            textDirection:
                isRtlLang(lang) ? TextDirection.rtl : TextDirection.ltr,
            child: app!,
          ),
        ),
        home: child,
      ),
    );
  }
}
