import 'package:flutter/material.dart';

/// Semantic safety status colors exposed via [ThemeExtension] for
/// consistent automotive HUD styling in both dark and light modes.
@immutable
class SafetyColors extends ThemeExtension<SafetyColors> {
  const SafetyColors({
    required this.safe,
    required this.warning,
    required this.critical,
    required this.info,
    required this.surfaceElevated,
  });

  final Color safe;
  final Color warning;
  final Color critical;
  final Color info;
  final Color surfaceElevated;

  static const dark = SafetyColors(
    safe: Color(0xFF22C55E),
    warning: Color(0xFFF59E0B),
    critical: Color(0xFFEF4444),
    info: Color(0xFF38BDF8),
    surfaceElevated: Color(0xFF1E293B),
  );

  static const light = SafetyColors(
    safe: Color(0xFF16A34A),
    warning: Color(0xFFD97706),
    critical: Color(0xFFDC2626),
    info: Color(0xFF0284C7),
    surfaceElevated: Color(0xFFF1F5F9),
  );

  @override
  SafetyColors copyWith({
    Color? safe,
    Color? warning,
    Color? critical,
    Color? info,
    Color? surfaceElevated,
  }) {
    return SafetyColors(
      safe: safe ?? this.safe,
      warning: warning ?? this.warning,
      critical: critical ?? this.critical,
      info: info ?? this.info,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
    );
  }

  @override
  SafetyColors lerp(ThemeExtension<SafetyColors>? other, double t) {
    if (other is! SafetyColors) return this;
    return SafetyColors(
      safe: Color.lerp(safe, other.safe, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      critical: Color.lerp(critical, other.critical, t)!,
      info: Color.lerp(info, other.info, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
    );
  }
}

/// Material 3 automobile-safety theme configuration for DriverDrowsy.
class AppTheme {
  static const _seedColor = Color(0xFF0EA5E9);

  static TextTheme _buildTextTheme(TextTheme base) {
    return base.copyWith(
      headlineMedium: base.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
      ),
      titleMedium: base.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        height: 1.4,
      ),
      labelLarge: base.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
      ),
    );
  }

  static ThemeData get darkTheme {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: Brightness.dark,
      surface: const Color(0xFF0F172A),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF0B1120),
      textTheme: _buildTextTheme(ThemeData.dark().textTheme),
      cardTheme: CardThemeData(
        color: const Color(0xFF1E293B),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0B1120),
        elevation: 0,
        centerTitle: false,
      ),
      extensions: const [SafetyColors.dark],
    );
  }

  static ThemeData get lightTheme {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: Brightness.light,
      surface: const Color(0xFFF8FAFC),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF1F5F9),
      textTheme: _buildTextTheme(ThemeData.light().textTheme),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.black.withValues(alpha: 0.08)),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFFF1F5F9),
        elevation: 0,
        centerTitle: false,
      ),
      extensions: const [SafetyColors.light],
    );
  }
}
