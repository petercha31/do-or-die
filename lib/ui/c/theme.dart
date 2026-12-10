import 'package:flutter/material.dart';

import 'palette.dart';

ThemeData themeC() {
  return ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: CPalette.page,
    colorScheme: const ColorScheme.light(
      primary: CPalette.green,
      onPrimary: Colors.white,
      surface: CPalette.page,
    ),
    dividerColor: CPalette.line,
    appBarTheme: const AppBarTheme(
      backgroundColor: CPalette.page,
      foregroundColor: CPalette.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: CPalette.fab,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(18)),
      ),
    ),
  );
}
