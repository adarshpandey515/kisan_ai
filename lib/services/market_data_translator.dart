import 'package:kisanai/services/language_provider.dart';

class MarketDataTranslator {
  final LanguageProvider languageProvider;

  MarketDataTranslator({required this.languageProvider});

  String translateCommodity(String commodity) {
    return languageProvider.getCommodityTranslation(commodity);
  }

  String translateGrade(String grade) {
    final translations = {
      'A': {
        'en': 'Grade A',
        'hi': 'ग्रेड ए',
        'mr': 'ग्रेड ए',
        'gu': 'ગ્રેડ એ',
      },
      'B': {
        'en': 'Grade B',
        'hi': 'ग्रेड बी',
        'mr': 'ग्रेड बी',
        'gu': 'ગ્રેડ બી',
      },
    };

    return translations[grade]?[languageProvider.languageCode] ?? grade;
  }

  String formatPrice(double minPrice, double maxPrice) {
    final langCode = languageProvider.languageCode;
    
    if (langCode == 'hi') {
      return '₹$minPrice - ₹$maxPrice';
    } else if (langCode == 'gu') {
      return '₹$minPrice - ₹$maxPrice';
    } else if (langCode == 'mr') {
      return '₹$minPrice - ₹$maxPrice';
    }
    return '₹$minPrice - ₹$maxPrice';
  }

  String formatPriceMessage(String commodity, double minPrice, double maxPrice) {
    final langCode = languageProvider.languageCode;
    final commodityName = translateCommodity(commodity);
    
    if (langCode == 'hi') {
      return '$commodityName की कीमत: ${formatPrice(minPrice, maxPrice)}';
    } else if (langCode == 'gu') {
      return '$commodityName ની કીમત: ${formatPrice(minPrice, maxPrice)}';
    } else if (langCode == 'mr') {
      return '$commodityName ची किंमत: ${formatPrice(minPrice, maxPrice)}';
    }
    return '$commodityName Price: ${formatPrice(minPrice, maxPrice)}';
  }

  String getStateLabel(String state) {
    final langCode = languageProvider.languageCode;
    
    if (langCode != 'en') {
      // For now, keeping state names same across languages
      // They are proper nouns
      return state;
    }
    return state;
  }

  String getDistrictLabel(String district) {
    final langCode = languageProvider.languageCode;
    
    if (langCode != 'en') {
      // For now, keeping district names same across languages
      // They are proper nouns
      return district;
    }
    return district;
  }

  String getMarketLabel(String market) {
    final langCode = languageProvider.languageCode;
    
    if (langCode != 'en') {
      // For now, keeping market names same across languages
      // They are proper nouns
      return market;
    }
    return market;
  }

  String formatArrivalDate(String date) {
    // Date format can remain same across languages
    return date;
  }

  Map<String, String> getMarketDataHeaders() {
    final langCode = languageProvider.languageCode;
    
    if (langCode == 'hi') {
      return {
        'commodity': 'वस्तु',
        'state': 'राज्य',
        'district': 'जिला',
        'market': 'बाजार',
        'minPrice': 'न्यूनतम मूल्य',
        'maxPrice': 'अधिकतम मूल्य',
        'modalPrice': 'मध्य मूल्य',
        'variety': 'विविधता',
        'grade': 'ग्रेड',
        'arrivalDate': 'आगमन तिथि',
      };
    } else if (langCode == 'gu') {
      return {
        'commodity': 'વસ્તુ',
        'state': 'રાજ્ય',
        'district': 'જિલ્લો',
        'market': 'બજાર',
        'minPrice': 'ન્યૂનતમ ભાવ',
        'maxPrice': 'મહત્તમ ભાવ',
        'modalPrice': 'મધ્ય ભાવ',
        'variety': 'વિવિધતા',
        'grade': 'ગ્રેડ',
        'arrivalDate': 'આગમન તારીખ',
      };
    } else if (langCode == 'mr') {
      return {
        'commodity': 'वस्तु',
        'state': 'राज्य',
        'district': 'जिल्हा',
        'market': 'बाजार',
        'minPrice': 'किमान भाव',
        'maxPrice': 'कमाल भाव',
        'modalPrice': 'मध्य भाव',
        'variety': 'विविधता',
        'grade': 'ग्रेड',
        'arrivalDate': 'आगमन तारीख',
      };
    }
    
    return {
      'commodity': 'Commodity',
      'state': 'State',
      'district': 'District',
      'market': 'Market',
      'minPrice': 'Min Price',
      'maxPrice': 'Max Price',
      'modalPrice': 'Modal Price',
      'variety': 'Variety',
      'grade': 'Grade',
      'arrivalDate': 'Arrival Date',
    };
  }
}
