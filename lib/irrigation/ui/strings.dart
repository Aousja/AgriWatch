import 'package:flutter/widgets.dart';

/// Minimal three-language strings (en, ur, ur-Latn). Urdu is shown right-to-left.
class S {
  const S(this.lang);
  final String lang;

  TextDirection get direction =>
      lang == 'ur' ? TextDirection.rtl : TextDirection.ltr;

  String t(String key) => (_strings[key]?[lang]) ?? _strings[key]?['en'] ?? key;

  static const languages = {
    'ur': 'اردو',
    'ur-Latn': 'Roman Urdu',
    'en': 'English',
  };

  static const _strings = <String, Map<String, String>>{
    'app_title': {
      'en': 'Irrigation Advisor',
      'ur': 'آبپاشی مشیر',
      'ur-Latn': 'Aabpashi Musheer',
    },
    'sign_in': {'en': 'Sign in', 'ur': 'سائن ان', 'ur-Latn': 'Sign in'},
    'email': {'en': 'Email', 'ur': 'ای میل', 'ur-Latn': 'Email'},
    'password': {'en': 'Password', 'ur': 'پاس ورڈ', 'ur-Latn': 'Password'},
    'today': {'en': 'Today', 'ur': 'آج', 'ur-Latn': 'Aaj'},
    'next_7_days': {
      'en': 'Next 7 days',
      'ur': 'اگلے 7 دن',
      'ur-Latn': 'Agle 7 din',
    },
    'outlook': {'en': 'outlook', 'ur': 'اندازہ', 'ur-Latn': 'andaza'},
    'ask_agent': {
      'en': 'Ask the agent',
      'ur': 'ایجنٹ سے پوچھیں',
      'ur-Latn': 'Agent se poochen',
    },
    'log_irrigation': {
      'en': 'I irrigated today',
      'ur': 'میں نے آج پانی لگایا',
      'ur-Latn': 'Maine aaj pani lagaya',
    },
    'logged': {
      'en': 'Irrigation saved',
      'ur': 'آبپاشی محفوظ ہو گئی',
      'ur-Latn': 'Aabpashi mehfooz ho gayi',
    },
    'setup_farm': {
      'en': 'Farm details',
      'ur': 'کھیت کی معلومات',
      'ur-Latn': 'Khet ki maloomat',
    },
    'save': {'en': 'Save', 'ur': 'محفوظ کریں', 'ur-Latn': 'Mehfooz karen'},
    'district': {'en': 'District', 'ur': 'ضلع', 'ur-Latn': 'Zila'},
    'latitude': {'en': 'Latitude', 'ur': 'عرض بلد', 'ur-Latn': 'Latitude'},
    'longitude': {'en': 'Longitude', 'ur': 'طول بلد', 'ur-Latn': 'Longitude'},
    'crop': {'en': 'Crop', 'ur': 'فصل', 'ur-Latn': 'Fasal'},
    'sowing_date': {
      'en': 'Sowing date',
      'ur': 'بوائی کی تاریخ',
      'ur-Latn': 'Bowai ki tareekh',
    },
    'soil': {
      'en': 'Soil type',
      'ur': 'زمین کی قسم',
      'ur-Latn': 'Zameen ki qisam',
    },
    'water_source': {
      'en': 'Water source',
      'ur': 'پانی کا ذریعہ',
      'ur-Latn': 'Pani ka zariya',
    },
    'canal_turn': {
      'en': 'Canal turn day (warabandi)',
      'ur': 'نہری باری کا دن (وارہ بندی)',
      'ur-Latn': 'Nehri baari ka din (warabandi)',
    },
    'area_acres': {
      'en': 'Area (acres)',
      'ur': 'رقبہ (ایکڑ)',
      'ur-Latn': 'Raqba (acre)',
    },
    'discharge': {
      'en': 'Tubewell discharge (litres/second, optional)',
      'ur': 'ٹیوب ویل کا پانی (لیٹر فی سیکنڈ، اختیاری)',
      'ur-Latn': 'Tubewell discharge (litre/second, ikhtiyari)',
    },
    'canal': {'en': 'Canal', 'ur': 'نہر', 'ur-Latn': 'Nehar'},
    'tubewell': {'en': 'Tubewell', 'ur': 'ٹیوب ویل', 'ur-Latn': 'Tubewell'},
    'canal_and_tubewell': {
      'en': 'Canal + tubewell',
      'ur': 'نہر + ٹیوب ویل',
      'ur-Latn': 'Nehar + tubewell',
    },
    'rainfed': {'en': 'Rainfed (barani)', 'ur': 'بارانی', 'ur-Latn': 'Barani'},
    'wheat': {'en': 'Wheat', 'ur': 'گندم', 'ur-Latn': 'Gandum'},
    'cotton': {'en': 'Cotton', 'ur': 'کپاس', 'ur-Latn': 'Kapaas'},
    'rice': {'en': 'Rice', 'ur': 'چاول', 'ur-Latn': 'Chawal'},
    'sugarcane': {'en': 'Sugarcane', 'ur': 'گنا', 'ur-Latn': 'Ganna'},
    'sandy': {'en': 'Sandy', 'ur': 'ریتلی', 'ur-Latn': 'Retli'},
    'sandy_loam': {
      'en': 'Sandy loam',
      'ur': 'ریتلی میرا',
      'ur-Latn': 'Retli maira',
    },
    'loam': {'en': 'Loam', 'ur': 'میرا', 'ur-Latn': 'Maira'},
    'silt_loam': {
      'en': 'Silt loam',
      'ur': 'بھل والی میرا',
      'ur-Latn': 'Bhal wali maira',
    },
    'clay': {'en': 'Clay', 'ur': 'چکنی', 'ur-Latn': 'Chikni'},
    'irrigate': {
      'en': 'Irrigate',
      'ur': 'پانی لگائیں',
      'ur-Latn': 'Pani lagayen',
    },
    'reduce': {
      'en': 'Light irrigation',
      'ur': 'ہلکا پانی',
      'ur-Latn': 'Halka pani',
    },
    'skip': {
      'en': 'No irrigation',
      'ur': 'پانی نہ لگائیں',
      'ur-Latn': 'Pani na lagayen',
    },
    'wait_for_canal': {
      'en': 'Wait for canal',
      'ur': 'نہری باری کا انتظار',
      'ur-Latn': 'Nehri baari ka intezar',
    },
    'stress_warning': {
      'en': 'Water stress',
      'ur': 'پانی کی کمی',
      'ur-Latn': 'Pani ki kami',
    },
    'no_crop': {'en': 'No crop', 'ur': 'فصل نہیں', 'ur-Latn': 'Fasal nahi'},
    'inches': {'en': 'inches', 'ur': 'انچ', 'ur-Latn': 'inch'},
    'hours': {
      'en': 'hours of tubewell',
      'ur': 'گھنٹے ٹیوب ویل',
      'ur-Latn': 'ghante tubewell',
    },
    'rain': {'en': 'Rain', 'ur': 'بارش', 'ur-Latn': 'Barish'},
    'needed_in': {
      'en': 'Water needed in about',
      'ur': 'پانی کی ضرورت تقریباً',
      'ur-Latn': 'Pani ki zaroorat taqreeban',
    },
    'days': {'en': 'days', 'ur': 'دن میں', 'ur-Latn': 'din mein'},
    'low_confidence': {
      'en': 'Low confidence: tell the app when you last irrigated.',
      'ur': 'اندازہ کمزور ہے: بتائیں آخری بار پانی کب لگایا۔',
      'ur-Latn': 'Andaza kamzor hai: batayen aakhri baar pani kab lagaya.',
    },
    'last_irrigation': {
      'en': 'Last irrigation date',
      'ur': 'آخری آبپاشی کی تاریخ',
      'ur-Latn': 'Aakhri aabpashi ki tareekh',
    },
    'type_question': {
      'en': 'e.g. No electricity today. What should I do?',
      'ur': 'مثلاً آج بجلی نہیں، کیا کروں؟',
      'ur-Latn': 'Maslan aaj bijli nahi, kya karun?',
    },
    'send': {'en': 'Send', 'ur': 'بھیجیں', 'ur-Latn': 'Bhejen'},
    'how_decided': {
      'en': 'How the agent decided',
      'ur': 'ایجنٹ نے فیصلہ کیسے کیا',
      'ur-Latn': 'Agent ne faisla kaise kiya',
    },
    'fallback_note': {
      'en': 'The AI agent was unavailable; this is the planner\'s answer.',
      'ur': 'AI ایجنٹ دستیاب نہیں تھا؛ یہ حساب کتاب والا جواب ہے۔',
      'ur-Latn': 'AI agent dastiyab nahi tha; yeh hisab wala jawab hai.',
    },
    'retry': {'en': 'Retry', 'ur': 'دوبارہ کوشش', 'ur-Latn': 'Dobara koshish'},
    'required': {'en': 'Required', 'ur': 'ضروری', 'ur-Latn': 'Zaroori'},
    'farm_location': {
      'en': 'Farm location',
      'ur': 'کھیت کا مقام',
      'ur-Latn': 'Khet ka maqam',
    },
    'choose_location': {
      'en': 'Choose your farm location',
      'ur': 'اپنے کھیت کا مقام منتخب کریں',
      'ur-Latn': 'Apne khet ka maqam chunen',
    },
    'pick_on_map': {
      'en': 'Pick on map',
      'ur': 'نقشے پر چنیں',
      'ur-Latn': 'Naqshe par chunen',
    },
    'change_on_map': {
      'en': 'Change',
      'ur': 'تبدیل کریں',
      'ur-Latn': 'Tabdeel karen',
    },
    'use_my_location': {
      'en': 'Use my current location',
      'ur': 'میرا موجودہ مقام استعمال کریں',
      'ur-Latn': 'Mera maujooda maqam istemal karen',
    },
    'confirm_location': {
      'en': 'Confirm location',
      'ur': 'مقام کی تصدیق کریں',
      'ur-Latn': 'Maqam ki tasdeeq karen',
    },
    'tap_map_hint': {
      'en': 'Tap the map where your field is.',
      'ur': 'نقشے پر وہاں ٹیپ کریں جہاں آپ کا کھیت ہے۔',
      'ur-Latn': 'Naqshe par wahan tap karen jahan aap ka khet hai.',
    },
    'location_unavailable': {
      'en': 'Could not get your location. Turn on location or tap the map.',
      'ur': 'آپ کا مقام نہیں مل سکا۔ لوکیشن آن کریں یا نقشے پر ٹیپ کریں۔',
      'ur-Latn':
          'Aap ka maqam nahi mil saka. Location on karen ya naqshe par tap karen.',
    },
    'outside_pakistan': {
      'en': 'Choose a place inside Pakistan.',
      'ur': 'پاکستان کے اندر کوئی جگہ منتخب کریں۔',
      'ur-Latn': 'Pakistan ke andar koi jagah chunen.',
    },
    'section_crop': {
      'en': 'Crop and field',
      'ur': 'فصل اور کھیت',
      'ur-Latn': 'Fasal aur khet',
    },
    'section_water': {
      'en': 'Soil and water',
      'ur': 'مٹی اور پانی',
      'ur-Latn': 'Mitti aur pani',
    },
    'farm_details': {
      'en': 'Your farm',
      'ur': 'آپ کا کھیت',
      'ur-Latn': 'Aap ka khet',
    },
    'edit': {'en': 'Edit', 'ur': 'ترمیم', 'ur-Latn': 'Tarmeem'},
    'auto_setup_note': {
      'en':
          'Filled in automatically from your location and the season. Check sowing date, soil and water source, then tap Edit if anything is wrong.',
      'ur':
          'یہ معلومات آپ کے مقام اور موسم سے خود بخود بھری گئی ہیں۔ بوائی کی تاریخ، مٹی اور پانی کا ذریعہ دیکھ لیں، غلط ہو تو ترمیم دبائیں۔',
      'ur-Latn':
          'Yeh maloomat aap ke maqam aur mausam se khud bakhud bhari gayi hain. Bowai ki tareekh, mitti aur pani ka zariya dekh len, ghalat ho to Tarmeem dabayen.',
    },
    'setting_up': {
      'en': 'Setting up your farm…',
      'ur': 'آپ کا کھیت تیار کیا جا رہا ہے…',
      'ur-Latn': 'Aap ka khet tayyar kiya ja raha hai…',
    },
    'acres': {'en': 'acres', 'ur': 'ایکڑ', 'ur-Latn': 'acre'},
    'sown': {'en': 'sown', 'ur': 'بوائی', 'ur-Latn': 'bowai'},
  };

  static const weekdays = {
    'en': [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ],
    'ur': ['پیر', 'منگل', 'بدھ', 'جمعرات', 'جمعہ', 'ہفتہ', 'اتوار'],
    'ur-Latn': [
      'Peer',
      'Mangal',
      'Budh',
      'Jumeraat',
      'Juma',
      'Hafta',
      'Itwaar',
    ],
  };

  String weekday(int index) => (weekdays[lang] ?? weekdays['en']!)[index];
}
