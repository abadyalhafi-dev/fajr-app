import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../l10n/strings.dart';
import '../services/alarm_service.dart';
import '../services/location_service.dart';
import '../services/on_top_permission.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/drawings.dart';
import '../widgets/ui.dart';
import 'city_picker_screen.dart';
import 'method_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final LocationService _location = LocationService();
  final StorageService _storage = StorageService();
  final AlarmService _alarm = AlarmService();
  bool _findingLocation = false;

  static const List<String> _prayerKeys = [
    'fajr',
    'dhuhr',
    'asr',
    'maghrib',
    'isha',
  ];

  Future<void> _findLocation() async {
    setState(() => _findingLocation = true);
    LocationResult result;
    try {
      result = await _location.fetchAndSave();
      if (result.success) _alarm.applySoon();
    } catch (e) {
      result = LocationResult(false, '${tr('error_prefix')}$e');
    }
    if (!mounted) return;
    setState(() => _findingLocation = false);
    showMessage(context, result.message, isError: !result.success);
  }

  Future<void> _chooseCity() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const CityPickerScreen()),
    );
    if (mounted) setState(() {});
  }

  Future<void> _chooseMethod() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const MethodScreen()),
    );
    if (mounted) setState(() {});
  }

  String _methodText() {
    final name = _storage.method.name;
    return _storage.chosenMethodId == null
        ? '${tr('auto_short')}: $name'
        : name;
  }

  /// True when the chosen place is several time zones away from the phone's
  /// clock, for example when looking up a city before a trip.
  bool get _isFarFromPhoneClock {
    final sunHours = _storage.longitude / 15;
    final clockHours = DateTime.now().timeZoneOffset.inMinutes / 60;
    final apart = (sunHours - clockHours).abs();
    return apart > 2.6 && apart < 21.4;
  }

  Future<void> _checkPermissions() async {
    try {
      await _alarm.requestPermissions();
      if (!await canAppearOnTop()) {
        if (mounted) await askToAppearOnTop(context);
      } else if (await _alarm.hasAllPermissions()) {
        if (mounted) showMessage(context, tr('permissions_ok'));
      } else {
        // Android stops asking after a refusal; only its own page helps then.
        await openAppSettings();
      }
    } catch (e) {
      if (mounted) {
        showMessage(context, '${tr('error_prefix')}$e', isError: true);
      }
    }
  }

  void _setLanguage(String code) {
    _storage.setLanguage(code);
    appLang.value = code; // rebuilds the whole app
    _alarm.applySoon(); // the alarm notifications are translated too
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      body: Column(
        children: [
          TopBlock(child: ScreenTitle(tr('settings_title'))),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              children: [
                _languageCard(p),
                const SizedBox(height: 14),
                _locationCard(p),
                const SizedBox(height: 14),
                _minutesCard(p),
                const SizedBox(height: 14),
                AppCard(
                  child: Column(
                    children: [
                      SettingRow(
                        leading: AppIcon(AppIcons.calculator,
                            size: 26, color: p.line),
                        title: tr('calc_method'),
                        subtitle: _methodText(),
                        trailing: AppIcon(AppIcons.forward,
                            size: 20, color: p.muted),
                        onTap: _chooseMethod,
                      ),
                      SettingRow(
                        leading:
                            AppIcon(AppIcons.shield, size: 26, color: p.line),
                        title: tr('alarm_permissions'),
                        subtitle: tr('permissions_desc'),
                        divider: true,
                        trailing: AppIcon(AppIcons.forward,
                            size: 20, color: p.muted),
                        onTap: _checkPermissions,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    StarIcon(size: 14, fill: p.amber),
                    const SizedBox(width: 10),
                    Text(tr('app_version'),
                        style: TextStyle(fontSize: 14, color: p.muted)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _languageCard(Palette p) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SettingRow(
              leading: AppIcon(AppIcons.globe, color: p.line),
              title: tr('language'),
              bold: true,
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final code in kSupportedLangs)
                  _LanguageChip(
                    code: code,
                    selected: appLang.value == code,
                    onTap: () => _setLanguage(code),
                  ),
              ],
            ),
            const SizedBox(height: 10),
          ],
        ),
      );

  Widget _locationCard(Palette p) => AppCard(
        child: Column(
          children: [
            SettingRow(
              leading: AppIcon(AppIcons.pin, size: 26, color: p.line),
              title: _storage.placeLabel,
              subtitle: '${_storage.latitude.toStringAsFixed(4)}  •  '
                  '${_storage.longitude.toStringAsFixed(4)}',
              bold: true,
            ),
            if (_isFarFromPhoneClock)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    AppIcon(AppIcons.clock, size: 22, color: p.line),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(tr('phone_clock_note'),
                          style: TextStyle(
                              fontSize: 14, height: 1.4, color: p.muted)),
                    ),
                  ],
                ),
              ),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: PillButton(
                      text: tr('auto_short'),
                      icon: AppIcons.gps,
                      filled: true,
                      busy: _findingLocation,
                      onTap: _findLocation,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PillButton(
                        text: tr('choose_city'), onTap: _chooseCity),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      );

  /// Corrections of the prayer times and the minutes until each iqama.
  Widget _minutesCard(Palette p) {
    Widget heading(String text) => SizedBox(
          width: 116,
          child: Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, height: 1.25, color: p.muted)),
        );

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(tr('in_minutes'),
                    style: TextStyle(
                        fontSize: 17,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                        color: p.brand)),
              ),
              heading(tr('adjust_short')),
              const SizedBox(width: 10),
              heading(tr('iqama_short')),
            ],
          ),
          for (final key in _prayerKeys)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(tr('prayer_$key'),
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                color: p.text)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  NumberStepper(
                    value: _storage.prayerAdjustment(key),
                    min: -60,
                    max: 60,
                    signed: true,
                    label: '${tr('prayer_$key')}, ${tr('adjust_short')}',
                    onChanged: (v) {
                      _storage.setPrayerAdjustment(key, v);
                      setState(() {});
                      _alarm.applySoon();
                    },
                  ),
                  const SizedBox(width: 10),
                  NumberStepper(
                    value: _storage.iqamaOffset(key),
                    min: 0,
                    max: 90,
                    label: '${tr('prayer_$key')}, ${tr('iqama_short')}',
                    onChanged: (v) {
                      _storage.setIqamaOffset(key, v);
                      setState(() {});
                    },
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _LanguageChip extends StatelessWidget {
  final String code;
  final bool selected;
  final VoidCallback onTap;
  const _LanguageChip(
      {required this.code, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? p.brand : Colors.transparent,
        shape: StadiumBorder(
          side: selected
              ? BorderSide.none
              : BorderSide(color: p.edge, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(kLangNames[code] ?? code,
                    style: TextStyle(
                        // Each name in a font that has its letters.
                        fontFamily: AppTheme.bodyFont(code),
                        fontSize: 16,
                        height: 1.35,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? p.onBrand : p.text)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
