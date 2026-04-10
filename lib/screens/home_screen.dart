import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../services/farmer_settings_service.dart';
import '../services/language_provider.dart';
import '../services/market_data_service.dart';
import '../utils/home_animations.dart';
import '../utils/weather_effects.dart';
import '../widgets/app_background.dart';
import '../widgets/delayed_reveal.dart';
import '../widgets/feature_card.dart';
import '../widgets/section_header.dart';
import 'root_shell.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const double _latitude = 20.7453;
  static const double _longitude = 78.6022;

  _HomeWeather? _weather;
  MarketSnapshot? _marketSnapshot;
  bool _loading = true;
  String? _farmerName;

  @override
  void initState() {
    super.initState();
    _loadFarmerName();
    MarketDataService.marketPreferencesVersion.addListener(
      _handleMarketPreferenceChanged,
    );
    _loadHomeData();
  }

  Future<void> _loadFarmerName() async {
    final name = await FarmerSettingsService.getFarmerName();
    if (mounted) {
      setState(() {
        _farmerName = name;
      });
    }
  }

  @override
  void dispose() {
    MarketDataService.marketPreferencesVersion.removeListener(
      _handleMarketPreferenceChanged,
    );
    super.dispose();
  }

  void _handleMarketPreferenceChanged() {
    _loadMarketSnapshot();
  }

  Future<void> _loadHomeData() async {
    setState(() {
      _loading = true;
    });

    try {
      await _loadWeather();
      await _loadMarketSnapshot();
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
    try {
      final response = await http.get(uri);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return;
      }
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      if (!mounted) {
        return;
      }
      setState(() {
        _weather = _HomeWeather.fromJson(payload);
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _weather = null;
      });
    }
  }

  Future<void> _loadMarketSnapshot() async {
    try {
      final snapshot = await MarketDataService.loadSnapshot();
      if (!mounted) {
        return;
      }
      setState(() {
        _marketSnapshot = snapshot;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _marketSnapshot = null;
      });
    }
  }

  void _openSettingsDialog() {
    final nameController = TextEditingController(text: _farmerName ?? '');
    final languageProvider = Provider.of<LanguageProvider>(context, listen: false);
    final l10n = AppLocalizations.of(context)!;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.settings),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: 'Farmer Name',
                  hintText: 'Enter your name',
                  prefixIcon: const Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 24),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  l10n.selectLanguage,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final locale in languageProvider.supportedLocales)
                    ChoiceChip(
                      label: Text(languageProvider.getLanguageName(locale.languageCode)),
                      selected: languageProvider.languageCode == locale.languageCode,
                      onSelected: (selected) {
                        if (selected) {
                          languageProvider.setLanguage(locale.languageCode);
                          Navigator.pop(context);
                        }
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: Navigator.of(context).pop,
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              await FarmerSettingsService.saveFarmerName(nameController.text.trim());
              if (mounted) {
                setState(() {
                  _farmerName = nameController.text.trim();
                });
                Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return AppBackground(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: DelayedReveal(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.kisanAI,
                          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        if (_farmerName != null && _farmerName!.isNotEmpty)
                          Text(
                            '${l10n.welcomeBack}, ${_farmerName!}',
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                              color: scheme.onSurface.withValues(alpha: 0.7),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                IconButton.outlined(
                  onPressed: _openSettingsDialog,
                  icon: const Icon(Icons.settings_rounded),
                  tooltip: 'Settings',
                ),
              ],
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
                      '${l10n.welcomeBack}${_farmerName != null && _farmerName!.isNotEmpty ? ', ${_farmerName!}' : ', ${l10n.farmer}'}!',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.introMessage,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            DelayedReveal(
              delay: const Duration(milliseconds: 260),
              child: _HomeInsightCard(
                title: l10n.quickWeather,
                loading: _loading && _weather == null,
                child: _weather == null
                    ? Text(l10n.weatherLoading)
                    : Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _HomeMetric(
                            label: l10n.tempLabel,
                            value: '${_weather!.temperature.toStringAsFixed(1)}C',
                            icon: Icons.thermostat_rounded,
                            color: Colors.orange,
                          ),
                          _HomeMetric(
                            label: l10n.humidity,
                            value: '${_weather!.humidity.toStringAsFixed(0)}%',
                            icon: Icons.water_drop_rounded,
                            color: Colors.blue,
                          ),
                          _HomeMetric(
                            label: l10n.windSpeed,
                            value: '${_weather!.wind.toStringAsFixed(0)} km/h',
                            icon: Icons.air_rounded,
                            color: Colors.cyan,
                          ),
                          _HomeMetric(
                            label: l10n.rainLabel,
                            value: '${_weather!.rainToday.toStringAsFixed(1)} mm',
                            icon: Icons.cloud_queue_rounded,
                            color: Colors.blue,
                          ),
                          _HomeMetric(
                            label: l10n.tomorrowMax,
                            value: '${_weather!.tomorrowMax.toStringAsFixed(0)}C',
                            icon: Icons.calendar_today_rounded,
                            color: Colors.orange,
                          ),
                          _HomeMetric(
                            label: l10n.rainChance,
                            value: '${_weather!.rainChance.toStringAsFixed(0)}%',
                            icon: Icons.cloud_rounded,
                            color: Colors.cyan,
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 16),
            if (_weather != null)
              DelayedReveal(
                delay: const Duration(milliseconds: 290),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    WeatherWarning(
                      temperature: _weather!.temperature,
                      rainChance: _weather!.rainChance,
                      windSpeed: _weather!.wind,
                    ),
                    const SizedBox(height: 12),
                    WeatherIllustration(
                      temperature: _weather!.temperature,
                      rainChance: _weather!.rainChance,
                      windSpeed: _weather!.wind,
                      rainAmount: _weather!.rainToday,
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: TemperatureGradient(
                        temperature: _weather!.temperature,
                        minTemp: _weather!.tomorrowMin,
                        maxTemp: _weather!.tomorrowMax,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            DelayedReveal(
              delay: const Duration(milliseconds: 320),
              child: _HomeInsightCard(
                title: l10n.trackedMandiFilters,
                loading: _loading && _marketSnapshot == null,
                child: _buildMarketSummary(context),
              ),
            ),
            const SizedBox(height: 16),
            const SizedBox(height: 28),
            DelayedReveal(
              delay: const Duration(milliseconds: 380),
              child: SectionHeader(
                title: l10n.fieldTools,
                subtitle: l10n.quickAccess,
              ),
            ),
            const SizedBox(height: 16),
            DelayedReveal(
              delay: const Duration(milliseconds: 420),
              child: FeatureCard(
                icon: Icons.local_florist_rounded,
                title: l10n.cropDiseaseDetection,
                subtitle: l10n.captureLeafPhoto,
                accent: scheme.primary,
                onTap: () {
                  final rootShellState =
                      context.findAncestorStateOfType<RootShellState>();
                  rootShellState?.setTabIndex(1);
                },
              ),
            ),
            const SizedBox(height: 12),
            DelayedReveal(
              delay: const Duration(milliseconds: 480),
              child: FeatureCard(
                icon: Icons.smart_toy_rounded,
                title: l10n.aiAgronomyChat,
                subtitle: l10n.askForTreatment,
                accent: scheme.tertiary,
                onTap: () {
                  final rootShellState =
                      context.findAncestorStateOfType<RootShellState>();
                  rootShellState?.setTabIndex(2);
                },
              ),
            ),
            const SizedBox(height: 12),
            DelayedReveal(
              delay: const Duration(milliseconds: 540),
              child: FeatureCard(
                icon: Icons.storefront_rounded,
                title: l10n.marketPricesLabel,
                subtitle: l10n.savedCommodities,
                accent: scheme.secondary,
                onTap: () {
                  final rootShellState =
                      context.findAncestorStateOfType<RootShellState>();
                  rootShellState?.setTabIndex(3);
                },
              ),
            ),
            const SizedBox(height: 12),
            DelayedReveal(
              delay: const Duration(milliseconds: 600),
              child: FeatureCard(
                icon: Icons.cloud_outlined,
                title: l10n.weatherRecommendation,
                subtitle: l10n.planSpraying,
                accent: scheme.primary.withValues(alpha: 0.8),
                onTap: () {
                  final rootShellState =
                      context.findAncestorStateOfType<RootShellState>();
                  rootShellState?.setTabIndex(4);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMarketSummary(BuildContext context) {
    final snapshot = _marketSnapshot;
    if (snapshot == null) {
      return const Text(
        'Select state, district, and commodities in Market to see them here.',
      );
    }

    final hasLocation =
        snapshot.preferences.state.isNotEmpty && snapshot.preferences.district.isNotEmpty;
    final topCommodities = MarketDataService.selectTopCommodities(
      snapshot.watchlistRecords,
      snapshot.preferences.selectedCommodities,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          hasLocation
              ? '${snapshot.preferences.state} · ${snapshot.preferences.district}'
              : 'No market location selected yet.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
       
        const SizedBox(height: 12),
        if (!hasLocation)
          const Text('Open the Market tab, select filters, and tap Fetch prices.')
        else if (topCommodities.isEmpty)
          Text(
            'No saved price rows yet for ${MarketDataService.formatArrivalDate(snapshot.preferences.date)}.',
          )
        else
          Column(
            children: topCommodities
                .map(
                  (record) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _HomeMarketTile(record: record),
                  ),
                )
                .toList(),
          ),
      ],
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
  const _HomeMetric({
    required this.label,
    required this.value,
    this.icon,
    this.color,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bgColor = color?.withValues(alpha: 0.1) ?? scheme.primary.withValues(alpha: 0.08);
    final iconColor = color ?? scheme.primary;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: iconColor),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          AnimatedMetricValue(value: value),
        ],
      ),
    );
  }
}

class _HomeMarketTile extends StatelessWidget {
  const _HomeMarketTile({required this.record});

  final MarketPriceRecord record;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.secondary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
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
                  '${record.market} · ${record.arrivalDateLabel}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          AnimatedPriceTrend(
            price: record.modalPrice,
            previousPrice: record.modalPrice, // You can update this with actual previous price if available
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
    required this.tomorrowMin,
    required this.rainChance,
  });

  final double temperature;
  final double humidity;
  final double wind;
  final double rainToday;
  final double tomorrowMax;
  final double tomorrowMin;
  final double rainChance;

  factory _HomeWeather.fromJson(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>;
    final daily = json['daily'] as Map<String, dynamic>;
    
    final precipitation = ((daily['precipitation_sum'] as List<dynamic>?) ?? [])
        .map((value) => (value as num).toDouble())
        .toList();
    final maxTemps = ((daily['temperature_2m_max'] as List<dynamic>?) ?? [])
        .map((value) => (value as num).toDouble())
        .toList();
    final minTemps = ((daily['temperature_2m_min'] as List<dynamic>?) ?? [])
        .map((value) => (value as num).toDouble())
        .toList();
    final rainChance = ((daily['precipitation_probability_max'] as List<dynamic>?) ?? [])
        .map((value) => (value as num).toDouble())
        .toList();

    return _HomeWeather(
      temperature: (current['temperature_2m'] as num).toDouble(),
      humidity: (current['relative_humidity_2m'] as num).toDouble(),
      wind: (current['wind_speed_10m'] as num).toDouble(),
      rainToday: precipitation.isEmpty ? 0 : precipitation.first,
      tomorrowMax: maxTemps.length > 1 ? maxTemps[1] : maxTemps.firstOrZero,
      tomorrowMin: minTemps.length > 1 ? minTemps[1] : minTemps.firstOrZero,
      rainChance: rainChance.length > 1 ? rainChance[1] : rainChance.firstOrZero,
    );
  }
}

extension on List<double> {
  double get firstOrZero => isEmpty ? 0 : first;
}
