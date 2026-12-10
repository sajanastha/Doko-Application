import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the user's chosen app language and persists it locally so the
/// selection survives app restarts and further logins.
///
/// This is intentionally client-side only — language is a UI preference,
/// so there is no need to touch the backend profile/API for it.
class LanguageProvider extends ChangeNotifier {
  static const String _prefsKey = 'app_language_code';
  static const String english = 'en';
  static const String nepali = 'ne';

  static const List<Locale> supportedLocales = [
    Locale(english),
    Locale(nepali),
  ];

  final SharedPreferences _prefs;
  Locale _locale;

  LanguageProvider(this._prefs, this._locale);

  Locale get locale => _locale;
  String get languageCode => _locale.languageCode;
  bool get isNepali => _locale.languageCode == nepali;

  /// Loads the saved language (English is the default) and returns a ready
  /// provider. Call this in `main()` before `runApp`.
  static Future<LanguageProvider> load() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_prefsKey);
    final locale = code == nepali ? const Locale(nepali) : const Locale(english);
    return LanguageProvider(prefs, locale);
  }

  Future<void> setLanguage(String code) async {
    final normalised = code == nepali ? nepali : english;
    if (normalised == _locale.languageCode) return;
    _locale = Locale(normalised);
    notifyListeners();
    await _prefs.setString(_prefsKey, normalised);
  }

  Future<void> toggle() => setLanguage(isNepali ? english : nepali);
}
