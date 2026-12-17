import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class LocalStorageService {
  static late SharedPreferences _prefs;
  static final language = ValueNotifier<String>('en');

  /// App text size, 1 (smallest) to 5 (largest); 3 is normal.
  static final textSize = ValueNotifier<int>(normalTextSize);
  static const normalTextSize = 3;
  static const textScales = [0.85, 0.92, 1.0, 1.15, 1.3];

  static double textScaleFor(int level) =>
      textScales[level.clamp(1, textScales.length) - 1];

  /// Initialize SharedPreferences
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    language.value = getLanguage();
    textSize.value = (_prefs.getInt('text_size') ?? normalTextSize).clamp(
      1,
      textScales.length,
    );
  }

  // -----------------------------
  // Text size
  // -----------------------------

  static Future<void> setTextSize(int level) async {
    final value = level.clamp(1, textScales.length);
    await _prefs.setInt('text_size', value);
    textSize.value = value;
  }

  // -----------------------------
  // Language
  // -----------------------------

  static Future<void> setLanguage(String languageCode) async {
    await _prefs.setString('language', languageCode);
    await _prefs.setBool('language_selected', true);
    language.value = languageCode;
  }

  static String getLanguage() {
    return _prefs.getString('language') ?? 'en';
  }

  static bool isLanguageSelected() {
    return _prefs.getBool('language_selected') ?? false;
  }

  // -----------------------------
  // Login
  // -----------------------------

  static Future<void> setLoggedIn(bool value) async {
    await _prefs.setBool('is_logged_in', value);
  }

  static bool isLoggedIn() {
    return _prefs.getBool('is_logged_in') ?? false;
  }

  // -----------------------------
  // Logout
  // -----------------------------

  static Future<void> logout() async {
    await _prefs.setBool('is_logged_in', false);
  }

  // -----------------------------
  // Clear Everything
  // -----------------------------

  static Future<void> clearAll() async {
    await _prefs.clear();
  }
}
