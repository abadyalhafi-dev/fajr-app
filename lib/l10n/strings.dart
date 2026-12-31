import 'package:flutter/foundation.dart';

/// Supported language codes. ckb = Kurdish (Sorani, Arabic script, RTL).
const List<String> kSupportedLangs = ['ar', 'en', 'fa', 'tr', 'ckb'];

/// Display names for the language picker.
const Map<String, String> kLangNames = {
  'ar': 'العربية',
  'en': 'English',
  'fa': 'فارسی',
  'tr': 'Türkçe',
  'ckb': 'کوردی',
};

bool isRtlLang(String lang) =>
    lang == 'ar' || lang == 'fa' || lang == 'ckb';

/// The active language. MaterialApp listens to this and rebuilds on change.
final ValueNotifier<String> appLang = ValueNotifier<String>('ar');

/// UI strings: key -> { lang -> text }.
/// NOTE: Farsi (fa) and Kurdish Sorani (ckb) should be reviewed by a native
/// speaker before public release — religious terms need care.
const Map<String, Map<String, String>> _t = {
  'app_title': {
    'ar': 'إشراق',
    'en': 'Ishraq',
    'fa': 'اشراق',
    'tr': 'İşrak',
    'ckb': 'ئیشراق',
  },
  'nav_home': {
    'ar': 'الرئيسية', 'en': 'Home', 'fa': 'خانه', 'tr': 'Ana Sayfa',
    'ckb': 'سەرەکی',
  },
  'nav_calendar': {
    'ar': 'التقويم', 'en': 'Calendar', 'fa': 'تقویم', 'tr': 'Takvim',
    'ckb': 'ساڵنامە',
  },
  'nav_alarm': {
    'ar': 'المنبه', 'en': 'Alarm', 'fa': 'زنگ', 'tr': 'Alarm',
    'ckb': 'ئاگادارکەرەوە',
  },
  'nav_settings': {
    'ar': 'الإعدادات', 'en': 'Settings', 'fa': 'تنظیمات', 'tr': 'Ayarlar',
    'ckb': 'ڕێکخستن',
  },
  'next_prayer': {
    'ar': 'الصلاة القادمة', 'en': 'Next Prayer', 'fa': 'نماز بعدی',
    'tr': 'Sonraki Namaz', 'ckb': 'نوێژی داهاتوو',
  },
  'language': {
    'ar': 'اللغة', 'en': 'Language', 'fa': 'زبان', 'tr': 'Dil',
    'ckb': 'زمان',
  },
  // Prayer names
  'prayer_fajr': {
    'ar': 'الفجر', 'en': 'Fajr', 'fa': 'صبح', 'tr': 'Sabah', 'ckb': 'بەیانی',
  },
  'prayer_dhuhr': {
    'ar': 'الظهر', 'en': 'Dhuhr', 'fa': 'ظهر', 'tr': 'Öğle', 'ckb': 'نیوەڕۆ',
  },
  'prayer_asr': {
    'ar': 'العصر', 'en': 'Asr', 'fa': 'عصر', 'tr': 'İkindi', 'ckb': 'عەسر',
  },
  'prayer_maghrib': {
    'ar': 'المغرب', 'en': 'Maghrib', 'fa': 'مغرب', 'tr': 'Akşam',
    'ckb': 'مەغریب',
  },
  'prayer_isha': {
    'ar': 'العشاء', 'en': 'Isha', 'fa': 'عشا', 'tr': 'Yatsı', 'ckb': 'عیشا',
  },
  // Full-screen-intent dialog
  'fsi_title': {
    'ar': 'إذن مهم للمنبه', 'en': 'Important alarm permission',
    'fa': 'مجوز مهم برای زنگ', 'tr': 'Önemli alarm izni',
    'ckb': 'مۆڵەتی گرنگ بۆ ئاگادارکەرەوە',
  },
  'fsi_body': {
    'ar': 'حتى تظهر شاشة المنبه فوق الشاشة المقفلة عند الأذان، يجب تفعيل «التنبيهات في وضع ملء الشاشة». اضغط «فتح الإعدادات»، ثم فعّل التطبيق.',
    'en': 'For the alarm screen to appear over the lock screen at prayer time, enable full-screen alerts. Tap "Open settings", then enable the app.',
    'fa': 'برای اینکه صفحه زنگ هنگام اذان روی صفحه قفل ظاهر شود، «اعلان‌های تمام‌صفحه» را فعال کنید. روی «باز کردن تنظیمات» بزنید و برنامه را فعال کنید.',
    'tr': 'Alarm ekranının ezan vaktinde kilit ekranının üzerinde görünmesi için tam ekran uyarılarını etkinleştirin. "Ayarları aç" düğmesine dokunun ve uygulamayı etkinleştirin.',
    'ckb': 'بۆ ئەوەی شاشەی ئاگادارکەرەوە لە کاتی بانگدا لەسەر شاشەی داخراو دەربکەوێت، ئاگادارییە تەواوشاشەییەکان چالاک بکە. لە «کردنەوەی ڕێکخستن» بدە و بەرنامەکە چالاک بکە.',
  },
  'quiet_for_call': {
    'ar': 'الصوت متوقف حتى تنتهي المكالمة',
    'en': 'The sound waits until your call ends',
    'fa': 'صدا تا پایان تماس قطع است',
    'tr': 'Görüşmeniz bitene kadar ses kapalı',
    'ckb': 'دەنگ ڕاگیراوە تا پەیوەندییەکە تەواو دەبێت',
  },
  'on_top_title': {
    'ar': 'شاشة المنبه أثناء استخدام الهاتف',
    'en': 'Alarm screen while you use the phone',
    'fa': 'صفحه زنگ هنگام کار با گوشی',
    'tr': 'Telefonu kullanırken alarm ekranı',
    'ckb': 'شاشەی ئاگادارکەرەوە لە کاتی بەکارهێنانی مۆبایل',
  },
  'on_top_body': {
    'ar': 'حتى تظهر شاشة المنبه وأنت تستخدم الهاتف، اضغط «فتح الإعدادات»، ثم فعّل «الظهور في الأعلى» لتطبيق إشراق. بدون ذلك يظهر إشعار فقط.',
    'en': 'For the alarm screen to open while you use the phone, tap "Open settings" and turn on "Appear on top" for Ishraq. Without it, only a notification appears.',
    'fa': 'برای اینکه صفحه زنگ هنگام کار با گوشی باز شود، روی «باز کردن تنظیمات» بزنید و «نمایش روی برنامه‌های دیگر» را برای اشراق فعال کنید. بدون آن فقط یک اعلان دیده می‌شود.',
    'tr': 'Alarm ekranının telefonu kullanırken de açılması için "Ayarları aç" düğmesine dokunun ve İşrak için "Üstte görüntüle" iznini açın. Bu izin olmadan yalnızca bildirim görünür.',
    'ckb': 'بۆ ئەوەی شاشەی ئاگادارکەرەوە لە کاتی بەکارهێنانی مۆبایلدا بکرێتەوە، لە «کردنەوەی ڕێکخستن» بدە و «دەرکەوتن لەسەر بەرنامەکانی تر» بۆ ئیشراق چالاک بکە. بەبێ ئەوە تەنها ئاگادارییەک دەردەکەوێت.',
  },
  'on_top_blocked_title': {
    'ar': 'هل منعك الهاتف؟',
    'en': 'Did the phone block it?',
    'fa': 'گوشی اجازه نداد؟',
    'tr': 'Telefon izin vermedi mi?',
    'ckb': 'مۆبایلەکە ڕێگەی نەدا؟',
  },
  'on_top_blocked_body': {
    'ar': 'اضغط «فتح الإعدادات»، ثم النقاط الثلاث ⋮ في الأعلى، ثم «السماح بالإعدادات المقيدة». بعدها ارجع إلى الإعدادات في إشراق واضغط «أذونات التنبيه».',
    'en': 'Tap "Open settings", then the three dots ⋮ at the top, then "Allow restricted settings". After that, go back to Settings in Ishraq and tap "Alarm permissions".',
    'fa': 'روی «باز کردن تنظیمات» بزنید، سپس سه نقطه ⋮ در بالا، سپس «اجازه به تنظیمات محدودشده». بعد به تنظیمات اشراق برگردید و «مجوزهای زنگ» را بزنید.',
    'tr': '"Ayarları aç" düğmesine, sonra üstteki üç noktaya ⋮, sonra "Kısıtlanmış ayarlara izin ver" seçeneğine dokunun. Ardından İşrak ayarlarına dönüp "Alarm izinleri"ne dokunun.',
    'ckb': 'لە «کردنەوەی ڕێکخستن» بدە، پاشان سێ خاڵەکە ⋮ لە سەرەوە، پاشان «ڕێگەدان بە ڕێکخستنە سنووردارەکان». دواتر بگەڕێوە بۆ ڕێکخستنی ئیشراق و لە «مۆڵەتەکانی ئاگادارکەرەوە» بدە.',
  },
  'later': {
    'ar': 'لاحقًا', 'en': 'Later', 'fa': 'بعداً', 'tr': 'Sonra',
    'ckb': 'دواتر',
  },
  'open_settings': {
    'ar': 'فتح الإعدادات', 'en': 'Open settings', 'fa': 'باز کردن تنظیمات',
    'tr': 'Ayarları aç', 'ckb': 'کردنەوەی ڕێکخستن',
  },
  // ---- Alarm settings ----
  'alarm_title': {
    'ar': 'المنبه', 'en': 'Alarm', 'fa': 'زنگ اذان', 'tr': 'Alarm', 'ckb': 'ئاگادارکەرەوە',
  },
  'prayers_adhan': {
    'ar': 'أذان الصلوات', 'en': 'Adhan for each prayer', 'fa': 'اذان نمازها',
    'tr': 'Vakit ezanları', 'ckb': 'بانگی نوێژەکان',
  },
  'fajr_prealarm': {
    'ar': 'التنبيه المبكر للفجر', 'en': 'Early alert before Fajr',
    'fa': 'زنگ پیش از اذان صبح', 'tr': 'Sabah ezanından önce uyarı',
    'ckb': 'ئاگاداری پێش بانگی بەیانی',
  },
  'prealarm_before': {
    'ar': 'قبل {n} دقيقة من الفجر', 'en': '{n} minutes before Fajr',
    'fa': '{n} دقیقه قبل از اذان صبح', 'tr': 'Sabah ezanından {n} dakika önce',
    'ckb': '{n} خولەک پێش بانگی بەیانی',
  },
  'vibration_on_alarm': {
    'ar': 'الاهتزاز عند التنبيه', 'en': 'Vibrate on alarm',
    'fa': 'لرزش هنگام زنگ', 'tr': 'Alarm çalarken titreşim',
    'ckb': 'لەرزین لە کاتی ئاگادارکردنەوە',
  },
  'alarm_volume': {
    'ar': 'مستوى صوت المنبه', 'en': 'Alarm volume',
    'fa': 'بلندی صدای زنگ', 'tr': 'Alarm ses düzeyi',
    'ckb': 'ئاستی دەنگی ئاگادارکەرەوە',
  },
  'alarm_volume_note': {
    'ar': 'لا يقل عن 50% حتى لا يفوتك الفجر',
    'en': "Never below 50%, so you don't miss Fajr",
    'fa': 'از 50% کمتر نمی‌شود تا نماز صبح را از دست ندهید',
    'tr': "Sabah namazını kaçırmamanız için %50'nin altına inmez",
    'ckb': 'لە 50% کەمتر نابێت، بۆ ئەوەی نوێژی بەیانیت لەدەست نەچێت',
  },
  'test_alarm': {
    'ar': 'تجربة المنبه', 'en': 'Test the alarm', 'fa': 'امتحان کردن زنگ',
    'tr': 'Alarmı dene', 'ckb': 'تاقیکردنەوەی ئاگادارکەرەوە',
  },
  'test_started': {
    'ar': 'أقفل الهاتف الآن. سيرن التنبيه المبكر بعد دقيقة، ثم الأذان بعده بدقيقتين.',
    'en': 'Lock your phone now. The early alert rings in 1 minute, then the adhan 2 minutes later.',
    'fa': 'اکنون گوشی را قفل کنید. زنگ پیش از اذان یک دقیقه دیگر و اذان دو دقیقه پس از آن پخش می‌شود.',
    'tr': 'Telefonu şimdi kilitleyin. Ön uyarı 1 dakika sonra, ezan ondan 2 dakika sonra çalar.',
    'ckb': 'ئێستا مۆبایلەکە قوفڵ بکە. ئاگاداری پێش بانگ دوای خولەکێک لێدەدات، پاشان بانگ دوو خولەک دواتر.',
  },
  'alarms_failed': {
    'ar': 'تعذر ضبط {n} من التنبيهات',
    'en': '{n} alarms could not be set',
    'fa': '{n} زنگ تنظیم نشد',
    'tr': '{n} alarm kurulamadı',
    'ckb': '{n} ئاگادارکەرەوە دانەنرا',
  },
  'fajr_set_until': {
    'ar': 'منبه الفجر مضبوط حتى {d}', 'en': 'Fajr alarm is set until {d}',
    'fa': 'زنگ اذان صبح تا {d} تنظیم شده است',
    'tr': 'Sabah alarmı {d} tarihine kadar kurulu',
    'ckb': 'ئاگادارکەرەوەی بەیانی تا {d} دانراوە',
  },
  'sounds': {
    'ar': 'الأصوات', 'en': 'Sounds', 'fa': 'صداها', 'tr': 'Sesler',
    'ckb': 'دەنگەکان',
  },
  'fajr_adhan_sound': {
    'ar': 'صوت أذان الفجر', 'en': 'Fajr adhan sound', 'fa': 'صدای اذان صبح',
    'tr': 'Sabah ezanı sesi', 'ckb': 'دەنگی بانگی بەیانی',
  },
  'prealarm_sound': {
    'ar': 'صوت التنبيه المبكر', 'en': 'Early alert sound',
    'fa': 'صدای زنگ پیش از اذان', 'tr': 'Ön uyarı sesi',
    'ckb': 'دەنگی ئاگاداری پێش بانگ',
  },
  'error_prefix': {
    'ar': 'خطأ: ', 'en': 'Error: ', 'fa': 'خطا: ', 'tr': 'Hata: ',
    'ckb': 'هەڵە: ',
  },
  // ---- Qibla ----
  'compass_read_error': {
    'ar': 'تعذّر قراءة البوصلة على هذا الجهاز', 'en': 'Cannot read the compass on this device',
    'fa': 'قطب‌نمای این گوشی خوانده نمی‌شود', 'tr': 'Bu telefonda pusula okunamıyor',
    'ckb': 'ناتوانرێت قیبلەنما لەم ئامێرە بخوێنرێتەوە',
  },
  'compass_unavailable': {
    'ar': 'البوصلة غير متوفرة على هذا الجهاز\nجهازك قد لا يحتوي على حساس مغناطيسي',
    'en': 'Compass not available on this device\nYour device may not have a magnetic sensor',
    'fa': 'این گوشی قطب‌نما ندارد\nممکن است گوشی شما حسگر مغناطیسی نداشته باشد',
    'tr': 'Bu telefonda pusula yok\nTelefonunuzda manyetik sensör olmayabilir',
    'ckb': 'قیبلەنما لەم ئامێرەدا بەردەست نییە\nلەوانەیە ئامێرەکەت هەستەوەری موگناتیسی نەبێت',
  },
  'north_letter': {
    'ar': 'ش', 'en': 'N', 'fa': 'ش', 'tr': 'K', 'ckb': 'ب',
  },
  'facing_qibla': {
    'ar': 'أنت تواجه القبلة',
    'en': 'You are facing the Qibla',
    'fa': 'شما رو به قبله هستید',
    'tr': 'Kıbleye dönüksünüz',
    'ckb': 'ڕووت لە قیبلەیە',
  },
  'current_heading': {
    'ar': 'اتجاهك الحالي: {d}°', 'en': 'Your heading: {d}°',
    'fa': 'جهت فعلی شما: {d}°', 'tr': 'Yönünüz: {d}°',
    'ckb': 'ئاراستەی ئێستات: {d}°',
  },
  'calibrate_hint': {
    'ar': 'لمعايرة البوصلة، حرّك الهاتف في الهواء على شكل ∞ عدة مرات', 'en': 'To calibrate, move the phone in the air in a figure 8 (∞) a few times',
    'fa': 'برای تنظیم قطب‌نما، گوشی را چند بار به شکل ∞ حرکت دهید', 'tr': 'Pusulayı ayarlamak için telefonu havada birkaç kez ∞ çizer gibi hareket ettirin',
    'ckb': 'بۆ ڕاستکردنەوەی قیبلەنما، مۆبایلەکە چەند جارێک بە شێوەی ∞ بجوڵێنە',
  },
  // ---- City picker ----
  'city_selected': {
    'ar': 'تم اختيار {city}', 'en': 'Selected {city}', 'fa': '{city} انتخاب شد',
    'tr': '{city} seçildi', 'ckb': '{city} هەڵبژێردرا',
  },
  'select_city': {
    'ar': 'اختيار المدينة', 'en': 'Choose a city', 'fa': 'انتخاب شهر',
    'tr': 'Şehir seç', 'ckb': 'شار هەڵبژێرە',
  },
  'country': {
    'ar': 'الدولة', 'en': 'Country', 'fa': 'کشور', 'tr': 'Ülke', 'ckb': 'وڵات',
  },
  'search_city': {
    'ar': 'ابحث عن مدينة...', 'en': 'Search for a city...',
    'fa': 'جستجوی شهر...', 'tr': 'Şehir ara...', 'ckb': 'بەدوای شاردا بگەڕێ...',
  },
  'no_results': {
    'ar': 'لا توجد نتائج', 'en': 'No results', 'fa': 'نتیجه‌ای نیست',
    'tr': 'Sonuç yok', 'ckb': 'هیچ ئەنجامێک نییە',
  },
  // ---- Iqama ----
  'iqama_after': {
    'ar': 'إقامة {name} بعد',
    'en': '{name} iqama in',
    'fa': '{name}: مانده تا اقامه',
    'tr': '{name} kametine kalan',
    'ckb': 'ماوە بۆ قامەتی {name}',
  },
  // ---- Location service ----
  'loc_service_disabled': {
    'ar': 'خدمة الموقع غير مفعّلة على الهاتف', 'en': 'Location service is off on the phone',
    'fa': 'موقعیت مکانی گوشی خاموش است', 'tr': 'Telefonun konum özelliği kapalı',
    'ckb': 'خزمەتگوزاری شوێن لەسەر مۆبایل کوژاوەتەوە',
  },
  'loc_denied': {
    'ar': 'تم رفض إذن الموقع', 'en': 'Location permission was not given',
    'fa': 'اجازه دسترسی به موقعیت مکانی داده نشد', 'tr': 'Konum izni verilmedi',
    'ckb': 'مۆڵەتی شوێن ڕەتکرایەوە',
  },
  'loc_denied_forever': {
    'ar': 'إذن الموقع مرفوض دائمًا، فعّله من إعدادات الهاتف',
    'en': 'Location permission is blocked. Turn it on in the phone settings',
    'fa': 'دسترسی به موقعیت مکانی مسدود است؛ آن را از تنظیمات گوشی فعال کنید',
    'tr': 'Konum izni engellenmiş. Telefon ayarlarından açın',
    'ckb': 'مۆڵەتی شوێن بۆ هەمیشە ڕەتکراوەتەوە؛ لە ڕێکخستنی مۆبایل چالاکی بکە',
  },
  'loc_updated': {
    'ar': 'تم تحديث الموقع: {city}', 'en': 'Location updated: {city}',
    'fa': 'موقعیت به‌روزرسانی شد: {city}', 'tr': 'Konum güncellendi: {city}',
    'ckb': 'شوێن نوێکرایەوە: {city}',
  },
  'loc_failed': {
    'ar': 'تعذّر الحصول على الموقع: ', 'en': 'Could not get location: ',
    'fa': 'موقعیت مکانی پیدا نشد: ', 'tr': 'Konum alınamadı: ',
    'ckb': 'نەتوانرا شوێن وەربگیرێت: ',
  },
  'my_location': {
    'ar': 'موقعي', 'en': 'My location', 'fa': 'موقعیت من', 'tr': 'Konumum',
    'ckb': 'شوێنەکەم',
  },
  // ---- Settings ----
  'settings_title': {
    'ar': 'الإعدادات', 'en': 'Settings', 'fa': 'تنظیمات', 'tr': 'Ayarlar',
    'ckb': 'ڕێکخستن',
  },
  'calc_method': {
    'ar': 'طريقة الحساب', 'en': 'Calculation method', 'fa': 'روش محاسبه',
    'tr': 'Hesaplama yöntemi', 'ckb': 'شێوازی ژمێریاری',
  },
  'method_automatic': {
    'ar': 'تلقائيًا حسب الدولة: {country}',
    'en': 'Automatic for {country}',
    'fa': 'خودکار بر اساس کشور: {country}',
    'tr': 'Ülkeye göre otomatik: {country}',
    'ckb': 'خۆکار بەپێی وڵات: {country}',
  },
  'method_fajr': {
    'ar': 'الفجر {a}',
    'en': 'Fajr {a}',
    'fa': 'صبح {a}',
    'tr': 'Sabah {a}',
    'ckb': 'بەیانی {a}',
  },
  'method_isha': {
    'ar': 'العشاء {a}',
    'en': 'Isha {a}',
    'fa': 'عشا {a}',
    'tr': 'Yatsı {a}',
    'ckb': 'عیشا {a}',
  },
  'method_isha_minutes': {
    'ar': 'العشاء بعد المغرب بـ {n} دقيقة',
    'en': 'Isha {n} minutes after Maghrib',
    'fa': 'عشا {n} دقیقه پس از مغرب',
    'tr': 'Yatsı akşamdan {n} dakika sonra',
    'ckb': 'عیشا {n} خولەک دوای مەغریب',
  },
  'method_seasonal': {
    'ar': 'الفجر والعشاء حسب فصول السنة',
    'en': 'Fajr and Isha follow the seasons',
    'fa': 'صبح و عشا بر اساس فصل‌های سال',
    'tr': 'Sabah ve yatsı mevsimlere göre',
    'ckb': 'بەیانی و عیشا بەپێی وەرزەکانی ساڵ',
  },
  'asr_time': {
    'ar': 'وقت العصر',
    'en': 'Asr time',
    'fa': 'وقت نماز عصر',
    'tr': 'İkindi vakti',
    'ckb': 'کاتی عەسر',
  },
  'asr_standard': {
    'ar': 'الوقت الأول',
    'en': 'First time',
    'fa': 'وقت اول',
    'tr': 'Birinci vakit (asr-ı evvel)',
    'ckb': 'کاتی یەکەم',
  },
  'asr_standard_note': {
    'ar': 'الشافعي والمالكي والحنبلي',
    'en': 'Shafi, Maliki and Hanbali',
    'fa': 'شافعی، مالکی و حنبلی',
    'tr': 'Şafii, Maliki ve Hanbeli',
    'ckb': 'شافیعی و مالیکی و حەنبەلی',
  },
  'asr_hanafi': {
    'ar': 'الوقت الثاني (أبعد)',
    'en': 'Second time (later)',
    'fa': 'وقت دوم (دیرتر)',
    'tr': 'İkinci vakit (asr-ı sani)',
    'ckb': 'کاتی دووەم (درەنگتر)',
  },
  'asr_hanafi_note': {
    'ar': 'الحنفي',
    'en': 'Hanafi',
    'fa': 'حنفی',
    'tr': 'Hanefi',
    'ckb': 'حەنەفی',
  },
  'phone_clock_note': {
    'ar': 'الأوقات معروضة بساعة هاتفك الحالية. عند وصولك إلى هذه المدينة تتغير ساعة الهاتف وتظهر الأوقات بتوقيتها.',
    'en': 'Times are shown on your phone\'s current clock. When you arrive and the phone changes to local time, they will follow it.',
    'fa': 'وقت‌ها با ساعت کنونی گوشی شما نشان داده می‌شوند. وقتی به این شهر برسید و ساعت گوشی عوض شود، به وقت همان‌جا دیده می‌شوند.',
    'tr': 'Vakitler telefonunuzun şu anki saatine göre gösterilir. Oraya varıp telefon yerel saate geçince vakitler de yerel saate döner.',
    'ckb': 'کاتەکان بە کاتژمێری ئێستای مۆبایلەکەت پیشان دەدرێن. کاتێک دەگەیتە ئەم شارە و کاتژمێری مۆبایل دەگۆڕێت، بە کاتی ئەوێ دەردەکەون.',
  },
  'almost_qibla': {
    'ar': 'اقتربت جدًا، أدر الهاتف قليلًا',
    'en': 'Very close, turn slightly',
    'fa': 'خیلی نزدیک است، کمی بچرخانید',
    'tr': 'Çok yakın, biraz daha çevirin',
    'ckb': 'زۆر نزیکە، کەمێک بیسووڕێنە',
  },
  'qibla_unsure': {
    'ar': 'قريب من القبلة، لكن البوصلة غير دقيقة الآن',
    'en': 'Near the Qibla, but the compass is not accurate now',
    'fa': 'نزدیک قبله، اما قطب‌نما اکنون دقیق نیست',
    'tr': 'Kıbleye yakın, ama pusula şu an doğru değil',
    'ckb': 'نزیکی قیبلەیە، بەڵام قیبلەنما ئێستا ورد نییە',
  },
  'compass_good': {
    'ar': 'البوصلة دقيقة',
    'en': 'The compass is accurate',
    'fa': 'قطب‌نما دقیق است',
    'tr': 'Pusula doğru çalışıyor',
    'ckb': 'قیبلەنما وردە',
  },
  'compass_uncalibrated': {
    'ar': 'البوصلة تحتاج إلى معايرة',
    'en': 'The compass needs calibrating',
    'fa': 'قطب‌نما باید تنظیم شود',
    'tr': 'Pusulanın ayarlanması gerekiyor',
    'ckb': 'قیبلەنما پێویستی بە ڕاستکردنەوەیە',
  },
  'compass_disturbed': {
    'ar': 'معدن أو مغناطيس يؤثر على البوصلة',
    'en': 'Metal or a magnet is affecting the compass',
    'fa': 'فلز یا آهنربا روی قطب‌نما اثر گذاشته است',
    'tr': 'Metal veya mıknatıs pusulayı etkiliyor',
    'ckb': 'کانزا یان موگناتیس کار لە قیبلەنما دەکات',
  },
  'compass_disturbed_hint': {
    'ar': 'ابتعد عن المعادن والأجهزة، وانزع غطاء الهاتف إن كان فيه مغناطيس',
    'en': 'Move away from metal and devices, and take off a phone case that has a magnet',
    'fa': 'از فلز و دستگاه‌ها دور شوید و اگر قاب گوشی آهنربا دارد آن را بردارید',
    'tr': 'Metal ve cihazlardan uzaklaşın, mıknatıslı kılıf varsa çıkarın',
    'ckb': 'لە کانزا و ئامێرەکان دوور بکەوەرەوە، و ئەگەر بەرگی مۆبایلەکە موگناتیسی تێدایە لایببە',
  },
  'alarm_permissions': {
    'ar': 'أذونات التنبيه', 'en': 'Alarm permissions', 'fa': 'مجوزهای زنگ',
    'tr': 'Alarm izinleri', 'ckb': 'مۆڵەتەکانی ئاگادارکەرەوە',
  },
  'permissions_desc': {
    'ar': 'لضمان عمل المنبه دائمًا',
    'en': 'So the alarm always works',
    'fa': 'تا زنگ همیشه کار کند',
    'tr': 'Alarmın her zaman çalışması için',
    'ckb': 'بۆ ئەوەی ئاگادارکەرەوە هەمیشە کار بکات',
  },
  'app_version': {
    'ar': 'إشراق • إصدار 1.5',
    'en': 'Ishraq • version 1.5',
    'fa': 'اشراق • نسخه 1.5',
    'tr': 'İşrak • sürüm 1.5',
    'ckb': 'ئیشراق • وەشانی 1.5',
  },
  // ---- Calendar ----
  'prayer_times': {
    'ar': 'أوقات الصلاة', 'en': 'Prayer Times', 'fa': 'اوقات نماز',
    'tr': 'Namaz Vakitleri', 'ckb': 'کاتەکانی نوێژ',
  },
  'events': {
    'ar': 'المناسبات', 'en': 'Events', 'fa': 'مناسبت‌ها', 'tr': 'Etkinlikler',
    'ckb': 'بۆنەکان',
  },
  'no_events': {
    'ar': 'لا توجد مناسبات في هذا اليوم', 'en': 'No events on this day',
    'fa': 'این روز مناسبتی ندارد', 'tr': 'Bu günde etkinlik yok',
    'ckb': 'هیچ بۆنەیەک لەم ڕۆژەدا نییە',
  },
  'add_event': {
    'ar': 'إضافة مناسبة', 'en': 'Add event', 'fa': 'افزودن مناسبت',
    'tr': 'Etkinlik ekle', 'ckb': 'زیادکردنی بۆنە',
  },
  'title_label': {
    'ar': 'اسم المناسبة', 'en': 'Event name', 'fa': 'نام مناسبت', 'tr': 'Etkinlik adı', 'ckb': 'ناوی بۆنە',
  },
  'note_optional': {
    'ar': 'ملاحظة (اختياري)', 'en': 'Note (optional)', 'fa': 'یادداشت (اختیاری)',
    'tr': 'Not (isteğe bağlı)', 'ckb': 'تێبینی (ئارەزوومەندانە)',
  },
  'cancel': {
    'ar': 'إلغاء', 'en': 'Cancel', 'fa': 'لغو', 'tr': 'İptal', 'ckb': 'هەڵوەشاندنەوە',
  },
  'save': {
    'ar': 'حفظ', 'en': 'Save', 'fa': 'ذخیره', 'tr': 'Kaydet', 'ckb': 'پاشەکەوت',
  },
  'today': {
    'ar': 'اليوم',
    'en': 'today',
    'fa': 'امروز',
    'tr': 'bugün',
    'ckb': 'ئەمڕۆ',
  },
  'tomorrow': {
    'ar': 'غدًا',
    'en': 'tomorrow',
    'fa': 'فردا',
    'tr': 'yarın',
    'ckb': 'سبەینێ',
  },
  'am_short': {
    'ar': 'ص',
    'en': 'AM',
    'fa': 'ق.ظ',
    'tr': 'ÖÖ',
    'ckb': 'پ.ن',
  },
  'pm_short': {
    'ar': 'م',
    'en': 'PM',
    'fa': 'ب.ظ',
    'tr': 'ÖS',
    'ckb': 'د.ن',
  },
  'am_long': {
    'ar': 'صباحًا',
    'en': 'AM',
    'fa': 'ق.ظ',
    'tr': 'ÖÖ',
    'ckb': 'پ.ن',
  },
  'pm_long': {
    'ar': 'مساءً',
    'en': 'PM',
    'fa': 'ب.ظ',
    'tr': 'ÖS',
    'ckb': 'د.ن',
  },
  'iqama_of': {
    'ar': 'إقامة {name}',
    'en': '{name} iqama',
    'fa': 'اقامه {name}',
    'tr': '{name} kameti',
    'ckb': 'قامەتی {name}',
  },
  'direction': {
    'ar': 'اتجاه',
    'en': 'Direction',
    'fa': 'جهت',
    'tr': 'Yön',
    'ckb': 'ئاراستە',
  },
  'qibla': {
    'ar': 'القبلة',
    'en': 'Qibla',
    'fa': 'قبله',
    'tr': 'Kıble',
    'ckb': 'قیبلە',
  },
  'qibla_from': {
    'ar': 'اتجاه القبلة من {city}',
    'en': 'Qibla direction from {city}',
    'fa': 'جهت قبله از {city}',
    'tr': '{city} konumundan kıble yönü',
    'ckb': 'ئاراستەی قیبلە لە {city}',
  },
  'turn_right': {
    'ar': 'أدر الهاتف نحو اليمين',
    'en': 'Turn the phone to the right',
    'fa': 'گوشی را به راست بچرخانید',
    'tr': 'Telefonu sağa çevirin',
    'ckb': 'مۆبایلەکە بەرەو ڕاست بسووڕێنە',
  },
  'turn_left': {
    'ar': 'أدر الهاتف نحو اليسار',
    'en': 'Turn the phone to the left',
    'fa': 'گوشی را به چپ بچرخانید',
    'tr': 'Telefonu sola çevirin',
    'ckb': 'مۆبایلەکە بەرەو چەپ بسووڕێنە',
  },
  'compass_label': {
    'ar': 'بوصلة القبلة',
    'en': 'Qibla compass',
    'fa': 'قطب‌نمای قبله',
    'tr': 'Kıble pusulası',
    'ckb': 'قیبلەنما',
  },
  'fajr_alarm_off': {
    'ar': 'منبه الفجر متوقف',
    'en': 'The Fajr alarm is off',
    'fa': 'زنگ اذان صبح خاموش است',
    'tr': 'Sabah alarmı kapalı',
    'ckb': 'ئاگادارکەرەوەی بەیانی کوژاوەتەوە',
  },
  'try_again': {
    'ar': 'حاول مرة أخرى',
    'en': 'Try again',
    'fa': 'تلاش دوباره',
    'tr': 'Tekrar dene',
    'ckb': 'دووبارە هەوڵ بدەرەوە',
  },
  'saves_itself': {
    'ar': 'تُحفظ التغييرات تلقائيًا',
    'en': 'Changes are saved automatically',
    'fa': 'تغییرات خودکار ذخیره می‌شوند',
    'tr': 'Değişiklikler otomatik kaydedilir',
    'ckb': 'گۆڕانکارییەکان خۆکارانە پاشەکەوت دەبن',
  },
  'sound_madinah': {
    'ar': 'أذان المدينة',
    'en': 'Madinah adhan',
    'fa': 'اذان مدینه',
    'tr': 'Medine ezanı',
    'ckb': 'بانگی مەدینە',
  },
  'sound_gentle': {
    'ar': 'نغمة هادئة',
    'en': 'Gentle tone',
    'fa': 'آهنگ ملایم',
    'tr': 'Yumuşak melodi',
    'ckb': 'ئاوازی هێمن',
  },
  'listen': {
    'ar': 'استماع',
    'en': 'Listen',
    'fa': 'پخش',
    'tr': 'Dinle',
    'ckb': 'گوێگرتن',
  },
  'stop_listening': {
    'ar': 'إيقاف الاستماع',
    'en': 'Stop playing',
    'fa': 'توقف پخش',
    'tr': 'Dinlemeyi durdur',
    'ckb': 'وەستاندنی دەنگ',
  },
  'choose_sound': {
    'ar': 'اختيار الصوت',
    'en': 'Choose sound',
    'fa': 'انتخاب صدا',
    'tr': 'Ses seç',
    'ckb': 'هەڵبژاردنی دەنگ',
  },
  'from_phone': {
    'ar': 'اختيار ملف من الهاتف',
    'en': 'Choose a file from the phone',
    'fa': 'انتخاب فایل از گوشی',
    'tr': 'Telefondan dosya seç',
    'ckb': 'هەڵبژاردنی فایل لە مۆبایل',
  },
  'back_to_original': {
    'ar': 'العودة إلى الصوت الأصلي',
    'en': 'Use the original sound',
    'fa': 'بازگشت به صدای اصلی',
    'tr': 'Orijinal sese dön',
    'ckb': 'گەڕانەوە بۆ دەنگی ڕەسەن',
  },
  'sound_changed': {
    'ar': 'تم تغيير الصوت',
    'en': 'Sound changed',
    'fa': 'صدا تغییر کرد',
    'tr': 'Ses değiştirildi',
    'ckb': 'دەنگەکە گۆڕدرا',
  },
  'sound_not_usable': {
    'ar': 'لا يمكن استخدام هذا الملف. اختر ملفًا صوتيًا مدته بين 10 ثوانٍ و10 دقائق.',
    'en': 'This file can\'t be used. Choose an audio file between 10 seconds and 10 minutes long.',
    'fa': 'این فایل قابل استفاده نیست. یک فایل صوتی بین 10 ثانیه تا 10 دقیقه انتخاب کنید.',
    'tr': 'Bu dosya kullanılamıyor. 10 saniye ile 10 dakika arasında bir ses dosyası seçin.',
    'ckb': 'ئەم فایلە بەکارنایەت. فایلێکی دەنگی هەڵبژێرە کە ماوەکەی لە نێوان 10 چرکە و 10 خولەک بێت.',
  },
  'auto_short': {
    'ar': 'تلقائيًا',
    'en': 'Automatic',
    'fa': 'خودکار',
    'tr': 'Otomatik',
    'ckb': 'خۆکار',
  },
  'choose_city': {
    'ar': 'اختيار مدينة',
    'en': 'Choose city',
    'fa': 'انتخاب شهر',
    'tr': 'Şehir seç',
    'ckb': 'هەڵبژاردنی شار',
  },
  'in_minutes': {
    'ar': 'بالدقائق',
    'en': 'Minutes',
    'fa': 'دقیقه',
    'tr': 'Dakika',
    'ckb': 'خولەک',
  },
  'adjust_short': {
    'ar': 'تعديل الوقت',
    'en': 'Adjust time',
    'fa': 'تنظیم وقت',
    'tr': 'Vakit ayarı',
    'ckb': 'ڕێکخستنی کات',
  },
  'iqama_short': {
    'ar': 'الإقامة بعد',
    'en': 'Iqama after',
    'fa': 'اقامه پس از',
    'tr': 'Kamet süresi',
    'ckb': 'قامەت دوای',
  },
  'permissions_ok': {
    'ar': 'جميع الأذونات مفعّلة',
    'en': 'All permissions are on',
    'fa': 'همه مجوزها فعال است',
    'tr': 'Tüm izinler açık',
    'ckb': 'هەموو مۆڵەتەکان چالاکن',
  },
  'previous_month': {
    'ar': 'الشهر السابق',
    'en': 'Previous month',
    'fa': 'ماه قبل',
    'tr': 'Önceki ay',
    'ckb': 'مانگی پێشوو',
  },
  'next_month': {
    'ar': 'الشهر التالي',
    'en': 'Next month',
    'fa': 'ماه بعد',
    'tr': 'Sonraki ay',
    'ckb': 'مانگی داهاتوو',
  },
  'delete_event': {
    'ar': 'حذف المناسبة',
    'en': 'Delete event',
    'fa': 'حذف مناسبت',
    'tr': 'Etkinliği sil',
    'ckb': 'سڕینەوەی بۆنە',
  },
  'go_back': {
    'ar': 'رجوع',
    'en': 'Back',
    'fa': 'بازگشت',
    'tr': 'Geri',
    'ckb': 'گەڕانەوە',
  },
  'its_time': {
    'ar': 'حان وقت',
    'en': 'It\'s time for',
    'fa': 'وقتِ',
    'tr': 'Vakit girdi',
    'ckb': 'کاتی هاتووە',
  },
  'almost_time': {
    'ar': 'اقترب وقت',
    'en': 'Almost time for',
    'fa': 'نزدیک است وقتِ',
    'tr': 'Vakit yaklaştı',
    'ckb': 'کاتی نزیکە',
  },
  'notify_time': {
    'ar': 'حان وقت {name}',
    'en': 'It\'s time for {name}',
    'fa': 'وقت نماز {name} است',
    'tr': '{name} vakti girdi',
    'ckb': 'کاتی نوێژی {name} هات',
  },
  'notify_almost': {
    'ar': 'اقترب وقت {name}',
    'en': 'It\'s almost time for {name}',
    'fa': 'وقت نماز {name} نزدیک است',
    'tr': '{name} vakti yaklaştı',
    'ckb': 'کاتی نوێژی {name} نزیکە',
  },
  'notify_body': {
    'ar': 'اضغط لإيقاف المنبه',
    'en': 'Tap to stop the alarm',
    'fa': 'برای قطع زنگ، اینجا بزنید',
    'tr': 'Alarmı durdurmak için dokunun',
    'ckb': 'بۆ وەستاندنی ئاگادارکەرەوە دەستی لێ بدە',
  },
  'better_than_sleep': {
    'ar': 'الصلاة خير من النوم',
    'en': 'Prayer is better than sleep',
    'fa': 'نماز بهتر از خواب است',
    'tr': 'Namaz uykudan hayırlıdır',
    'ckb': 'نوێژ لە خەو باشترە',
  },
  'come_to_prayer': {
    'ar': 'حيّ على الصلاة',
    'en': 'Come to prayer',
    'fa': 'بشتابید به سوی نماز',
    'tr': 'Haydin namaza',
    'ckb': 'وەرن بۆ نوێژ',
  },
  'get_ready': {
    'ar': 'استعد للصلاة',
    'en': 'Get ready to pray',
    'fa': 'برای نماز آماده شوید',
    'tr': 'Namaza hazırlanın',
    'ckb': 'خۆت ئامادە بکە بۆ نوێژ',
  },
  'stop': {
    'ar': 'إيقاف',
    'en': 'Stop',
    'fa': 'توقف',
    'tr': 'Durdur',
    'ckb': 'وەستاندن',
  },
  'or_volume_key': {
    'ar': 'أو اضغط أحد زري الصوت',
    'en': 'or press a volume button',
    'fa': 'یا یکی از دکمه‌های صدا را بزنید',
    'tr': 'veya ses tuşlarından birine basın',
    'ckb': 'یان یەکێک لە دوگمەکانی دەنگ دابگرە',
  },
};

/// All wording, for the tests.
@visibleForTesting
Map<String, Map<String, String>> get allStrings => _t;

String tr(String key) {
  final lang = appLang.value;
  final entry = _t[key];
  if (entry == null) return key;
  return entry[lang] ?? entry['ar'] ?? entry['en'] ?? key;
}

/// Translation with placeholders, e.g. trp('city_selected', {'city': 'الدوحة'}).
String trp(String key, Map<String, String> params) {
  var s = tr(key);
  params.forEach((k, v) {
    s = s.replaceAll('{$k}', v);
  });
  return s;
}

/// Weekday names, indexed 0=Sunday .. 6=Saturday.
const Map<String, List<String>> _weekdays = {
  'ar': ['الأحد', 'الإثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت'],
  'en': ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'],
  'fa': ['یکشنبه', 'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه', 'شنبه'],
  'tr': ['Pazar', 'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi'],
  'ckb': ['یەکشەممە', 'دووشەممە', 'سێشەممە', 'چوارشەممە', 'پێنجشەممە', 'هەینی', 'شەممە'],
};

/// Gregorian month names, indexed 0=January .. 11=December.
const Map<String, List<String>> _gregMonths = {
  'ar': ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'],
  'en': ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'],
  'fa': ['ژانویه', 'فوریه', 'مارس', 'آوریل', 'مه', 'ژوئن', 'ژوئیه', 'اوت', 'سپتامبر', 'اکتبر', 'نوامبر', 'دسامبر'],
  'tr': ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'],
  'ckb': ['کانوونی دووەم', 'شوبات', 'ئازار', 'نیسان', 'مایس', 'حوزەیران', 'تەمموز', 'ئاب', 'ئەیلوول', 'تشرینی یەکەم', 'تشرینی دووەم', 'کانوونی یەکەم'],
};

/// Hijri month names, indexed 0 .. 11 (Muharram .. Dhu al-Hijjah).
const Map<String, List<String>> _hijriMonths = {
  'ar': ['محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة'],
  'en': ['Muharram', 'Safar', 'Rabi al-Awwal', 'Rabi al-Thani', 'Jumada al-Awwal', 'Jumada al-Thani', 'Rajab', "Sha'ban", 'Ramadan', 'Shawwal', "Dhu al-Qi'dah", 'Dhu al-Hijjah'],
  'fa': ['محرم', 'صفر', 'ربیع‌الاول', 'ربیع‌الثانی', 'جمادی‌الاول', 'جمادی‌الثانی', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذی‌القعده', 'ذی‌الحجه'],
  'tr': ['Muharrem', 'Safer', 'Rebiülevvel', 'Rebiülahir', 'Cemaziyelevvel', 'Cemaziyelahir', 'Recep', 'Şaban', 'Ramazan', 'Şevval', 'Zilkade', 'Zilhicce'],
  'ckb': ['موحەڕەم', 'سەفەر', 'ڕەبیعی یەکەم', 'ڕەبیعی دووەم', 'جومادای یەکەم', 'جومادای دووەم', 'ڕەجەب', 'شەعبان', 'ڕەمەزان', 'شەووال', 'زولقەعدە', 'زولحیججە'],
};

List<String> _pick(Map<String, List<String>> m) =>
    m[appLang.value] ?? m['ar']!;

/// Weekday name for a DateTime (Mon=1..Sun=7 -> 0=Sunday..6=Saturday).
String weekdayName(int weekday) => _pick(_weekdays)[weekday % 7];

String gregMonthName(int month) => _pick(_gregMonths)[(month - 1) % 12];

/// Short weekday names for the calendar, 0=Sunday .. 6=Saturday.
const Map<String, List<String>> _weekdaysShort = {
  'ar': ['أحد', 'اثنين', 'ثلاثاء', 'أربعاء', 'خميس', 'جمعة', 'سبت'],
  'en': ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'],
  'fa': ['یک', 'دو', 'سه', 'چهار', 'پنج', 'جمعه', 'شنبه'],
  'tr': ['Paz', 'Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt'],
  'ckb': ['یەک', 'دوو', 'سێ', 'چوار', 'پێنج', 'هەینی', 'شەممە'],
};

List<String> weekdayShortNames() => _pick(_weekdaysShort);

/// Clock time without the morning/evening part, e.g. 4:55.
String clockText(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  return '$hour:${t.minute.toString().padLeft(2, '0')}';
}

/// "ص" or "م" after a time.
String dayPartShort(DateTime t) => tr(t.hour < 12 ? 'am_short' : 'pm_short');

/// "صباحًا" or "مساءً" under a time.
String dayPartLong(DateTime t) => tr(t.hour < 12 ? 'am_long' : 'pm_long');

String hijriMonthName(int month) => _pick(_hijriMonths)[(month - 1) % 12];
