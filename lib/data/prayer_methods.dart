import 'package:adhan/adhan.dart';

import '../l10n/strings.dart';

/// One way of calculating the prayer times.
///
/// The angles say how far the sun is below the horizon at Fajr and Isha. They
/// and the added minutes come from the published lists of api.aladhan.com and
/// prayers-call. Malaysia uses 18 degrees for Fajr, checked against JAKIM's
/// times for December 2026; older lists still say 20.
class PrayerMethod {
  final String id;
  final Map<String, String> names;
  final double fajrAngle;
  final double? ishaAngle; // null: Isha is a fixed time after Maghrib
  final int ishaMinutes;
  final double? maghribAngle;

  // Minutes the authority adds as a margin.
  final int addDhuhr;
  final int addAsr;
  final int addMaghrib;

  /// Isha is 120 minutes after Maghrib in Ramadan instead of 90.
  final bool laterIshaInRamadan;

  /// Follows the seasons instead of fixed angles.
  final bool isMoonsighting;

  const PrayerMethod(
    this.id,
    this.names, {
    required this.fajrAngle,
    this.ishaAngle,
    this.ishaMinutes = 0,
    this.maghribAngle,
    this.addDhuhr = 0,
    this.addAsr = 0,
    this.addMaghrib = 0,
    this.laterIshaInRamadan = false,
    this.isMoonsighting = false,
  });

  String get name => names[appLang.value] ?? names['ar']!;

  /// "Fajr 18° • Isha 90 minutes after Maghrib"
  String get description {
    if (isMoonsighting) return tr('method_seasonal');
    final fajr = trp('method_fajr', {'a': _degrees(fajrAngle)});
    final isha = ishaAngle == null
        ? trp('method_isha_minutes', {'n': '$ishaMinutes'})
        : trp('method_isha', {'a': _degrees(ishaAngle!)});
    return '$fajr  •  $isha';
  }

  static String _degrees(double a) =>
      '${a == a.roundToDouble() ? a.round() : a}°';

  CalculationParameters parameters({
    required bool isHanafi,
    required bool isRamadan,
    required double latitude,
  }) {
    final CalculationParameters p;
    if (isMoonsighting) {
      p = CalculationMethod.moon_sighting_committee.getParameters();
    } else {
      p = CalculationParameters(
        fajrAngle: fajrAngle,
        ishaAngle: ishaAngle,
        ishaInterval: ishaAngle != null
            ? 0
            : (laterIshaInRamadan && isRamadan ? 120 : ishaMinutes),
        maghribAngle: maghribAngle,
        methodAdjustments: PrayerAdjustments(
            dhuhr: addDhuhr, asr: addAsr, maghrib: addMaghrib),
      );
    }
    p.madhab = isHanafi ? Madhab.hanafi : Madhab.shafi;
    // Far from the equator the summer sky never gets fully dark. There Fajr and
    // Isha stay within the last and first seventh of the night.
    p.highLatitudeRule = latitude.abs() > 48
        ? HighLatitudeRule.seventh_of_the_night
        : HighLatitudeRule.middle_of_the_night;
    return p;
  }
}

const String _fallbackMethod = 'mwl';

/// The method for a country when the user has not chosen one.
String methodIdForCountry(String code) =>
    _countryMethods[code] ?? _fallbackMethod;

/// Whether Asr starts later (Hanafi) in a country when the user has not chosen.
bool isHanafiCountry(String code) => _hanafiCountries.contains(code);

PrayerMethod methodById(String id) =>
    kPrayerMethods.firstWhere((m) => m.id == id,
        orElse: () =>
            kPrayerMethods.firstWhere((m) => m.id == _fallbackMethod));

const Set<String> _hanafiCountries = {'PK', 'IN', 'BD', 'AF', 'KZ', 'UZ'};

const Map<String, String> _countryMethods = {
  'QA': 'qatar', 'BH': 'qatar', 'SA': 'makkah', 'AE': 'emirates', //
  'KW': 'kuwait', 'OM': 'oman', 'IQ': 'iraq', 'SY': 'syria', 'JO': 'jordan',
  'LB': 'egypt', 'EG': 'egypt', 'PS': 'equal18', 'LY': 'equal18',
  'SD': 'equal18', 'TN': 'tunisia', 'DZ': 'algeria', 'MA': 'morocco',
  'TR': 'turkey', 'IR': 'tehran', 'PK': 'karachi', 'IN': 'karachi',
  'BD': 'karachi', 'AF': 'karachi', 'LK': 'karachi', 'ID': 'southeast',
  'SG': 'southeast', 'BN': 'southeast', 'MY': 'malaysia', 'FR': 'france',
  'RU': 'russia', 'US': 'isna', 'CA': 'isna',
  // Everywhere else: Muslim World League.
};

const List<PrayerMethod> kPrayerMethods = [
  PrayerMethod('qatar', {
    'ar': 'قطر', 'en': 'Qatar', 'fa': 'قطر', 'tr': 'Katar', 'ckb': 'قەتەر', //
  }, fajrAngle: 18, ishaMinutes: 90),
  PrayerMethod('makkah', {
    'ar': 'أم القرى، مكة المكرمة',
    'en': 'Umm al-Qura, Makkah',
    'fa': 'ام‌القری، مکه',
    'tr': 'Ümmü’l-Kurâ, Mekke',
    'ckb': 'ئوم القورا، مەککە',
  }, fajrAngle: 18.5, ishaMinutes: 90, laterIshaInRamadan: true),
  PrayerMethod('emirates', {
    'ar': 'الإمارات',
    'en': 'United Arab Emirates',
    'fa': 'امارات',
    'tr': 'Birleşik Arap Emirlikleri',
    'ckb': 'ئیمارات',
  }, fajrAngle: 18.2, ishaAngle: 18.2, addDhuhr: 3, addAsr: 3, addMaghrib: 3),
  PrayerMethod('kuwait', {
    'ar': 'الكويت', 'en': 'Kuwait', 'fa': 'کویت', 'tr': 'Kuveyt', //
    'ckb': 'کوەیت',
  }, fajrAngle: 18, ishaAngle: 17.5),
  PrayerMethod('oman', {
    'ar': 'عُمان', 'en': 'Oman', 'fa': 'عمان', 'tr': 'Umman', 'ckb': 'عومان', //
  }, fajrAngle: 18, ishaAngle: 18, addDhuhr: 5, addAsr: 5, addMaghrib: 5),
  PrayerMethod('mwl', {
    'ar': 'رابطة العالم الإسلامي',
    'en': 'Muslim World League',
    'fa': 'اتحادیه جهانی مسلمانان',
    'tr': 'Dünya İslam Birliği',
    'ckb': 'کۆمەڵەی جیهانی ئیسلامی',
  }, fajrAngle: 18, ishaAngle: 17, addDhuhr: 1),
  PrayerMethod('egypt', {
    'ar': 'الهيئة المصرية العامة للمساحة',
    'en': 'Egyptian Survey Authority',
    'fa': 'سازمان نقشه‌برداری مصر',
    'tr': 'Mısır',
    'ckb': 'میسر',
  }, fajrAngle: 19.5, ishaAngle: 17.5, addDhuhr: 1),
  PrayerMethod('jordan', {
    'ar': 'الأردن', 'en': 'Jordan', 'fa': 'اردن', 'tr': 'Ürdün', //
    'ckb': 'ئوردن',
  }, fajrAngle: 18, ishaAngle: 18, addMaghrib: 5),
  PrayerMethod('iraq', {
    'ar': 'العراق', 'en': 'Iraq', 'fa': 'عراق', 'tr': 'Irak', 'ckb': 'عێراق', //
  }, fajrAngle: 19.5, ishaAngle: 17.5, addDhuhr: 7, addAsr: 7, addMaghrib: 4),
  PrayerMethod('syria', {
    'ar': 'سوريا', 'en': 'Syria', 'fa': 'سوریه', 'tr': 'Suriye', //
    'ckb': 'سووریا',
  }, fajrAngle: 18.5, ishaAngle: 17.5, addDhuhr: 5, addAsr: 3, addMaghrib: 7),
  PrayerMethod('equal18', {
    'ar': 'فلسطين وليبيا والسودان',
    'en': 'Palestine, Libya, Sudan',
    'fa': 'فلسطین، لیبی، سودان',
    'tr': 'Filistin, Libya, Sudan',
    'ckb': 'فەلەستین، لیبیا، سوودان',
  }, fajrAngle: 18, ishaAngle: 18),
  PrayerMethod('tunisia', {
    'ar': 'تونس', 'en': 'Tunisia', 'fa': 'تونس', 'tr': 'Tunus', //
    'ckb': 'تونس',
  }, fajrAngle: 18, ishaAngle: 18, addDhuhr: 7, addMaghrib: 2),
  PrayerMethod('algeria', {
    'ar': 'الجزائر', 'en': 'Algeria', 'fa': 'الجزایر', 'tr': 'Cezayir', //
    'ckb': 'جەزائیر',
  }, fajrAngle: 18, ishaAngle: 17, addMaghrib: 3),
  PrayerMethod('morocco', {
    'ar': 'المغرب', 'en': 'Morocco', 'fa': 'مراکش', 'tr': 'Fas', //
    'ckb': 'مەغریب (وڵات)',
  }, fajrAngle: 19, ishaAngle: 17, addDhuhr: 5, addMaghrib: 2),
  PrayerMethod('turkey', {
    'ar': 'رئاسة الشؤون الدينية، تركيا',
    'en': 'Diyanet, Turkey',
    'fa': 'دیانت ترکیه',
    'tr': 'Diyanet İşleri Başkanlığı',
    'ckb': 'دیانەتی تورکیا',
  }, fajrAngle: 18, ishaAngle: 17, addDhuhr: 5, addAsr: 4, addMaghrib: 7),
  PrayerMethod('tehran', {
    'ar': 'جامعة طهران',
    'en': 'University of Tehran',
    'fa': 'مؤسسه ژئوفیزیک دانشگاه تهران',
    'tr': 'Tahran Üniversitesi',
    'ckb': 'زانکۆی تاران',
  }, fajrAngle: 17.7, ishaAngle: 14, maghribAngle: 4.5),
  PrayerMethod('karachi', {
    'ar': 'جامعة العلوم الإسلامية، كراتشي',
    'en': 'Islamic Sciences, Karachi',
    'fa': 'دانشگاه علوم اسلامی کراچی',
    'tr': 'Karaçi İslami İlimler Üniversitesi',
    'ckb': 'زانکۆی زانستە ئیسلامییەکان، کەراچی',
  }, fajrAngle: 18, ishaAngle: 18, addDhuhr: 1),
  PrayerMethod('malaysia', {
    'ar': 'ماليزيا', 'en': 'Malaysia (JAKIM)', 'fa': 'مالزی', //
    'tr': 'Malezya', 'ckb': 'مالیزیا',
  }, fajrAngle: 18, ishaAngle: 18, addDhuhr: 1),
  PrayerMethod('southeast', {
    'ar': 'إندونيسيا وسنغافورة وبروناي',
    'en': 'Indonesia, Singapore, Brunei',
    'fa': 'اندونزی، سنگاپور، برونئی',
    'tr': 'Endonezya, Singapur, Brunei',
    'ckb': 'ئیندۆنیزیا، سەنگاپوور، برۆنای',
  }, fajrAngle: 20, ishaAngle: 18, addDhuhr: 1),
  PrayerMethod('france', {
    'ar': 'مسلمو فرنسا', 'en': 'Muslims of France', //
    'fa': 'مسلمانان فرانسه', 'tr': 'Fransa Müslümanları',
    'ckb': 'موسڵمانانی فەڕەنسا',
  }, fajrAngle: 12, ishaAngle: 12),
  PrayerMethod('russia', {
    'ar': 'روسيا', 'en': 'Russia', 'fa': 'روسیه', 'tr': 'Rusya', //
    'ckb': 'ڕووسیا',
  }, fajrAngle: 16, ishaAngle: 15),
  PrayerMethod('isna', {
    'ar': 'أمريكا الشمالية (ISNA)',
    'en': 'North America (ISNA)',
    'fa': 'آمریکای شمالی (ISNA)',
    'tr': 'Kuzey Amerika (ISNA)',
    'ckb': 'ئەمریکای باکوور (ISNA)',
  }, fajrAngle: 15, ishaAngle: 15, addDhuhr: 1),
  PrayerMethod('moonsighting', {
    'ar': 'لجنة رؤية الهلال (بريطانيا وأمريكا)',
    'en': 'Moonsighting Committee (UK, USA)',
    'fa': 'کمیته رؤیت هلال (بریتانیا و آمریکا)',
    'tr': 'Hilal Gözlem Komitesi (İngiltere, ABD)',
    'ckb': 'لیژنەی بینینی مانگ (بەریتانیا و ئەمریکا)',
  }, fajrAngle: 18, ishaAngle: 18, isMoonsighting: true),
];
