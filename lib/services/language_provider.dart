import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  static const String _languageKey = 'app_language';
  static const String _defaultLanguage = 'en';

  String _languageCode = _defaultLanguage;
  SharedPreferences? _prefs;

  String get languageCode => _languageCode;

  Locale get locale => Locale(_languageCode);

  List<Locale> get supportedLocales => const [
    Locale('en'),
    Locale('hi'),
    Locale('mr'),
    Locale('gu'),
  ];

  String getLanguageName(String code) {
    return {
      'en': 'English',
      'hi': 'हिंदी (Hindi)',
      'mr': 'मराठी (Marathi)',
      'gu': 'ગુજરાતી (Gujarati)',
    }[code] ?? 'English';
  }

  String getTTSLocaleId(String code) {
    return {
      'en': 'en-IN',
      'hi': 'hi-IN',
      'mr': 'mr-IN',
      'gu': 'gu-IN',
    }[code] ?? 'en-IN';
  }

  String getSTTLocaleId(String code) {
    return {
      'en': 'en-IN',
      'hi': 'hi-IN',
      'mr': 'mr-IN',
      'gu': 'gu-IN',
    }[code] ?? 'en-IN';
  }

  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _languageCode = _prefs?.getString(_languageKey) ?? _defaultLanguage;
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    if (_languageCode == code) return;
    
    _languageCode = code;
    await _prefs?.setString(_languageKey, code);
    notifyListeners();
  }

  String getApiLanguageContext() {
    return {
      'en': 'English',
      'hi': 'Hindi',
      'mr': 'Marathi',
      'gu': 'Gujarati',
    }[_languageCode] ?? 'English';
  }

  String getCommodityTranslation(String commodity) {
    final translations = {
      'Rice': {
        'en': 'Rice',
        'hi': 'चावल',
        'mr': 'तांदूळ',
        'gu': 'ચોખા',
      },
      'Wheat': {
        'en': 'Wheat',
        'hi': 'गेहूँ',
        'mr': 'गहू',
        'gu': 'ઘઉં',
      },
      'Jowar': {
        'en': 'Jowar',
        'hi': 'ज्वार',
        'mr': 'ज्वारी',
        'gu': 'જવાર',
      },
      'Maize': {
        'en': 'Maize',
        'hi': 'मक्का',
        'mr': 'मक्याचे',
        'gu': 'મકાઈ',
      },
      'Onion': {
        'en': 'Onion',
        'hi': 'प्याज',
        'mr': 'कांदा',
        'gu': 'પ્યાજ',
      },
    };

    return translations[commodity]?[_languageCode] ?? commodity;
  }

  String getDiseaseName(String disease, {bool translateCommonDiseases = true}) {
    if (!translateCommonDiseases) return disease;
    
    // Common disease translations
    final diseaseTranslations = {
      'Apple scab': {
        'en': 'Apple scab',
        'hi': 'सेब की खुजली',
        'mr': 'सेब खुजली',
        'gu': 'સફરજનની ખોજ',
      },
      'Black rot': {
        'en': 'Black rot',
        'hi': 'काली सड़न',
        'mr': 'काळी सड',
        'gu': 'કાળું સડ',
      },
      'Cedar apple rust': {
        'en': 'Cedar apple rust',
        'hi': 'देवदार सेब जंग',
        'mr': 'देवदार सफरजन गंज',
        'gu': 'સીડર સફરજન કાટ',
      },
      'Powdery mildew': {
        'en': 'Powdery mildew',
        'hi': 'बारीक पाउडर',
        'mr': 'पावडर ओस',
        'gu': 'પાવડર તોક',
      },
    };

    return diseaseTranslations[disease]?[_languageCode] ?? disease;
  }
}
