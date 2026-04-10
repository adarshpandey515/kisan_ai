import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../services/language_provider.dart';
import 'chat_screen.dart';
import 'detection_screen.dart';
import 'home_screen.dart';
import 'market_screen.dart';
import 'tools_screen.dart';
import 'weather_screen.dart';

class RootShell extends StatefulWidget {
  const RootShell({super.key});

  @override
  State<RootShell> createState() => RootShellState();
}

class RootShellState extends State<RootShell> {
  int _index = 0;

  List<Widget> get _screens => const [
    HomeScreen(),
    DetectionScreen(),
    ChatScreen(),
    MarketScreen(),
    WeatherScreen(),
    ToolsScreen(),
  ];

  /// Public method to change the active tab from anywhere in the app
  void setTabIndex(int index) {
    if (index >= 0 && index < _screens.length) {
      setState(() => _index = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen to language changes to rebuild screens
    context.watch<LanguageProvider>();
    final l10n = AppLocalizations.of(context)!;
    
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(index: _index, children: _screens),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.green[500],
        unselectedItemColor: Colors.grey[500],
        onTap: (value) => setState(() => _index = value),
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home_rounded),
            label: l10n.homeTab,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.local_florist_rounded),
            label: l10n.detectTab,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.smart_toy_rounded),
            label: l10n.chatTab,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.storefront_rounded),
            label: l10n.marketTab,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.cloud_outlined),
            label: l10n.weatherTab,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.handyman_rounded),
            label: 'Tools',
          ),
        ],
      ),
    );
  }
}
