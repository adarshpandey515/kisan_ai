import 'package:flutter/material.dart';
import 'package:weather_icons/weather_icons.dart';

/// Get weather icon based on WMO weather code
/// Based on Open-Meteo WMO weather interpretation codes
IconData getWeatherIcon(int code) {
  switch (code) {
    case 0:
      return WeatherIcons.day_sunny;
    case 1 || 2:
      return WeatherIcons.day_cloudy;
    case 3:
      return WeatherIcons.cloud;
    case 45 || 48:
      return WeatherIcons.fog;
    case 51 || 53 || 55:
      return WeatherIcons.sprinkle;
    case 61 || 63 || 65:
      return WeatherIcons.rain;
    case 71 || 73 || 75:
      return WeatherIcons.snow;
    case 77:
      return WeatherIcons.snow;
    case 80 || 81 || 82:
      return WeatherIcons.showers;
    case 85 || 86:
      return WeatherIcons.snow;
    case 80:
      return WeatherIcons.rain_wind;
    default:
      return WeatherIcons.cloud;
  }
}

/// Get color based on weather code for visual indication
Color getWeatherColor(int code) {
  switch (code) {
    case 0:
      return Colors.orange; // Clear sky - sunny
    case 1 || 2:
      return Colors.amber; // Partly cloudy
    case 3:
      return Colors.grey; // Overcast
    case 45 || 48:
      return Colors.grey[600]!; // Fog
    case 51 || 53 || 55:
      return Colors.blue[300]!; // Drizzle
    case 61 || 63 || 65:
      return Colors.blue; // Rain
    case 71 || 73 || 75:
      return Colors.cyan; // Snow
    case 77:
      return Colors.cyan; // Snow grains
    case 80 || 81 || 82:
      return Colors.blue[400]!; // Rain showers
    case 85 || 86:
      return Colors.lightBlue; // Snow showers
    default:
      return Colors.grey;
  }
}

/// Get weather description based on code
String getWeatherDescription(int code) {
  switch (code) {
    case 0:
      return 'Clear sky';
    case 1 || 2:
      return 'Mostly cloudy';
    case 3:
      return 'Overcast';
    case 45:
      return 'Foggy';
    case 48:
      return 'Depositing rime fog';
    case 51:
      return 'Light drizzle';
    case 53:
      return 'Moderate drizzle';
    case 55:
      return 'Dense drizzle';
    case 61:
      return 'Slight rain';
    case 63:
      return 'Moderate rain';
    case 65:
      return 'Heavy rain';
    case 71:
      return 'Slight snow';
    case 73:
      return 'Moderate snow';
    case 75:
      return 'Heavy snow';
    case 77:
      return 'Snow grains';
    case 80:
      return 'Slight rain showers';
    case 81:
      return 'Moderate rain showers';
    case 82:
      return 'Violent rain showers';
    case 85:
      return 'Slight snow showers';
    case 86:
      return 'Heavy snow showers';
    case 95:
      return 'Thunderstorm';
    case 96:
      return 'Thunderstorm with hail';
    case 99:
      return 'Thunderstorm with large hail';
    default:
      return 'Unknown';
  }
}

/// Get weather alert level based on code
/// Returns: 0 = safe, 1 = caution, 2 = warning
int getWeatherAlertLevel(int code) {
  if (code == 0 || code == 1 || code == 2 || code == 3) {
    return 0; // Safe conditions
  } else if (code == 45 || code == 48 || code == 51 || code == 53 || code == 80 || code == 81) {
    return 1; // Caution - mild weather
  } else {
    return 2; // Warning - severe weather
  }
}
