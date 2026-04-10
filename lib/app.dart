import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'l10n/app_localizations.dart';
import 'screens/root_shell.dart';
import 'services/language_provider.dart';
import 'theme/app_theme.dart';

class CropAIApp extends StatelessWidget {
  final LanguageProvider languageProvider;

  const CropAIApp({required this.languageProvider, super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<LanguageProvider>.value(
      value: languageProvider,
      child: Consumer<LanguageProvider>(
        builder: (context, languageProvider, _) {
          return MaterialApp(
            title: 'Kisan AI',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            locale: languageProvider.locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: languageProvider.supportedLocales,
            home: const RootShell(),
          );
        },
      ),
    );
  }
}
