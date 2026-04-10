import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app.dart';
import 'services/language_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  
  // Initialize language provider
  final languageProvider = LanguageProvider();
  await languageProvider.initialize();
  
  runApp(CropAIApp(languageProvider: languageProvider));
}
