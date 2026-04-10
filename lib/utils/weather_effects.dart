import 'package:flutter/material.dart';

/// Rain particle animation for rainy conditions
class RainAnimation extends StatefulWidget {
  final double rainAmount; // mm of rain
  final Duration duration;

  const RainAnimation({
    required this.rainAmount,
    this.duration = const Duration(seconds: 2),
  });

  @override
  State<RainAnimation> createState() => _RainAnimationState();
}

class _RainAnimationState extends State<RainAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: widget.duration, vsync: this)
      ..repeat();
  }

  @override
  Widget build(BuildContext context) {
    final particleCount = (widget.rainAmount * 3).toInt().clamp(1, 30);
    
    return SizedBox(
      height: 120,
      width: double.infinity,
      child: CustomPaint(
        painter: RainPainter(
          animationValue: _controller.value,
          particleCount: particleCount,
          intensity: (widget.rainAmount / 50).clamp(0, 1),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

class RainPainter extends CustomPainter {
  final double animationValue;
  final int particleCount;
  final double intensity;

  RainPainter({
    required this.animationValue,
    required this.particleCount,
    required this.intensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blue.withValues(alpha: 0.6 * intensity)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < particleCount; i++) {
      final seed = i.toDouble();
      final randomX = (seed * 73.0) % size.width;
      final randomDelay = (seed * 0.1) % 1;
      final currentY = ((animationValue + randomDelay) % 1.0) * size.height;

      final x = randomX.toDouble();
      final y = currentY.toDouble();
      final nextY = (currentY + 8).toDouble();

      if (y < size.height && y >= 0) {
        canvas.drawLine(Offset(x, y), Offset(x - 2, nextY), paint);
      }
    }
  }

  @override
  bool shouldRepaint(RainPainter oldDelegate) => true;
}

/// Wind swaying animation
class WindAnimation extends StatefulWidget {
  final double windSpeed; // km/h
  final Duration duration;

  const WindAnimation({
    required this.windSpeed,
    this.duration = const Duration(seconds: 3),
  });

  @override
  State<WindAnimation> createState() => _WindAnimationState();
}

class _WindAnimationState extends State<WindAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(duration: widget.duration, vsync: this)
      ..repeat(reverse: true);
    
    final maxSway = (widget.windSpeed / 50).clamp(0.0, 1.0) * 15;
    _animation = Tween<double>(begin: -maxSway, end: maxSway).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(_animation.value, 0),
      child: customWindIcon(context),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}

Widget customWindIcon(BuildContext context) {
  return Icon(
    Icons.air_rounded,
    color: Colors.cyan,
    size: 32,
  );
}

/// Temperature gradient indicator
class TemperatureGradient extends StatelessWidget {
  final double temperature;
  final double minTemp;
  final double maxTemp;

  const TemperatureGradient({
    required this.temperature,
    required this.minTemp,
    required this.maxTemp,
  });

  Color _getTemperatureColor(double temp) {
    if (temp <= 10) return Colors.blue; // Cold
    if (temp <= 15) return Colors.cyan;
    if (temp <= 20) return Colors.green; // Cool
    if (temp <= 25) return Colors.yellow; // Warm
    if (temp <= 30) return Colors.orange; // Hot
    return Colors.red; // Very hot
  }

  @override
  Widget build(BuildContext context) {
    final tempRange = maxTemp - minTemp;
    final normalizedTemp = tempRange > 0
        ? ((temperature - minTemp) / tempRange).clamp(0.0, 1.0)
        : 0.5;
    final color = _getTemperatureColor(temperature);

    return Column(
      children: [
        Container(
          height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            gradient: LinearGradient(
              colors: [Colors.blue, Colors.green, Colors.orange, Colors.red],
              stops: const [0, 0.33, 0.66, 1],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                left: (normalizedTemp * 100).toDouble(),
                child: Transform.translate(
                  offset: const Offset(-6, -3),
                  child: Container(
                    width: 12,
                    height: 14,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: [
                        BoxShadow(
                          color: color.withValues(alpha: 0.5),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${minTemp.toStringAsFixed(0)}°',
              style: Theme.of(context).textTheme.labelSmall,
            ),
            Text(
              '${temperature.toStringAsFixed(1)}°',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            Text(
              '${maxTemp.toStringAsFixed(0)}°',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ],
    );
  }
}

/// Weather condition illustration
class WeatherIllustration extends StatelessWidget {
  final double temperature;
  final double rainChance;
  final double windSpeed;
  final double rainAmount;

  const WeatherIllustration({
    required this.temperature,
    required this.rainChance,
    required this.windSpeed,
    required this.rainAmount,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    
    // Determine primary weather condition
    bool isRainy = rainChance > 60 || rainAmount > 5;
    bool isWindy = windSpeed > 25;
    bool isCold = temperature < 10;
    bool isHot = temperature > 30;

    // Choose illustration based on conditions
    IconData mainIcon = Icons.sunny;
    Color iconColor = Colors.orange;

    if (isRainy) {
      mainIcon = Icons.cloud_queue_rounded;
      iconColor = Colors.blue;
    } else if (isHot) {
      mainIcon = Icons.wb_sunny_rounded;
      iconColor = Colors.amber;
    } else if (isCold) {
      mainIcon = Icons.cloud_rounded;
      iconColor = Colors.cyan;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(mainIcon, size: 48, color: iconColor),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${temperature.toStringAsFixed(1)}°C',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      _getWeatherDescription(temperature, rainChance, windSpeed),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurface.withValues(alpha: 0.7),
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isRainy) ...[
            const Divider(),
            const SizedBox(height: 12),
            RainAnimation(rainAmount: rainAmount),
          ],
          if (isWindy) ...[
            const SizedBox(height: 12),
            if (!isRainy) const Divider(),
            const SizedBox(height: 12),
            Row(
              children: [
                WindAnimation(windSpeed: windSpeed),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Strong Wind',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      Text(
                        '${windSpeed.toStringAsFixed(0)} km/h',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _getWeatherDescription(double temp, double rain, double wind) {
    if (rain > 60) {
      return '☔ Heavy rain likely';
    } else if (rain > 30) {
      return '🌧️ Light rain possible';
    } else if (wind > 25) {
      return '💨 Strong winds - care with spraying';
    } else if (temp > 30) {
      return '☀️ Hot - irrigate early morning';
    } else if (temp < 10) {
      return '❄️ Cold - frost risk possible';
    } else {
      return '🌤️ Favorable conditions';
    }
  }
}

/// Animated weather warning badge
class WeatherWarning extends StatefulWidget {
  final double temperature;
  final double rainChance;
  final double windSpeed;

  const WeatherWarning({
    required this.temperature,
    required this.rainChance,
    required this.windSpeed,
  });

  @override
  State<WeatherWarning> createState() => _WeatherWarningState();
}

class _WeatherWarningState extends State<WeatherWarning>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.rainChance > 70) {
      return ScaleTransition(
        scale: _animation,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.warning_rounded, size: 16, color: Colors.blue),
              const SizedBox(width: 8),
              Text(
                'Rain Alert',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Colors.blue,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      );
    } else if (widget.windSpeed > 25) {
      return ScaleTransition(
        scale: _animation,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.orange.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.orange, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.warning_rounded, size: 16, color: Colors.orange),
              const SizedBox(width: 8),
              Text(
                'Wind Alert',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Colors.orange,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      );
    } else if (widget.temperature < 5) {
      return ScaleTransition(
        scale: _animation,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.cyan.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.cyan, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.warning_rounded, size: 16, color: Colors.cyan),
              const SizedBox(width: 8),
              Text(
                'Frost Risk',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Colors.cyan,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
}
