import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../widgets/app_background.dart';
import '../widgets/section_header.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  static const double _latitude = 52.52;
  static const double _longitude = 13.41;

  bool _loading = true;
  String? _error;
  _WeatherData? _data;

  @override
  void initState() {
    super.initState();
    _fetchWeather();
  }

  Future<void> _fetchWeather() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': _latitude.toString(),
        'longitude': _longitude.toString(),
        'timezone': 'auto',
        'temperature_unit': 'celsius',
        'wind_speed_unit': 'kmh',
        'precipitation_unit': 'mm',
        'current':
            'temperature_2m,relative_humidity_2m,apparent_temperature,precipitation,wind_speed_10m,wind_gusts_10m,weather_code',
        'hourly':
            'temperature_2m,relative_humidity_2m,wind_speed_10m,precipitation,precipitation_probability,rain,showers,snowfall,soil_moisture_0_1cm,soil_temperature_0cm',
        'daily':
            'temperature_2m_max,temperature_2m_min,precipitation_sum,precipitation_hours,rain_sum,snowfall_sum,wind_gusts_10m_max,uv_index_max,et0_fao_evapotranspiration,sunrise,sunset',
      });

      final response = await http.get(uri);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Weather API error ${response.statusCode}');
      }

      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      setState(() {
        _data = _WeatherData.fromJson(payload);
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
      });
    } finally {
      setState(() {
        _loading = false;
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
            const SectionHeader(
              title: 'Weather & Field Conditions',
              subtitle: 'Soil, rain, wind, and spray timing indicators.',
            ),
            const SizedBox(height: 16),
            if (_loading)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: CircularProgressIndicator(
                    color: scheme.primary,
                  ),
                ),
              )
            else if (_error != null)
              Container(
                padding: const EdgeInsets.all(16),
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
                      _error!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.error,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _fetchWeather,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Try again'),
                    ),
                  ],
                ),
              )
            else if (_data != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Current conditions',
                                style: Theme.of(
                                  context,
                                ).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                            IconButton(
                              onPressed: _fetchWeather,
                              icon: const Icon(Icons.refresh_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _MetricTile(
                              label: 'Temperature',
                              value:
                                  '${_data!.current.temperature.toStringAsFixed(1)}${_data!.currentUnits.temperature}',
                            ),
                            _MetricTile(
                              label: 'Feels like',
                              value:
                                  '${_data!.current.apparentTemperature.toStringAsFixed(1)}${_data!.currentUnits.temperature}',
                            ),
                            _MetricTile(
                              label: 'Humidity',
                              value:
                                  '${_data!.current.humidity.toStringAsFixed(0)}${_data!.currentUnits.humidity}',
                            ),
                            _MetricTile(
                              label: 'Wind',
                              value:
                                  '${_data!.current.windSpeed.toStringAsFixed(0)} ${_data!.currentUnits.windSpeed}',
                            ),
                            _MetricTile(
                              label: 'Gusts',
                              value:
                                  '${_data!.current.windGusts.toStringAsFixed(0)} ${_data!.currentUnits.windSpeed}',
                            ),
                            _MetricTile(
                              label: 'Precipitation',
                              value:
                                  '${_data!.current.precipitation.toStringAsFixed(1)} ${_data!.currentUnits.precipitation}',
                            ),
                          ],
                        ),
                      ],
                    ),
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
                          'Soil & rain',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _MetricTile(
                              label: 'Soil moisture (0-1cm)',
                              value:
                                  '${(_data!.hourly.first.soilMoisture * 100).toStringAsFixed(0)}%',
                            ),
                            _MetricTile(
                              label: 'Soil temp (0cm)',
                              value:
                                  '${_data!.hourly.first.soilTemperature.toStringAsFixed(1)}${_data!.hourlyUnits.soilTemperature}',
                            ),
                            _MetricTile(
                              label: 'Rainfall',
                              value:
                                  '${_data!.hourly.first.rain.toStringAsFixed(1)} ${_data!.hourlyUnits.rain}',
                            ),
                            _MetricTile(
                              label: 'Snowfall',
                              value:
                                  '${_data!.hourly.first.snowfall.toStringAsFixed(1)} ${_data!.hourlyUnits.snowfall}',
                            ),
                            _MetricTile(
                              label: 'Precip chance',
                              value:
                                  '${_data!.hourly.first.precipitationProbability.toStringAsFixed(0)}%',
                            ),
                          ],
                        ),
                      ],
                    ),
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
                          'Next 8 hours',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 12),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _data!.hourly
                                .take(8)
                                .map(
                                  (hour) => Padding(
                                    padding: const EdgeInsets.only(right: 12),
                                    child: _HourlyTile(hour: hour, units: _data!.hourlyUnits),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ],
                    ),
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
                          'Daily outlook',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 12),
                        Column(
                          children: _data!.daily
                              .take(5)
                              .map(
                                (day) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _DailyTile(day: day, units: _data!.dailyUnits),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ),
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
        color: scheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: scheme.onSurface.withOpacity(0.65),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _HourlyTile extends StatelessWidget {
  const _HourlyTile({required this.hour, required this.units});

  final _HourlyEntry hour;
  final _HourlyUnits units;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final timeLabel = '${hour.time.hour.toString().padLeft(2, '0')}:00';
    return Container(
      width: 140,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceVariant.withOpacity(0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            timeLabel,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: scheme.onSurface.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${hour.temperature.toStringAsFixed(0)}${units.temperature}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Rain ${hour.precipitation.toStringAsFixed(1)} ${units.precipitation}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text(
            'Wind ${hour.windSpeed.toStringAsFixed(0)} ${units.windSpeed}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          Text(
            'RH ${hour.humidity.toStringAsFixed(0)}${units.humidity}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _DailyTile extends StatelessWidget {
  const _DailyTile({required this.day, required this.units});

  final _DailyEntry day;
  final _DailyUnits units;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = '${day.time.month}/${day.time.day}';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceVariant.withOpacity(0.55),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.onSurface.withOpacity(0.6),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Max ${day.tempMax.toStringAsFixed(0)}${units.temperature} / Min ${day.tempMin.toStringAsFixed(0)}${units.temperature}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  'Rain ${day.rainSum.toStringAsFixed(1)} ${units.rain} · Snow ${day.snowfallSum.toStringAsFixed(1)} ${units.snowfall}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'UV ${day.uvIndexMax.toStringAsFixed(0)}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Gust ${day.windGustMax.toStringAsFixed(0)} ${units.windSpeed}',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WeatherData {
  const _WeatherData({
    required this.current,
    required this.currentUnits,
    required this.hourly,
    required this.hourlyUnits,
    required this.daily,
    required this.dailyUnits,
  });

  final _CurrentWeather current;
  final _CurrentUnits currentUnits;
  final List<_HourlyEntry> hourly;
  final _HourlyUnits hourlyUnits;
  final List<_DailyEntry> daily;
  final _DailyUnits dailyUnits;

  factory _WeatherData.fromJson(Map<String, dynamic> json) {
    final current = json['current'] as Map<String, dynamic>;
    final currentUnits = json['current_units'] as Map<String, dynamic>;
    final hourly = json['hourly'] as Map<String, dynamic>;
    final hourlyUnits = json['hourly_units'] as Map<String, dynamic>;
    final daily = json['daily'] as Map<String, dynamic>;
    final dailyUnits = json['daily_units'] as Map<String, dynamic>;

    return _WeatherData(
      current: _CurrentWeather(
        time: DateTime.parse(current['time'] as String),
        temperature: (current['temperature_2m'] as num).toDouble(),
        humidity: (current['relative_humidity_2m'] as num).toDouble(),
        apparentTemperature: (current['apparent_temperature'] as num).toDouble(),
        precipitation: (current['precipitation'] as num).toDouble(),
        windSpeed: (current['wind_speed_10m'] as num).toDouble(),
        windGusts: (current['wind_gusts_10m'] as num).toDouble(),
      ),
      currentUnits: _CurrentUnits(
        temperature: currentUnits['temperature_2m'] as String,
        humidity: currentUnits['relative_humidity_2m'] as String,
        windSpeed: currentUnits['wind_speed_10m'] as String,
        precipitation: currentUnits['precipitation'] as String,
      ),
      hourly: _HourlyEntry.fromJson(hourly),
      hourlyUnits: _HourlyUnits(
        temperature: hourlyUnits['temperature_2m'] as String,
        humidity: hourlyUnits['relative_humidity_2m'] as String,
        windSpeed: hourlyUnits['wind_speed_10m'] as String,
        precipitation: hourlyUnits['precipitation'] as String,
        rain: hourlyUnits['rain'] as String,
        snowfall: hourlyUnits['snowfall'] as String,
        soilTemperature: hourlyUnits['soil_temperature_0cm'] as String,
      ),
      daily: _DailyEntry.fromJson(daily),
      dailyUnits: _DailyUnits(
        temperature: dailyUnits['temperature_2m_max'] as String,
        rain: dailyUnits['rain_sum'] as String,
        snowfall: dailyUnits['snowfall_sum'] as String,
        windSpeed: dailyUnits['wind_gusts_10m_max'] as String,
      ),
    );
  }
}

class _CurrentWeather {
  const _CurrentWeather({
    required this.time,
    required this.temperature,
    required this.humidity,
    required this.apparentTemperature,
    required this.precipitation,
    required this.windSpeed,
    required this.windGusts,
  });

  final DateTime time;
  final double temperature;
  final double humidity;
  final double apparentTemperature;
  final double precipitation;
  final double windSpeed;
  final double windGusts;
}

class _CurrentUnits {
  const _CurrentUnits({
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

class _HourlyEntry {
  const _HourlyEntry({
    required this.time,
    required this.temperature,
    required this.humidity,
    required this.windSpeed,
    required this.precipitation,
    required this.precipitationProbability,
    required this.rain,
    required this.snowfall,
    required this.soilMoisture,
    required this.soilTemperature,
  });

  final DateTime time;
  final double temperature;
  final double humidity;
  final double windSpeed;
  final double precipitation;
  final double precipitationProbability;
  final double rain;
  final double snowfall;
  final double soilMoisture;
  final double soilTemperature;

  static List<_HourlyEntry> fromJson(Map<String, dynamic> json) {
    final times = (json['time'] as List<dynamic>)
        .map((value) => DateTime.parse(value as String))
        .toList();
    final temperature = _toDoubleList(json['temperature_2m']);
    final humidity = _toDoubleList(json['relative_humidity_2m']);
    final wind = _toDoubleList(json['wind_speed_10m']);
    final precipitation = _toDoubleList(json['precipitation']);
    final precipitationProbability =
        _toDoubleList(json['precipitation_probability']);
    final rain = _toDoubleList(json['rain']);
    final snowfall = _toDoubleList(json['snowfall']);
    final soilMoisture = _toDoubleList(json['soil_moisture_0_1cm']);
    final soilTemperature = _toDoubleList(json['soil_temperature_0cm']);

    final entries = <_HourlyEntry>[];
    for (var i = 0; i < times.length; i++) {
      entries.add(
        _HourlyEntry(
          time: times[i],
          temperature: temperature[i],
          humidity: humidity[i],
          windSpeed: wind[i],
          precipitation: precipitation[i],
          precipitationProbability: precipitationProbability[i],
          rain: rain[i],
          snowfall: snowfall[i],
          soilMoisture: soilMoisture[i],
          soilTemperature: soilTemperature[i],
        ),
      );
    }
    return entries;
  }
}

class _HourlyUnits {
  const _HourlyUnits({
    required this.temperature,
    required this.humidity,
    required this.windSpeed,
    required this.precipitation,
    required this.rain,
    required this.snowfall,
    required this.soilTemperature,
  });

  final String temperature;
  final String humidity;
  final String windSpeed;
  final String precipitation;
  final String rain;
  final String snowfall;
  final String soilTemperature;
}

class _DailyEntry {
  const _DailyEntry({
    required this.time,
    required this.tempMax,
    required this.tempMin,
    required this.rainSum,
    required this.snowfallSum,
    required this.windGustMax,
    required this.uvIndexMax,
  });

  final DateTime time;
  final double tempMax;
  final double tempMin;
  final double rainSum;
  final double snowfallSum;
  final double windGustMax;
  final double uvIndexMax;

  static List<_DailyEntry> fromJson(Map<String, dynamic> json) {
    final times = (json['time'] as List<dynamic>)
        .map((value) => DateTime.parse(value as String))
        .toList();
    final tempMax = _toDoubleList(json['temperature_2m_max']);
    final tempMin = _toDoubleList(json['temperature_2m_min']);
    final rainSum = _toDoubleList(json['rain_sum']);
    final snowfallSum = _toDoubleList(json['snowfall_sum']);
    final windGustMax = _toDoubleList(json['wind_gusts_10m_max']);
    final uvIndexMax = _toDoubleList(json['uv_index_max']);

    final entries = <_DailyEntry>[];
    for (var i = 0; i < times.length; i++) {
      entries.add(
        _DailyEntry(
          time: times[i],
          tempMax: tempMax[i],
          tempMin: tempMin[i],
          rainSum: rainSum[i],
          snowfallSum: snowfallSum[i],
          windGustMax: windGustMax[i],
          uvIndexMax: uvIndexMax[i],
        ),
      );
    }
    return entries;
  }
}

class _DailyUnits {
  const _DailyUnits({
    required this.temperature,
    required this.rain,
    required this.snowfall,
    required this.windSpeed,
  });

  final String temperature;
  final String rain;
  final String snowfall;
  final String windSpeed;
}

List<double> _toDoubleList(dynamic values) {
  final list = values as List<dynamic>;
  return list.map((value) => (value as num).toDouble()).toList();
}
