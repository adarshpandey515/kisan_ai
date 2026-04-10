import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const List<String> kDefaultCommodityWatchlist = [
  'Rice',
  'Wheat',
  'Jowar',
  'Maize',
  'Onion',
];

class MarketPreferences {
  const MarketPreferences({
    required this.state,
    required this.district,
    required this.date,
    required this.selectedCommodities,
    required this.commoditiesCustomized,
  });

  final String state;
  final String district;
  final DateTime date;
  final List<String> selectedCommodities;
  final bool commoditiesCustomized;

  static final DateTime _defaultDate = DateTime.now();

  static MarketPreferences defaults() {
    return MarketPreferences(
      state: '',
      district: '',
      date: DateTime(_defaultDate.year, _defaultDate.month, _defaultDate.day),
      selectedCommodities: kDefaultCommodityWatchlist.take(3).toList(),
      commoditiesCustomized: false,
    );
  }

  MarketPreferences copyWith({
    String? state,
    String? district,
    DateTime? date,
    List<String>? selectedCommodities,
    bool? commoditiesCustomized,
  }) {
    return MarketPreferences(
      state: state ?? this.state,
      district: district ?? this.district,
      date: date ?? this.date,
      selectedCommodities: selectedCommodities ?? this.selectedCommodities,
      commoditiesCustomized: commoditiesCustomized ?? this.commoditiesCustomized,
    );
  }
}

class MarketPriceRecord {
  const MarketPriceRecord({
    required this.state,
    required this.district,
    required this.market,
    required this.commodity,
    required this.variety,
    required this.grade,
    required this.arrivalDate,
    required this.minPrice,
    required this.maxPrice,
    required this.modalPrice,
  });

  final String state;
  final String district;
  final String market;
  final String commodity;
  final String variety;
  final String grade;
  final DateTime arrivalDate;
  final double minPrice;
  final double maxPrice;
  final double modalPrice;

  factory MarketPriceRecord.fromJson(Map<String, dynamic> json) {
    return MarketPriceRecord(
      state: _readString(json, 'state', 'State'),
      district: _readString(json, 'district', 'District'),
      market: _readString(json, 'market', 'Market'),
      commodity: _readString(json, 'commodity', 'Commodity'),
      variety: _readString(json, 'variety', 'Variety'),
      grade: _readString(json, 'grade', 'Grade'),
      arrivalDate: _parseArrivalDate(
        _readString(json, 'arrival_date', 'Arrival_Date'),
      ),
      minPrice: _toDouble(json['min_price'] ?? json['Min_Price']),
      maxPrice: _toDouble(json['max_price'] ?? json['Max_Price']),
      modalPrice: _toDouble(json['modal_price'] ?? json['Modal_Price']),
    );
  }

  String get arrivalDateLabel {
    final day = arrivalDate.day.toString().padLeft(2, '0');
    final month = arrivalDate.month.toString().padLeft(2, '0');
    return '$day/$month/${arrivalDate.year}';
  }

  static String _readString(
    Map<String, dynamic> json,
    String lowerKey,
    String upperKey,
  ) {
    return (json[lowerKey] ?? json[upperKey] ?? '').toString().trim();
  }

  static DateTime _parseArrivalDate(String value) {
    final parts = value.split('/');
    if (parts.length != 3) {
      return DateTime.now();
    }
    final day = int.tryParse(parts[0]) ?? 1;
    final month = int.tryParse(parts[1]) ?? 1;
    final year = int.tryParse(parts[2]) ?? DateTime.now().year;
    return DateTime(year, month, day);
  }

  static double _toDouble(dynamic value) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class MarketSnapshot {
  const MarketSnapshot({
    required this.preferences,
    required this.records,
    required this.watchlistRecords,
    required this.availableCommodities,
  });

  final MarketPreferences preferences;
  final List<MarketPriceRecord> records;
  final List<MarketPriceRecord> watchlistRecords;
  final List<String> availableCommodities;
}

class MarketAvailability {
  const MarketAvailability({
    required this.districtDates,
    required this.stateDates,
  });

  final List<DateTime> districtDates;
  final List<DateTime> stateDates;
}

class MarketDataService {
  MarketDataService._();

  static const String _baseHost = 'api.data.gov.in';
  static const String _resourceIdEnv = 'DATA_GOV_RESOURCE_ID';
  static const String _defaultResourceId =
      '9ef84268-d588-465a-a308-a864a43d0070';
  static const String _stateKey = 'market_state';
  static const String _districtKey = 'market_district';
  static const String _dateKey = 'market_date';
  static const String _commoditiesKey = 'market_selected_commodities';
  static const String _commodityCustomizedKey = 'market_commodities_customized';
  static const int _defaultLimit = 1000;

  static final ValueNotifier<int> marketPreferencesVersion =
      ValueNotifier<int>(0);

  static String get _apiKey => dotenv.env['DATA_GOV_API_KEY']?.trim() ?? '';
  static String get _resourceId =>
      dotenv.env[_resourceIdEnv]?.trim().isNotEmpty == true
          ? dotenv.env[_resourceIdEnv]!.trim()
          : _defaultResourceId;
  static String get _basePath => '/resource/$_resourceId';

  static Future<MarketPreferences> loadPreferences() async {
    final preferences = await SharedPreferences.getInstance();
    final defaults = MarketPreferences.defaults();
    final state = preferences.getString(_stateKey) ?? defaults.state;
    final district = preferences.getString(_districtKey) ?? defaults.district;
    final dateValue = preferences.getString(_dateKey);
    final date = dateValue == null
        ? defaults.date
        : DateTime.tryParse(dateValue) ?? defaults.date;
    final customized = preferences.getBool(_commodityCustomizedKey) ?? false;
    final selected = preferences.getStringList(_commoditiesKey);
    
    List<String> commodities;
    if (customized && selected != null && selected.isNotEmpty) {
      // User has customized selection, use saved
      commodities = selected;
    } else {
      // Use default top 3
      commodities = kDefaultCommodityWatchlist.take(3).toList();
    }
    
    return MarketPreferences(
      state: state,
      district: district,
      date: DateTime(date.year, date.month, date.day),
      selectedCommodities: commodities,
      commoditiesCustomized: customized,
    );
  }

  static Future<void> savePreferences(MarketPreferences value) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_stateKey, value.state);
    await preferences.setString(_districtKey, value.district);
    await preferences.setString(_dateKey, value.date.toIso8601String());
    await preferences.setStringList(
      _commoditiesKey,
      value.selectedCommodities.toSet().toList(),
    );
    await preferences.setBool(_commodityCustomizedKey, value.commoditiesCustomized);
    marketPreferencesVersion.value++;
  }

  static Future<List<String>> fetchStates() async {
    final records = await _fetchRecordsRaw(limit: _defaultLimit);
    final states = records
        .map((record) => _readField(record, 'state', 'State'))
        .where((item) => item.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return states;
  }

  static Future<List<String>> fetchDistricts(String state) async {
    if (state.trim().isEmpty) {
      return const [];
    }
    final records = await _fetchRecordsRaw(
      limit: _defaultLimit,
      filters: {'state': state},
    );
    final districts = records
        .map((record) => _readField(record, 'district', 'District'))
        .where((item) => item.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return districts;
  }

  static Future<List<String>> fetchCommodityCatalog() async {
    final records = await _fetchRecordsRaw(limit: _defaultLimit);
    final commodities = records
        .map((record) => _readField(record, 'commodity', 'Commodity'))
        .where((item) => item.isNotEmpty)
        .toSet()
        .toList()
      ..sort();

    final defaults = [
      ...kDefaultCommodityWatchlist.where(commodities.contains),
      ...commodities.where((item) => !kDefaultCommodityWatchlist.contains(item)),
    ];
    return defaults;
  }

  static Future<List<MarketPriceRecord>> fetchPrices(
    MarketPreferences preferences,
  ) async {
    if (preferences.state.trim().isEmpty || preferences.district.trim().isEmpty) {
      return const [];
    }
    final records = await _fetchRecordsRaw(
      limit: _defaultLimit,
      filters: {
        'state': preferences.state,
        'district': preferences.district,
        'arrival_date': formatArrivalDate(preferences.date),
      },
    );

    return records
        .map(MarketPriceRecord.fromJson)
        .where((record) => record.commodity.isNotEmpty)
        .toList();
  }

  static Future<MarketSnapshot> loadSnapshot() async {
    final preferences = await loadPreferences();
    final allRecords = await fetchPrices(preferences);
    final watchlist = filterByCommodities(
      allRecords,
      preferences.selectedCommodities,
    );
    return MarketSnapshot(
      preferences: preferences,
      records: allRecords,
      watchlistRecords: watchlist,
      availableCommodities: const [],
    );
  }

  static Future<MarketAvailability> fetchAvailability({
    required String state,
    required String district,
  }) async {
    if (state.trim().isEmpty || district.trim().isEmpty) {
      return const MarketAvailability(districtDates: [], stateDates: []);
    }
    final districtRecords = await _fetchRecordsRaw(
      limit: _defaultLimit,
      filters: {
        'state': state,
        'district': district,
      },
    );
    final stateRecords = districtRecords.isEmpty
        ? await _fetchRecordsRaw(
            limit: _defaultLimit,
            filters: {'state': state},
          )
        : districtRecords;

    return MarketAvailability(
      districtDates: _extractDates(districtRecords),
      stateDates: _extractDates(stateRecords),
    );
  }

  static List<MarketPriceRecord> filterByCommodities(
    List<MarketPriceRecord> records,
    List<String> selectedCommodities,
  ) {
    if (selectedCommodities.isEmpty) {
      return records;
    }
    final selected = selectedCommodities.toSet();
    return records.where((record) => selected.contains(record.commodity)).toList();
  }

  static List<MarketPriceRecord> selectTopCommodities(
    List<MarketPriceRecord> records,
    List<String> selectedCommodities,
  ) {
    if (records.isEmpty) {
      return const [];
    }

    final grouped = <String, List<MarketPriceRecord>>{};
    for (final record in records) {
      grouped.putIfAbsent(record.commodity, () => []).add(record);
    }

    final orderedKeys = <String>[
      ...selectedCommodities.where(grouped.containsKey),
      ...grouped.keys.where((key) => !selectedCommodities.contains(key)),
    ];

    return orderedKeys.take(5).map((commodity) {
      final options = grouped[commodity]!;
      options.sort((a, b) => b.modalPrice.compareTo(a.modalPrice));
      return options.first;
    }).toList();
  }

  static String formatArrivalDate(DateTime value) {
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    return '$day/$month/${value.year}';
  }

  static List<DateTime> _extractDates(List<Map<String, dynamic>> records) {
    final dates = records
        .map(
          (record) => MarketPriceRecord._parseArrivalDate(
            _readField(record, 'arrival_date', 'Arrival_Date'),
          ),
        )
        .toSet()
        .toList()
      ..sort((a, b) => b.compareTo(a));
    return dates;
  }

  static Future<List<Map<String, dynamic>>> _fetchRecordsRaw({
    required int limit,
    Map<String, String>? filters,
  }) async {
    if (_apiKey.isEmpty) {
      throw StateError('DATA_GOV_API_KEY is missing in .env');
    }

    final queryParameters = <String, String>{
      'api-key': _apiKey,
      'format': 'json',
      'limit': '$limit',
    };

    filters?.forEach((key, value) {
      if (value.trim().isNotEmpty) {
        queryParameters['filters[$key]'] = value.trim();
      }
    });

    final uri = Uri.https(_baseHost, _basePath, queryParameters);
    return _requestWithRetry(uri);
  }

  static Future<List<Map<String, dynamic>>> _requestWithRetry(Uri uri) async {
    Object? lastError;

    for (var attempt = 1; attempt <= 3; attempt++) {
      final client = http.Client();
      try {
        final response = await client
            .get(uri, headers: const {'accept': 'application/json'})
            .timeout(const Duration(seconds: 25));

        if (response.statusCode < 200 || response.statusCode >= 300) {
          throw StateError(
            'Market API request failed with status ${response.statusCode}.',
          );
        }

        final payload = jsonDecode(response.body) as Map<String, dynamic>;
        final records = payload['records'];
        if (records is! List) {
          return const [];
        }
        return records.whereType<Map<String, dynamic>>().toList();
      } on TimeoutException catch (error) {
        lastError = error;
      } on SocketException catch (error) {
        lastError = error;
      } on HttpException catch (error) {
        lastError = error;
      } on FormatException catch (error) {
        lastError = error;
      } finally {
        client.close();
      }

      if (attempt < 3) {
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    }

    throw StateError(
      'Market connection failed after reset and retry. ${lastError ?? ''}'
          .trim(),
    );
  }

  static String _readField(
    Map<String, dynamic> json,
    String lowerKey,
    String upperKey,
  ) {
    return (json[lowerKey] ?? json[upperKey] ?? '').toString().trim();
  }
}
