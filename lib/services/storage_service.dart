import 'package:shared_preferences/shared_preferences.dart';

import '../data/cities.dart';
import '../data/prayer_methods.dart';
import '../models/personal_event.dart';
import 'alarm_plan.dart';

/// Central key/value storage wrapper around SharedPreferences.
class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _country = null;
    await _moveAdjustments();
  }

  /// Up to 1.3 the corrections had no country. They were made for the place the
  /// app was set to, so they become that country's.
  Future<void> _moveAdjustments() async {
    const done = 'adjust_by_country';
    if (_prefs.getBool(done) ?? false) return;
    for (final key in _iqamaDefaults.keys) {
      final old = _prefs.getInt('$_prefixAdjust$key');
      if (old != null && old != 0) await setPrayerAdjustment(key, old);
    }
    await _prefs.setBool(done, true);
  }

  // ---------------- Location ----------------
  static const _kLat = 'loc_lat';
  static const _kLng = 'loc_lng';
  static const _kCity = 'loc_city';

  bool get hasLocation =>
      _prefs.containsKey(_kLat) && _prefs.containsKey(_kLng);

  double get latitude => _prefs.getDouble(_kLat) ?? 25.2854; // Doha default
  double get longitude => _prefs.getDouble(_kLng) ?? 51.5310; // Doha default
  String get cityName => _prefs.getString(_kCity) ?? 'الدوحة';

  Future<void> saveLocation(double lat, double lng, String city) async {
    await _prefs.setDouble(_kLat, lat);
    await _prefs.setDouble(_kLng, lng);
    await _prefs.setString(_kCity, city);
    _country = null;
  }

  CountryEntry? _country;

  /// The country the saved position is in.
  CountryEntry get country =>
      _country ??= nearestCity(latitude, longitude).country;

  /// The saved place's name in the app's language. Two countries can have a city
  /// of the same Arabic name, so the position decides.
  String get placeLabel {
    final near = nearestCity(latitude, longitude).city;
    return near.ar == cityName ? near.label : displayCity(cityName);
  }

  // ---------------- Calculation method ----------------
  // Kept per country: a choice made for one country must not give wrong times
  // in another.

  /// The method the user chose for this country, or null for automatic.
  String? get chosenMethodId => _prefs.getString('method_${country.code}');

  Future<void> setChosenMethodId(String? id) => id == null
      ? _prefs.remove('method_${country.code}')
      : _prefs.setString('method_${country.code}', id);

  PrayerMethod get method =>
      methodById(chosenMethodId ?? methodIdForCountry(country.code));

  /// True = Asr by the Hanafi school.
  bool get isHanafiAsr =>
      _prefs.getBool('hanafi_${country.code}') ?? isHanafiCountry(country.code);

  Future<void> setHanafiAsr(bool value) =>
      _prefs.setBool('hanafi_${country.code}', value);

  /// Whether "Appear on top" was already explained when the app started.
  static const _kOnTopAsked = 'on_top_asked';
  bool get onTopAsked => _prefs.getBool(_kOnTopAsked) ?? false;
  Future<void> setOnTopAsked() => _prefs.setBool(_kOnTopAsked, true);

  // ---------------- Sounds ----------------
  // New names on purpose. Older versions saved a choice that was never used,
  // and an old forgotten choice must not suddenly replace the adhan.
  static String _soundKey(bool isPreAlarm, String part) =>
      'sound_v2_${isPreAlarm ? 'pre' : 'fajr'}_$part';

  /// The chosen sound file, or null for the sound that comes with the app.
  String? customSoundPath({required bool isPreAlarm}) =>
      _prefs.getString(_soundKey(isPreAlarm, 'path'));

  /// The file's name as it was on the phone, for showing in the settings.
  String? customSoundName({required bool isPreAlarm}) =>
      _prefs.getString(_soundKey(isPreAlarm, 'name'));

  Future<void> setCustomSound(
      {required bool isPreAlarm,
      required String path,
      required String name}) async {
    await _prefs.setString(_soundKey(isPreAlarm, 'name'), name);
    await _prefs.setString(_soundKey(isPreAlarm, 'path'), path);
  }

  Future<void> clearCustomSound({required bool isPreAlarm}) async {
    await _prefs.remove(_soundKey(isPreAlarm, 'path'));
    await _prefs.remove(_soundKey(isPreAlarm, 'name'));
  }

  // ---------------- Prayer alarm toggles ----------------
  // Fajr is always on. Others default OFF.
  static const _prefixEnabled = 'alarm_enabled_';

  bool isPrayerAlarmEnabled(String prayerKey) {
    // Fajr defaults ON but can be turned off; others default OFF.
    final defaultValue = prayerKey == 'fajr';
    return _prefs.getBool('$_prefixEnabled$prayerKey') ?? defaultValue;
  }

  Future<void> setPrayerAlarmEnabled(String prayerKey, bool value) =>
      _prefs.setBool('$_prefixEnabled$prayerKey', value);

  // Vibration on alarm — default ON
  static const _kVibration = 'vibration_enabled';
  bool get vibrationEnabled => _prefs.getBool(_kVibration) ?? true;
  Future<void> setVibrationEnabled(bool value) =>
      _prefs.setBool(_kVibration, value);

  // Alarm volume, 1.0 = the phone's loudest. Never below the safe minimum.
  static const _kAlarmVolume = 'alarm_volume';
  double get alarmVolume => (_prefs.getDouble(_kAlarmVolume) ?? 1.0)
      .clamp(kMinAlarmVolume, 1.0)
      .toDouble();
  Future<void> setAlarmVolume(double value) => _prefs.setDouble(
      _kAlarmVolume, value.clamp(kMinAlarmVolume, 1.0).toDouble());

  // App language code (ar, en, fa, tr, ckb). null = not yet chosen.
  static const _kLang = 'app_language';
  String? get savedLanguage => _prefs.getString(_kLang);
  Future<void> setLanguage(String code) => _prefs.setString(_kLang, code);

  // Fajr pre-alarm (15 min before) toggle — default ON
  static const _kPreAlarmEnabled = 'pre_alarm_enabled';
  bool get preAlarmEnabled => _prefs.getBool(_kPreAlarmEnabled) ?? true;
  Future<void> setPreAlarmEnabled(bool value) =>
      _prefs.setBool(_kPreAlarmEnabled, value);

  // Minutes before Fajr for the pre-alarm (default 15)
  static const _kPreAlarmMinutes = 'pre_alarm_minutes';
  int get preAlarmMinutes => _prefs.getInt(_kPreAlarmMinutes) ?? 15;
  Future<void> setPreAlarmMinutes(int value) =>
      _prefs.setInt(_kPreAlarmMinutes, value);

  // ---------------- Manual time adjustments (minutes) ----------------
  // Also per country.
  static const _prefixAdjust = 'adjust_';
  String _adjustKey(String prayerKey) =>
      '$_prefixAdjust${country.code}_$prayerKey';
  int prayerAdjustment(String prayerKey) =>
      _prefs.getInt(_adjustKey(prayerKey)) ?? 0;
  Future<void> setPrayerAdjustment(String prayerKey, int minutes) =>
      _prefs.setInt(_adjustKey(prayerKey), minutes);

  // ---------------- Iqama offsets (minutes after Adhan) ----------------
  static const _prefixIqama = 'iqama_';
  static const Map<String, int> _iqamaDefaults = {
    'fajr': 25,
    'dhuhr': 20,
    'asr': 25,
    'maghrib': 10,
    'isha': 20,
  };

  int iqamaOffset(String prayerKey) =>
      _prefs.getInt('$_prefixIqama$prayerKey') ??
      (_iqamaDefaults[prayerKey] ?? 15);

  Future<void> setIqamaOffset(String prayerKey, int minutes) =>
      _prefs.setInt('$_prefixIqama$prayerKey', minutes);

  // ---------------- Personal events ----------------
  static const _kEvents = 'personal_events';

  List<PersonalEvent> getEvents() {
    final raw = _prefs.getString(_kEvents);
    if (raw == null || raw.isEmpty) return [];
    try {
      return PersonalEvent.decodeList(raw);
    } catch (_) {
      return [];
    }
  }

  Future<void> saveEvents(List<PersonalEvent> events) =>
      _prefs.setString(_kEvents, PersonalEvent.encodeList(events));
}
