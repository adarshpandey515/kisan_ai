import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../services/market_data_service.dart';
import '../widgets/app_background.dart';
import '../widgets/delayed_reveal.dart';
import '../widgets/feature_card.dart';
import '../widgets/section_header.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const double _latitude = 20.7453;
  static const double _longitude = 78.6022;

  _HomeWeather? _weather;
  MarketPreferences _marketPreferences = MarketPreferences.defaults();
  List<MarketPriceRecord> _marketHighlights = const [];
  bool _loading = true;
  String? _marketError;

  @override
  void initState() {
    super.initState();
    MarketDataService.marketPreferencesVersion.addListener(_handleMarketRefresh);
    _loadHomeData();
  }

  @override
  void dispose() {
    MarketDataService.marketPreferencesVersion
        .removeListener(_handleMarketRefresh);
    super.dispose();
  }

  void _handleMarketRefresh() {
    _loadMarketSummary();
  }

  Future<void> _loadHomeData() async {
    setState(() {
      _loading = true;
    });

    try {
      await Future.wait([
        _loadWeather(),
        _loadMarketSummary(),
      ]);
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadWeather() async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': _latitude.toString(),
      'longitude': _longitude.toString(),
      'timezone': 'auto',
      'current':
          'temperature_2m,relative_humidity_2m,precipitation,wind_speed_10m',
      'daily':
          'temperature_2m_max,temperature_2m_min,precipitation_probability_max,precipitation_sum',
      'forecast_days': '3',
    });
    final response = await http.get(uri);
    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    if (!mounted) {
      return;
    }
    setState(() {
      _weather = _HomeWeather.fromJson(payload);
    });
  }

  Future<void> _loadMarketSummary() async {
    try {
      final snapshot = await MarketDataService.loadSnapshot();
      final highlights = MarketDataService.selectTopCommodities(
        snapshot.watchlistRecords.isEmpty
            ? snapshot.records
            : snapshot.watchlistRecords,
        snapshot.preferences.selectedCommodities,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _marketPreferences = snapshot.preferences;
        _marketHighlights = highlights;
        _marketError = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _marketError = error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppBackground(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DelayedReveal(
              child: Text(
                'CropAI Field Desk',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 8),
            DelayedReveal(
              delay: const Duration(milliseconds: 120),
              child: Text(
                'Scan leaves, track field weather, and watch mandi prices from one place.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ),
            const SizedBox(height: 24),
            DelayedReveal(
              delay: const Duration(milliseconds: 200),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    colors: [
                      scheme.primary.withValues(alpha: 0.9),
                      scheme.tertiary.withValues(alpha: 0.85),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Today\'s Snapshot',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _marketHighlights.isEmpty
                          ? 'Check saved mandi prices and weather before planning sales.'
                          : 'Tracked prices are ready for ${_marketPreferences.district}, ${_marketPreferences.state}.',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _HeroPill(
                          text: _weather == null
                              ? 'Loading weather'
                              : 'Rain chance ${_weather!.rainChance.toStringAsFixed(0)}%',
                        ),
                        _HeroPill(
                          text:
                              '${_marketPreferences.state} · ${_marketPreferences.district}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            DelayedReveal(
              delay: const Duration(milliseconds: 260),
              child: _HomeInsightCard(
                title: 'Quick weather',
                loading: _loading && _weather == null,
                child: _weather == null
                    ? const Text('Weather data is loading...')
                    : Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _HomeMetric(
                            label: 'Temp',
                            value: '${_weather!.temperature.toStringAsFixed(1)}C',
                          ),
                          _HomeMetric(
                            label: 'Humidity',
                            value: '${_weather!.humidity.toStringAsFixed(0)}%',
                          ),
                          _HomeMetric(
                            label: 'Wind',
                            value: '${_weather!.wind.toStringAsFixed(0)} km/h',
                          ),
                          _HomeMetric(
                            label: 'Rain',
                            value: '${_weather!.rainToday.toStringAsFixed(1)} mm',
                          ),
                          _HomeMetric(
                            label: 'Tomorrow max',
                            value: '${_weather!.tomorrowMax.toStringAsFixed(0)}C',
                          ),
                          _HomeMetric(
                            label: 'Rain chance',
                            value: '${_weather!.rainChance.toStringAsFixed(0)}%',
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 16),
            DelayedReveal(
              delay: const Duration(milliseconds: 320),
              child: _HomeInsightCard(
                title: 'Saved mandi prices',
                loading: _loading && _marketHighlights.isEmpty,
                child: _marketError != null
                    ? Text(
                        _marketError!,
                        style: TextStyle(color: scheme.error),
                      )
                    : _marketHighlights.isEmpty
                        ? const Text(
                            'Your saved watchlist is empty. Add commodities in the market tab.',
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_marketPreferences.state} · ${_marketPreferences.district} · ${MarketDataService.formatArrivalDate(_marketPreferences.date)}',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: scheme.onSurface
                                          .withValues(alpha: 0.65),
                                    ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _marketPreferences.selectedCommodities
                                    .take(5)
                                    .map((item) => Chip(label: Text(item)))
                                    .toList(),
                              ),
                              const SizedBox(height: 12),
                              ..._marketHighlights.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _SavedCommodityTile(record: item),
                                ),
                              ),
                            ],
                          ),
              ),
            ),
            const SizedBox(height: 28),
            DelayedReveal(
              delay: const Duration(milliseconds: 380),
              child: const SectionHeader(
                title: 'Field Tools',
                subtitle: 'Everything you need, organized by task.',
              ),
            ),
            const SizedBox(height: 16),
            DelayedReveal(
              delay: const Duration(milliseconds: 420),
              child: FeatureCard(
                icon: Icons.local_florist_rounded,
                title: 'Crop Disease Detection',
                subtitle: 'Capture a leaf photo and get ranked predictions.',
                accent: scheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            DelayedReveal(
              delay: const Duration(milliseconds: 480),
              child: FeatureCard(
                icon: Icons.smart_toy_rounded,
                title: 'AI Agronomy Chat',
                subtitle:
                    'Ask for treatment steps, fertilizer plans, and alerts.',
                accent: scheme.tertiary,
              ),
            ),
            const SizedBox(height: 12),
            DelayedReveal(
              delay: const Duration(milliseconds: 540),
              child: FeatureCard(
                icon: Icons.storefront_rounded,
                title: 'Market Prices',
                subtitle: 'Saved commodities and daily mandi prices.',
                accent: scheme.secondary,
              ),
            ),
            const SizedBox(height: 12),
            DelayedReveal(
              delay: const Duration(milliseconds: 600),
              child: FeatureCard(
                icon: Icons.cloud_outlined,
                title: 'Weather Recommendation',
                subtitle: 'Plan spraying and harvest windows with confidence.',
                accent: scheme.primary.withValues(alpha: 0.8),
              ),
            ),
            const SizedBox(height: 12),
            DelayedReveal(
              delay: const Duration(milliseconds: 660),
              child: FeatureCard(
                icon: Icons.agriculture_rounded,
                title: 'Equipment Renting',
                subtitle:
                    'Browse tractors, sprayers, and harvesters on demand.',
                accent: scheme.tertiary.withValues(alpha: 0.9),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: const TextStyle(color: Colors.white)),
    );
  }
}

class _SavedCommodityTile extends StatelessWidget {
  const _SavedCommodityTile({required this.record});

  final MarketPriceRecord record;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.commodity,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${record.market} · ${record.variety}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          Text(
            '₹${record.modalPrice.toStringAsFixed(0)}',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeInsightCard extends StatelessWidget {
  const _HomeInsightCard({
    required this.title,
    required this.loading,
    required this.child,
  });

  final String title;
  final bool loading;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          if (loading)
            const Center(child: CircularProgressIndicator())
          else
            child,
        ],
      ),
    );
  }
}

class _HomeMetric extends StatelessWidget {
  const _HomeMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeWeather {
  const _HomeWeather({
    required this.temperature,
    required this.humidity,
    required this.wind,
    required this.rainToday,
    required this.tomorrowMax,
    required this.rainChance,
  });

  final double temperature;
  final double humidity;
  final double wind;
  final double rainToday;
  final double tomorrowMax;
  final double rainChance;

  factory _HomeWeather.fromJson(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>;
    final daily = json['daily'] as Map<String, dynamic>;
    final precipitation = (daily['precipitation_sum'] as List<dynamic>)
        .map((value) => (value as num).toDouble())
        .toList();
    final maxTemps = (daily['temperature_2m_max'] as List<dynamic>)
        .map((value) => (value as num).toDouble())
        .toList();
    final rainChance = (daily['precipitation_probability_max'] as List<dynamic>)
        .map((value) => (value as num).toDouble())
        .toList();

    return _HomeWeather(
      temperature: (current['temperature_2m'] as num).toDouble(),
      humidity: (current['relative_humidity_2m'] as num).toDouble(),
      wind: (current['wind_speed_10m'] as num).toDouble(),
      rainToday: precipitation.isEmpty ? 0 : precipitation.first,
      tomorrowMax: maxTemps.length > 1 ? maxTemps[1] : maxTemps.firstOrZero,
      rainChance: rainChance.length > 1 ? rainChance[1] : rainChance.firstOrZero,
    );
  }
}

extension on List<double> {
  double get firstOrZero => isEmpty ? 0 : first;
}
