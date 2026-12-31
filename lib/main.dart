import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:alarm/alarm.dart' show AlarmSettings;

import 'theme/app_theme.dart';
import 'l10n/strings.dart';
import 'main_navigation.dart';
import 'services/storage_service.dart';
import 'services/alarm_service.dart';
import 'services/on_top_permission.dart';
import 'services/ring_controller.dart';
import 'services/sound_service.dart';
import 'screens/alarm_ringing_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// Channel shared with native MainActivity (volume keys + full-screen intent).
const MethodChannel _nativeChannel = MethodChannel('fajr_app/volume');

/// On Android 14+, the full-screen-alert permission is restricted and often
/// OFF. Without it, the Adhan screen won't pop up over the lock screen — only
/// a notification shows. This checks it and, if missing, asks the user to
/// enable it (opening the exact settings page).
Future<bool> _ensureFullScreenIntent() async {
  try {
    final allowed = await _nativeChannel
            .invokeMethod<bool>('isFullScreenIntentAllowed') ??
        true;
    if (allowed) return true;
    final ctx = navigatorKey.currentContext;
    if (ctx == null) return false;
    await showDialog(
      context: ctx,
      builder: (c) => AlertDialog(
        title: Text(tr('fsi_title')),
        content: Text(tr('fsi_body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(tr('later')),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(c);
              _nativeChannel.invokeMethod('openFullScreenIntentSettings');
            },
            child: Text(tr('open_settings')),
          ),
        ],
      ),
    );
  } catch (_) {}
  return false;
}

/// Explains "Appear on top" once. Later it can be found in the settings.
Future<void> _offerToAppearOnTop() async {
  try {
    final storage = StorageService();
    if (storage.onTopAsked || await canAppearOnTop()) return;
    final ctx = navigatorKey.currentContext;
    if (ctx == null || !ctx.mounted) return;
    await storage.setOnTopAsked();
    if (ctx.mounted) await askToAppearOnTop(ctx);
  } catch (_) {}
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await StorageService().init();
  } catch (_) {}

  // Decide the app language: saved choice, else the phone's language, else Arabic.
  try {
    final saved = StorageService().savedLanguage;
    if (saved != null && kSupportedLangs.contains(saved)) {
      appLang.value = saved;
    } else {
      var dev = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      if (dev == 'ku') dev = 'ckb'; // map Kurdish to Sorani
      appLang.value = kSupportedLangs.contains(dev) ? dev : 'ar';
    }
  } catch (_) {
    appLang.value = 'ar';
  }

  runApp(const FajrApp());
}

class FajrApp extends StatefulWidget {
  const FajrApp({super.key});

  @override
  State<FajrApp> createState() => _FajrAppState();
}

class _FajrAppState extends State<FajrApp> with WidgetsBindingObserver {
  final RingController _ring = RingController.instance;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    // Registered before MaterialApp registers itself, so didPopRoute below is
    // asked first.
    WidgetsBinding.instance.addObserver(this);
    _ring.listen();
    _ring.ringing.addListener(_onRinging);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ring.ringing.removeListener(_onRinging);
    super.dispose();
  }

  /// A sound being tried out must not play over a real alarm.
  void _onRinging() {
    if (_ring.isRinging) SoundService.instance.stopListening();
  }

  Future<void> _start() async {
    // First of all: if an alarm launched the app, show its screen.
    await _ring.refresh();
    try {
      await AlarmService().init();
    } catch (_) {}
    await _ring.refresh();
    _started = true;

    // While an alarm rings, do nothing else. The schedule is refreshed as soon
    // as it ends, and permissions can wait for the next normal start.
    if (_ring.isRinging) return;
    try {
      await AlarmService().rescheduleAll();
    } catch (_) {}
    if (_ring.isRinging) return;
    try {
      await AlarmService().requestPermissions();
    } catch (_) {}
    // Give system permission dialogs a moment, then check full-screen alert.
    await Future.delayed(const Duration(milliseconds: 800));
    if (_ring.isRinging) return;
    // One question at a time: the next one waits for the next start.
    if (await _ensureFullScreenIntent()) await _offerToAppearOnTop();
  }

  /// Runs each time the user comes back to the app.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _started) _onResumed();
    if (state == AppLifecycleState.paused) {
      AlarmService().applyPending();
      SoundService.instance.stopListening();
    }
  }

  Future<void> _onResumed() async {
    if (await _ring.refresh() || _ring.isRinging) return;
    try {
      await AlarmService().rescheduleAll();
    } catch (_) {}
  }

  /// The back button must not close the alarm screen.
  @override
  Future<bool> didPopRoute() async => _ring.isRinging;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: appLang,
      builder: (context, lang, _) {
        // ckb (Sorani Kurdish) isn't a Material locale; use Arabic as the RTL
        // base for Material widgets while our own strings stay Kurdish.
        final materialLocale = lang == 'ckb' ? 'ar' : lang;
        return MaterialApp(
          title: tr('app_title'),
          debugShowCheckedModeBanner: false,
          navigatorKey: navigatorKey,
          theme: AppTheme.build(Brightness.light, lang),
          darkTheme: AppTheme.build(Brightness.dark, lang),
          themeMode: ThemeMode.system,
          locale: Locale(materialLocale),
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
          builder: (context, child) => Directionality(
            textDirection:
                isRtlLang(lang) ? TextDirection.rtl : TextDirection.ltr,
            // Large letters are respected, up to what still fits the screen.
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.3,
              child: ValueListenableBuilder<AlarmSettings?>(
                valueListenable: _ring.ringing,
                child: child,
                builder: (context, alarm, app) =>
                    AnnotatedRegion<SystemUiOverlayStyle>(
                  value: _systemBars(context, isRinging: alarm != null),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      app!,
                      if (alarm != null)
                        AlarmRingingScreen(
                            key: ValueKey(alarm.id), alarm: alarm),
                    ],
                  ),
                ),
              ),
            ),
          ),
          home: const MainNavigation(),
        );
      },
    );
  }

  /// White symbols at the top, because every screen starts with purple there,
  /// and a bottom bar in the colour of the app's own menu.
  SystemUiOverlayStyle _systemBars(BuildContext context,
      {required bool isRinging}) {
    final isNight = Theme.of(context).brightness == Brightness.dark;
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor:
          isRinging ? AlarmRingingScreen.background : context.palette.card,
      systemNavigationBarIconBrightness:
          isRinging || isNight ? Brightness.light : Brightness.dark,
    );
  }
}
