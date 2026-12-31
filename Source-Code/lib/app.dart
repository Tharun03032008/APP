import 'package:flutter/material.dart';

import 'screens/dashboard_screen.dart';
import 'screens/guide_screen.dart';
import 'screens/history_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/responsive_scaffold.dart';

/// Root application widget for DriverDrowsy with Material 3
/// light/dark theme support and responsive mobile/web navigation.
class DriverDrowsyApp extends StatefulWidget {
  const DriverDrowsyApp({super.key});

  @override
  State<DriverDrowsyApp> createState() => _DriverDrowsyAppState();
}

class _DriverDrowsyAppState extends State<DriverDrowsyApp> {
  ThemeMode _themeMode = ThemeMode.dark;
  int _selectedIndex = 0;

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard_rounded),
      label: 'Dashboard',
    ),
    NavigationDestination(
      icon: Icon(Icons.videocam_outlined),
      selectedIcon: Icon(Icons.videocam_rounded),
      label: 'Monitor',
    ),
    NavigationDestination(
      icon: Icon(Icons.local_parking_outlined),
      selectedIcon: Icon(Icons.local_parking_rounded),
      label: 'Rest Stops',
    ),
    NavigationDestination(
      icon: Icon(Icons.history_outlined),
      selectedIcon: Icon(Icons.history_rounded),
      label: 'History',
    ),
  ];

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const DashboardScreen(),
      const GuideScreen(),
      const GuideScreen(),
      const HistoryScreen(),
    ];

    return MaterialApp(
      title: 'DriverDrowsy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,
      home: ResponsiveScaffold(
        title: 'DriverDrowsy',
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: _destinations,
        body: pages[_selectedIndex],
        isDarkMode: _themeMode == ThemeMode.dark,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}
