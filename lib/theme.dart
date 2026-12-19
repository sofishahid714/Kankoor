import 'package:flutter/material.dart';

const ink = Color(0xFF0F0E17);
const panel = Color(0xFF1B1A26);
const panelRaised = Color(0xFF242331);
const muted = Color(0xFFA6A4B7);
const violet = Color(0xFF9A6BFF);

ThemeData buildKankorTheme() {
  final colorScheme = ColorScheme.fromSeed(
    seedColor: violet,
    brightness: Brightness.dark,
    surface: panel,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: ink,
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: ink,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),
    cardColor: panel,
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: ink,
      indicatorColor: const Color(0xFF382A55),
      height: 72,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 10,
          letterSpacing: 0.8,
          fontWeight:
              states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w600,
          color: states.contains(WidgetState.selected) ? violet : muted,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: panelRaised,
      hintStyle: const TextStyle(color: muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF393746)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: violet, width: 1.5),
      ),
    ),
  );
}
