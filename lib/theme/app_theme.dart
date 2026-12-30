import 'package:flutter/material.dart';

/// All colours of the app, once for day and once for night. Screens read them
/// with `context.palette`, so they follow the phone's dark mode by themselves.
class Palette {
  final Color background; // behind everything
  final Color text;
  final Color muted; // secondary text
  final Color brand; // buttons and card titles
  final Color strong; // text on [soft]
  final Color line; // icons and outlines
  final Color soft; // tinted fields
  final Color past; // prayers that have passed
  final Color amber; // the star
  final Color card;
  final Color edge; // card borders and dividers
  final Color onBrand; // text on [brand]
  final Color top; // the patterned block at the top of each screen
  final Color switchOn;
  final Color selectedDay;
  final Color onSelectedDay;
  final Color error;

  const Palette({
    required this.background,
    required this.text,
    required this.muted,
    required this.brand,
    required this.strong,
    required this.line,
    required this.soft,
    required this.past,
    required this.amber,
    required this.card,
    required this.edge,
    required this.onBrand,
    required this.top,
    required this.switchOn,
    required this.selectedDay,
    required this.onSelectedDay,
    required this.error,
  });

  static const Palette day = Palette(
    background: Color(0xFFFBF6F2),
    text: Color(0xFF2E2842),
    muted: Color(0xFF655E7D),
    brand: Color(0xFF5B47A3),
    strong: Color(0xFF43327F),
    line: Color(0xFF7B61C9),
    soft: Color(0xFFE9E2F8),
    past: Color(0xFFC9BFE6),
    amber: Color(0xFFEEA23C),
    card: Color(0xFFFFFFFF),
    edge: Color(0xFFE9E2F0),
    onBrand: Color(0xFFFFFFFF),
    top: Color(0xFF5B47A3),
    switchOn: Color(0xFF7B61C9),
    selectedDay: Color(0xFF5B47A3),
    onSelectedDay: Color(0xFFFFFFFF),
    error: Color(0xFFB3261E),
  );

  static const Palette night = Palette(
    background: Color(0xFF17132A),
    text: Color(0xFFF1ECF9),
    muted: Color(0xFFB4AACB),
    brand: Color(0xFFC4B3F5),
    strong: Color(0xFFE4DAFF),
    line: Color(0xFF9C86E3),
    soft: Color(0xFF33295A),
    past: Color(0xFF574B82),
    amber: Color(0xFFF2B45A),
    card: Color(0xFF211B3A),
    edge: Color(0xFF332B52),
    onBrand: Color(0xFF241B4B),
    top: Color(0xFF241B4B),
    switchOn: Color(0xFF7B61C9),
    selectedDay: Color(0xFFF2B45A),
    onSelectedDay: Color(0xFF241B4B),
    error: Color(0xFFFFB4AB),
  );

  // On the purple block these are the same day and night.
  static const Color onTop = Color(0xFFFFFFFF);
  static const Color onTopMuted = Color(0xFFE3DAF8);
  static const Color topAmber = Color(0xFFF2B45A);
}

extension PaletteContext on BuildContext {
  Palette get palette => Theme.of(this).brightness == Brightness.dark
      ? Palette.night
      : Palette.day;
}

class AppTheme {
  /// Decorative font for screen titles and prayer names.
  static const String headingFont = 'ReemKufi';

  /// Tajawal has no Persian, Kurdish or Turkish letters, so those languages
  /// use Vazirmatn.
  static String bodyFont(String lang) =>
      lang == 'ar' || lang == 'en' ? 'Tajawal' : 'Vazirmatn';

  static ThemeData build(Brightness brightness, String lang) {
    final p = brightness == Brightness.dark ? Palette.night : Palette.day;
    final font = bodyFont(lang);
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: font,
      scaffoldBackgroundColor: p.background,
      colorScheme:
          ColorScheme.fromSeed(seedColor: p.brand, brightness: brightness)
              .copyWith(
        primary: p.brand,
        onPrimary: p.onBrand,
        secondary: p.amber,
        surface: p.card,
        onSurface: p.text,
        onSurfaceVariant: p.muted,
        outline: p.line,
        error: p.error,
      ),
      dividerColor: p.edge,
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        titleTextStyle: TextStyle(
            fontFamily: font,
            color: p.text,
            fontSize: 20,
            fontWeight: FontWeight.w800),
        contentTextStyle: TextStyle(
            fontFamily: font, color: p.text, fontSize: 16, height: 1.6),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
