import 'package:shared_preferences/shared_preferences.dart';

class FarmerSettingsService {
  static const String _farmerNameKey = 'farmer_name';

  static Future<String?> getFarmerName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_farmerNameKey);
  }

  static Future<void> saveFarmerName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    if (name.isEmpty) {
      await prefs.remove(_farmerNameKey);
    } else {
      await prefs.setString(_farmerNameKey, name);
    }
  }

  static Future<void> clearSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_farmerNameKey);
  }
}
