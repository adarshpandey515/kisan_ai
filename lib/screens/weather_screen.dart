import 'dart:convert';
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

import '../widgets/app_background.dart';
import '../widgets/section_header.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  final TextEditingController _locationController = TextEditingController(
    text: 'Wardha',
  );

  bool _loading = true;
  bool _loadingAdvice = false;
  String? _error;
  String? _cropAdvice;
  _WeatherBundle? _bundle;

  @override
  void initState() {
    super.initState();
    _loadWeather();
  }

  @override
  void dispose() {
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _loadWeather([String? explicitQuery]) async {
    final query = (explicitQuery ?? _locationController.text).trim();
    if (query.isEmpty) {
      setState(() {
        _error = 'Enter a location to load weather insights.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _loadingAdvice = false;
      _error = null;
      _cropAdvice = null;
    });

    try {
      final location = await _fetchLocation(query);
      final bundle = await _fetchWeatherBundle(location);

      if (!mounted) return;
      setState(() {
        _bundle = bundle;
      });

      await _loadCropAdvice(bundle);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<_LocationResult> _fetchLocation(String query) async {
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': query,
      'count': '1',
      'language': 'en',
      'format': 'json',
    });

    final response = await http.get(uri);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Location lookup failed: ${response.statusCode}');
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final results = payload['results'] as List<dynamic>?;
    if (results == null || results.isEmpty) {
      throw Exception('No location found for "$query".');
    }

    return _LocationResult.fromJson(results.first as Map<String, dynamic>);
  }

  Future<_WeatherBundle> _fetchWeatherBundle(_LocationResult location) async {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': location.latitude.toString(),
      'longitude': location.longitude.toString(),
      'timezone': 'auto',
      'temperature_unit': 'celsius',
      'wind_speed_unit': 'kmh',
      'precipitation_unit': 'mm',
      'past_days': '14',
      'forecast_days': '16',
      'current':
          'temperature_2m,relative_humidity_2m,apparent_temperature,precipitation,wind_speed_10m,weather_code',
      'daily':
          'temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_probability_max,wind_speed_10m_max,weather_code',
    });

    final response = await http.get(uri);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Weather API failed: ${response.statusCode}');
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    return _WeatherBundle.fromJson(payload, location: location);
  }

  Future<void> _loadCropAdvice(_WeatherBundle bundle) async {
    final apiKey = dotenv.env['GROQ_API_KEY']?.trim() ?? '';
    if (apiKey.isEmpty) {
      setState(() {
        _cropAdvice = _fallbackCropAdvice(bundle);
      });
      return;
    }

    setState(() {
      _loadingAdvice = true;
    });

    try {
      final prompt = _buildWeatherPrompt(bundle);
      final response = await http.post(
        Uri.parse('https://api.groq.com/openai/v1/chat/completions'),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'qwen/qwen3-32b',
          'temperature': 0.3,
          'max_tokens': 400,
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are an agronomy weather analyst. Give practical crop guidance. Return plain text only. Do not use markdown asterisks.',
            },
            {'role': 'user', 'content': prompt},
          ],
        }),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Groq error ${response.statusCode}');
      }

      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      final choices = payload['choices'] as List<dynamic>?;
      final message = choices?.firstOrNull?['message'] as Map<String, dynamic>?;
      final content = message?['content'] as String?;

      if (!mounted) return;
      setState(() {
        _cropAdvice = _sanitizeModelText(content) ?? _fallbackCropAdvice(bundle);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _cropAdvice = _fallbackCropAdvice(bundle);
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingAdvice = false;
        });
      }
    }
  }

  String _buildWeatherPrompt(_WeatherBundle bundle) {
    final history = bundle.history;
    final forecast = bundle.forecast;
    final historyAvg = _average(history.map((entry) => entry.averageTemp));
    final forecastAvg = _average(forecast.map((entry) => entry.averageTemp));
    final historyRain = history.fold<double>(
      0,
      (sum, entry) => sum + entry.precipitationSum,
    );
    final forecastRain = forecast.fold<double>(
      0,
      (sum, entry) => sum + entry.precipitationSum,
    );

    return '''
Location: ${bundle.location.displayName}
Timezone: ${bundle.timezone}

Current weather:
- Temperature: ${bundle.current.temperature.toStringAsFixed(1)}${bundle.units.temperature}
- Feels like: ${bundle.current.apparentTemperature.toStringAsFixed(1)}${bundle.units.temperature}
- Humidity: ${bundle.current.humidity.toStringAsFixed(0)}${bundle.units.humidity}
- Wind: ${bundle.current.windSpeed.toStringAsFixed(0)} ${bundle.units.windSpeed}

Recent 14-day history:
- Average temperature: ${historyAvg.toStringAsFixed(1)}${bundle.units.temperature}
- Total precipitation: ${historyRain.toStringAsFixed(1)} ${bundle.units.precipitation}

Next 16-day forecast:
- Average temperature: ${forecastAvg.toStringAsFixed(1)}${bundle.units.temperature}
- Total precipitation: ${forecastRain.toStringAsFixed(1)} ${bundle.units.precipitation}

Give:
1. Three crops suited to this weather window.
2. Three risks farmers should watch.
3. Three practical actions for irrigation, spraying, or sowing.

Keep it concise and plain text. Avoid markdown and asterisks.
''';
  }

  String _fallbackCropAdvice(_WeatherBundle bundle) {
    final forecastAvg = _average(
      bundle.forecast.map((entry) => entry.averageTemp),
    );
    final totalRain = bundle.forecast.fold<double>(
      0,
      (sum, entry) => sum + entry.precipitationSum,
    );

    if (forecastAvg >= 24 && totalRain >= 25) {
      return 'Best fit crops: soybean, maize, pigeon pea.\n'
          'Watch for fungal pressure and waterlogging.\n'
          'Keep drainage clear, spray only during low-wind windows, and monitor leaf wetness daily.';
    }

    if (forecastAvg >= 18 && forecastAvg <= 30 && totalRain < 20) {
      return 'Best fit crops: cotton, groundnut, sorghum.\n'
          'Watch for moisture stress and heat spikes.\n'
          'Use early-morning irrigation, conserve soil moisture, and avoid midday spraying.';
    }

    return 'Best fit crops: chickpea, wheat, mustard.\n'
        'Watch for cool-night stress and uneven moisture.\n'
        'Plan irrigation by forecast rain, protect seedlings from sharp swings, and stagger nutrient application.';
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
            const SectionHeader(
              title: 'Weather Intelligence',
              subtitle:
                  'Open-Meteo location lookup, recent history, forecast charts, and crop guidance.',
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Find a place',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _locationController,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (value) => _loadWeather(value),
                          decoration: const InputDecoration(
                            hintText: 'Search city or district',
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton.filled(
                        onPressed: _loading ? null : () => _loadWeather(),
                        icon: const Icon(Icons.search_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (_loading)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: CircularProgressIndicator(color: scheme.primary),
                ),
              )
            else if (_error != null)
              _ErrorCard(error: _error!, onRetry: _loadWeather)
            else if (_bundle != null) ...[
              _LocationCard(location: _bundle!.location, timezone: _bundle!.timezone),
              const SizedBox(height: 18),
              _CurrentConditionsCard(bundle: _bundle!),
              const SizedBox(height: 18),
              _ForecastSummaryCard(bundle: _bundle!),
              const SizedBox(height: 18),
              _ChartCard(
                title: 'Recent temperature',
                subtitle: 'Last 7 days average temperature',
                child: _TemperatureChart(
                  entries: _bundle!.history.takeLast(7),
                  unit: _bundle!.units.temperature,
                ),
              ),
              const SizedBox(height: 18),
              _ChartCard(
                title: 'Upcoming temperature',
                subtitle: 'Next 7 days average temperature',
                child: _TemperatureChart(
                  entries: _bundle!.forecast.take(7).toList(),
                  unit: _bundle!.units.temperature,
                ),
              ),
              const SizedBox(height: 18),
              _ChartCard(
                title: 'Rain trend',
                subtitle: 'Next 7 days rainfall for mobile view',
                child: _RainChart(
                  entries: _bundle!.forecast.take(7).toList(),
                  unit: _bundle!.units.precipitation,
                ),
              ),
              const SizedBox(height: 18),
              _ChartCard(
                title: 'Wind trend',
                subtitle: 'Next 7 days wind speed outlook',
                child: _WindChart(
                  entries: _bundle!.forecast.take(7).toList(),
                  unit: _bundle!.units.windSpeed,
                ),
              ),
              const SizedBox(height: 18),
              _DailyStripCard(
                title: 'Recent field history',
                subtitle: 'The last 7 days from Open-Meteo',
                entries: _bundle!.history.takeLast(7),
                units: _bundle!.units,
              ),
              const SizedBox(height: 18),
              _DailyStripCard(
                title: 'Upcoming forecast',
                subtitle: 'Next 7 days from Open-Meteo',
                entries: _bundle!.forecast.take(7).toList(),
                units: _bundle!.units,
              ),
              const SizedBox(height: 18),
              _AdviceCard(
                loading: _loadingAdvice,
                text: _cropAdvice,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.error, required this.onRetry});

  final String error;
  final VoidCallback onRetry;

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
            'Unable to load weather',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: scheme.error),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.location, required this.timezone});

  final _LocationResult location;
  final String timezone;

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
            location.displayName,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'Lat ${location.latitude.toStringAsFixed(2)}, Lon ${location.longitude.toStringAsFixed(2)}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text(
            'Timezone: $timezone',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _CurrentConditionsCard extends StatelessWidget {
  const _CurrentConditionsCard({required this.bundle});

  final _WeatherBundle bundle;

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
            'Current conditions',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _MetricTile(
                label: 'Temperature',
                value:
                    '${bundle.current.temperature.toStringAsFixed(1)}${bundle.units.temperature}',
              ),
              _MetricTile(
                label: 'Feels like',
                value:
                    '${bundle.current.apparentTemperature.toStringAsFixed(1)}${bundle.units.temperature}',
              ),
              _MetricTile(
                label: 'Humidity',
                value:
                    '${bundle.current.humidity.toStringAsFixed(0)}${bundle.units.humidity}',
              ),
              _MetricTile(
                label: 'Wind',
                value:
                    '${bundle.current.windSpeed.toStringAsFixed(0)} ${bundle.units.windSpeed}',
              ),
              _MetricTile(
                label: 'Rain now',
                value:
                    '${bundle.current.precipitation.toStringAsFixed(1)} ${bundle.units.precipitation}',
              ),
              _MetricTile(
                label: 'Code',
                value: bundle.current.weatherCode.toString(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ForecastSummaryCard extends StatelessWidget {
  const _ForecastSummaryCard({required this.bundle});

  final _WeatherBundle bundle;

  @override
  Widget build(BuildContext context) {
    final historyAvg = _average(bundle.history.map((entry) => entry.averageTemp));
    final forecastAvg = _average(
      bundle.forecast.map((entry) => entry.averageTemp),
    );
    final historyRain = bundle.history.fold<double>(
      0,
      (sum, entry) => sum + entry.precipitationSum,
    );
    final forecastRain = bundle.forecast.fold<double>(
      0,
      (sum, entry) => sum + entry.precipitationSum,
    );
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
            'Field planning summary',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _MetricTile(
                label: 'History avg temp',
                value: '${historyAvg.toStringAsFixed(1)}${bundle.units.temperature}',
              ),
              _MetricTile(
                label: 'History rain',
                value:
                    '${historyRain.toStringAsFixed(1)} ${bundle.units.precipitation}',
              ),
              _MetricTile(
                label: 'Forecast avg temp',
                value:
                    '${forecastAvg.toStringAsFixed(1)}${bundle.units.temperature}',
              ),
              _MetricTile(
                label: 'Forecast rain',
                value:
                    '${forecastRain.toStringAsFixed(1)} ${bundle.units.precipitation}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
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
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          SizedBox(height: 220, child: child),
        ],
      ),
    );
  }
}

class _TemperatureChart extends StatelessWidget {
  const _TemperatureChart({required this.entries, required this.unit});

  final List<_DailyWeather> entries;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[];
    for (var i = 0; i < entries.length; i++) {
      spots.add(FlSpot(i.toDouble(), entries[i].averageTemp));
    }

    final minY = entries.map((entry) => entry.minTemp).reduce(math.min) - 2;
    final maxY = entries.map((entry) => entry.maxTemp).reduce(math.max) + 2;
    final scheme = Theme.of(context).colorScheme;

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        gridData: const FlGridData(show: true),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 5,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= entries.length) {
                  return const SizedBox.shrink();
                }
                final date = entries[index].date;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${date.month}/${date.day}',
                    style: const TextStyle(fontSize: 10),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) => Text(
                '${value.toStringAsFixed(0)}$unit',
                style: const TextStyle(fontSize: 10),
              ),
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            barWidth: 3,
            color: scheme.primary,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: scheme.primary.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

class _RainChart extends StatelessWidget {
  const _RainChart({required this.entries, required this.unit});

  final List<_DailyWeather> entries;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        gridData: const FlGridData(show: true),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= entries.length) {
                  return const SizedBox.shrink();
                }
                final date = entries[index].date;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${date.day}/${date.month}',
                    style: const TextStyle(fontSize: 10),
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 34,
              getTitlesWidget: (value, meta) => Text(
                value.toStringAsFixed(0),
                style: const TextStyle(fontSize: 10),
              ),
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < entries.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: entries[i].precipitationSum,
                  width: 9,
                  borderRadius: BorderRadius.circular(4),
                  color: scheme.secondary,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _WindChart extends StatelessWidget {
  const _WindChart({required this.entries, required this.unit});

  final List<_DailyWeather> entries;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: true),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= entries.length) {
                  return const SizedBox.shrink();
                }
                final date = entries[index].date;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('${date.day}/${date.month}', style: const TextStyle(fontSize: 10)),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 34,
              getTitlesWidget: (value, meta) => Text(
                value.toStringAsFixed(0),
                style: const TextStyle(fontSize: 10),
              ),
            ),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < entries.length; i++)
                FlSpot(i.toDouble(), entries[i].windSpeedMax),
            ],
            isCurved: true,
            barWidth: 3,
            color: scheme.tertiary,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: scheme.tertiary.withValues(alpha: 0.12),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyStripCard extends StatelessWidget {
  const _DailyStripCard({
    required this.title,
    required this.subtitle,
    required this.entries,
    required this.units,
  });

  final String title;
  final String subtitle;
  final List<_DailyWeather> entries;
  final _WeatherUnits units;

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
          const SizedBox(height: 6),
          Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: entries
                  .map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Container(
                        width: 156,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${entry.date.day}/${entry.date.month}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'High ${entry.maxTemp.toStringAsFixed(0)}${units.temperature}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              'Low ${entry.minTemp.toStringAsFixed(0)}${units.temperature}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              'Rain ${entry.precipitationSum.toStringAsFixed(1)} ${units.precipitation}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              'Prob ${entry.precipitationProbability.toStringAsFixed(0)}%',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              'Wind ${entry.windSpeedMax.toStringAsFixed(0)} ${units.windSpeed}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdviceCard extends StatelessWidget {
  const _AdviceCard({required this.loading, required this.text});

  final bool loading;
  final String? text;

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
            'Crop suitability',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            Text(
              text ?? 'No advisory available yet.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.label, required this.value});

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
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.68),
                ),
          ),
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

class _WeatherBundle {
  const _WeatherBundle({
    required this.location,
    required this.timezone,
    required this.current,
    required this.units,
    required this.combined,
  });

  final _LocationResult location;
  final String timezone;
  final _CurrentWeather current;
  final _WeatherUnits units;
  final List<_DailyWeather> combined;

  List<_DailyWeather> get history {
    final today = DateTime.now();
    final startOfToday = DateTime(today.year, today.month, today.day);
    return combined.where((entry) => entry.date.isBefore(startOfToday)).toList();
  }

  List<_DailyWeather> get forecast {
    final today = DateTime.now();
    final startOfToday = DateTime(today.year, today.month, today.day);
    return combined
        .where((entry) => !entry.date.isBefore(startOfToday))
        .toList();
  }

  factory _WeatherBundle.fromJson(
    Map<String, dynamic> json, {
    required _LocationResult location,
  }) {
    final current = json['current'] as Map<String, dynamic>;
    final currentUnits = json['current_units'] as Map<String, dynamic>;
    final daily = json['daily'] as Map<String, dynamic>;

    return _WeatherBundle(
      location: location,
      timezone: json['timezone'] as String? ?? location.timezone ?? 'auto',
      current: _CurrentWeather(
        temperature: (current['temperature_2m'] as num).toDouble(),
        humidity: (current['relative_humidity_2m'] as num).toDouble(),
        apparentTemperature: (current['apparent_temperature'] as num).toDouble(),
        precipitation: (current['precipitation'] as num).toDouble(),
        windSpeed: (current['wind_speed_10m'] as num).toDouble(),
        weatherCode: (current['weather_code'] as num).toInt(),
      ),
      units: _WeatherUnits(
        temperature: currentUnits['temperature_2m'] as String,
        humidity: currentUnits['relative_humidity_2m'] as String,
        windSpeed: currentUnits['wind_speed_10m'] as String,
        precipitation: currentUnits['precipitation'] as String,
      ),
      combined: _DailyWeather.listFromJson(daily),
    );
  }
}

class _LocationResult {
  const _LocationResult({
    required this.name,
    required this.country,
    required this.admin1,
    required this.latitude,
    required this.longitude,
    required this.timezone,
  });

  final String name;
  final String country;
  final String admin1;
  final double latitude;
  final double longitude;
  final String? timezone;

  String get displayName {
    final region = admin1.isEmpty ? country : '$admin1, $country';
    return '$name, $region';
  }

  factory _LocationResult.fromJson(Map<String, dynamic> json) {
    return _LocationResult(
      name: json['name'] as String? ?? 'Unknown',
      country: json['country'] as String? ?? '',
      admin1: json['admin1'] as String? ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      timezone: json['timezone'] as String?,
    );
  }
}

class _CurrentWeather {
  const _CurrentWeather({
    required this.temperature,
    required this.humidity,
    required this.apparentTemperature,
    required this.precipitation,
    required this.windSpeed,
    required this.weatherCode,
  });

  final double temperature;
  final double humidity;
  final double apparentTemperature;
  final double precipitation;
  final double windSpeed;
  final int weatherCode;
}

class _WeatherUnits {
  const _WeatherUnits({
    required this.temperature,
    required this.humidity,
    required this.windSpeed,
    required this.precipitation,
  });

  final String temperature;
  final String humidity;
  final String windSpeed;
  final String precipitation;
}

class _DailyWeather {
  const _DailyWeather({
    required this.date,
    required this.maxTemp,
    required this.minTemp,
    required this.precipitationSum,
    required this.precipitationProbability,
    required this.windSpeedMax,
    required this.weatherCode,
  });

  final DateTime date;
  final double maxTemp;
  final double minTemp;
  final double precipitationSum;
  final double precipitationProbability;
  final double windSpeedMax;
  final int weatherCode;

  double get averageTemp => (maxTemp + minTemp) / 2;

  static List<_DailyWeather> listFromJson(Map<String, dynamic> json) {
    final time = (json['time'] as List<dynamic>)
        .map((value) => DateTime.parse(value as String))
        .toList();
    final maxTemp = _toDoubleList(json['temperature_2m_max']);
    final minTemp = _toDoubleList(json['temperature_2m_min']);
    final precipitation = _toDoubleList(json['precipitation_sum']);
    final probability = _toDoubleList(json['precipitation_probability_max']);
    final wind = _toDoubleList(json['wind_speed_10m_max']);
    final weatherCode = (json['weather_code'] as List<dynamic>)
        .map((value) => (value as num).toInt())
        .toList();

    return List<_DailyWeather>.generate(
      time.length,
      (index) => _DailyWeather(
        date: time[index],
        maxTemp: maxTemp[index],
        minTemp: minTemp[index],
        precipitationSum: precipitation[index],
        precipitationProbability: probability[index],
        windSpeedMax: wind[index],
        weatherCode: weatherCode[index],
      ),
    );
  }
}

List<double> _toDoubleList(dynamic values) {
  final list = values as List<dynamic>;
  return list.map((value) => (value as num).toDouble()).toList();
}

double _average(Iterable<double> values) {
  final list = values.toList();
  if (list.isEmpty) return 0;
  return list.fold<double>(0, (sum, value) => sum + value) / list.length;
}

String? _sanitizeModelText(String? text) {
  if (text == null) return null;
  return text
      .replaceAll(
        RegExp(r'<think\b[^>]*>.*?</think>', caseSensitive: false, dotAll: true),
        '',
      )
      .replaceAll(RegExp(r'</?think\b[^>]*>', caseSensitive: false), '')
      .replaceAll(RegExp(r'^\s*thinking[:\s-]*', caseSensitive: false), '')
      .replaceAll('*', '')
      .trim();
}

extension<T> on List<T> {
  T? get firstOrNull => isEmpty ? null : first;

  List<T> takeLast(int count) {
    if (count >= length) return List<T>.from(this);
    return sublist(length - count);
  }
}
