import 'package:material_ui/material_ui.dart';

const night = Color(0xff10161d);
const panel = Color(0xff1b242e);
const slate = Color(0xff293746);
const gold = Color(0xffe8be62);
const warmWhite = Color(0xfff5f6f7);
const muted = Color(0xffa3adb8);
const border = Color(0xff344350);

final canchaTheme = ThemeData(
  useMaterial3: true,
  brightness: Brightness.dark,
  scaffoldBackgroundColor: night,
  colorScheme:
      ColorScheme.fromSeed(
        seedColor: gold,
        brightness: Brightness.dark,
      ).copyWith(
        primary: gold,
        onPrimary: night,
        surface: panel,
        onSurface: warmWhite,
        onSurfaceVariant: muted,
        secondaryContainer: slate,
        onSecondaryContainer: warmWhite,
        outline: muted,
        outlineVariant: border,
      ),
  appBarTheme: const AppBarTheme(
    backgroundColor: night,
    foregroundColor: warmWhite,
  ),
  datePickerTheme: DatePickerThemeData(
    backgroundColor: panel,
    dayForegroundColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) return const Color(0xff748190);
      return null;
    }),
  ),
  textTheme: const TextTheme(
    headlineMedium: TextStyle(fontWeight: FontWeight.w900, letterSpacing: -1.1),
    titleLarge: TextStyle(fontWeight: FontWeight.w800),
    titleMedium: TextStyle(fontWeight: FontWeight.w700),
  ),
);
