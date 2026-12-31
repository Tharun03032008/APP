import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'providers/app_state_provider.dart';
import 'screens/dashboard_screen.dart';
import 'screens/history_screen.dart';
import 'screens/monitoring_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/rest_stops_screen.dart';
import 'screens/settings_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/responsive_scaffold.dart';

/// Root application widget for DriverDrowsy with first-launch onboarding,
/// Material 3 light/dark theme support, and 5-tab responsive navigation.
class DriverDrowsyApp extends StatefulWidget {
  const DriverDrowsyApp({super.key});

  @override
  State<DriverDrowsyApp> createState() => _DriverDrowsyAppState();
}

class _DriverDrowsyAppState extends State<DriverDrowsyApp> {
  static const _onboardingKey = 'onboarding_completed';

  ThemeMode _themeMode = ThemeMode.dark;
  int _selectedIndex = 0;
  bool? _onboardingCompleted;
  final AppStateProvider _appState = AppStateProvider();

  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard_rounded),
      label: 'Dashboard',
    ),
    NavigationDestination(
      icon: Icon(Icons.videocam_outlined),
      selectedIcon: Icon(Icons.videocam_rounded),
      label: 'Monitoring',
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
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings_rounded),
      label: 'Settings',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadOnboardingState();
    _appState.initialize();
  }

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  Future<void> _loadOnboardingState() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _onboardingCompleted = prefs.getBool(_onboardingKey) ?? false;
    });
  }

  Future<void> _completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, true);
    if (!mounted) return;
    setState(() {
      _onboardingCompleted = true;
    });
  }

  Future<void> _replayOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, false);
    if (!mounted) return;
    setState(() {
      _onboardingCompleted = false;
    });
  }

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardScreen(
        appState: _appState,
        onNavigateToTab: (index) => setState(() => _selectedIndex = index),
      ),
      const MonitoringScreen(),
      const RestStopsScreen(),
      const HistoryScreen(),
      SettingsScreen(
        onReplayOnboarding: _replayOnboarding,
        isDarkMode: _themeMode == ThemeMode.dark,
        onToggleTheme: _toggleTheme,
      ),
    ];

    return MaterialApp(
      title: 'DriverDrowsy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,
      home: switch (_onboardingCompleted) {
        null => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
        false => OnboardingScreen(onComplete: _completeOnboarding),
        true => ResponsiveScaffold(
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
      },
    );
  }
}
