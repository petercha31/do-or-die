import 'package:flutter/material.dart';

import 'palette.dart';

ThemeData themeD() {
  final scheme = ColorScheme.fromSeed(
    seedColor: DPalette.ink,
    brightness: Brightness.light,
  ).copyWith(
    primary: DPalette.ink,
    onPrimary: Colors.white,
    secondary: DPalette.signal,
    surface: DPalette.paper,
    onSurface: DPalette.ink,
    error: DPalette.fail,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: DPalette.paper,
    splashFactory: InkSparkle.splashFactory,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: DPalette.signal,
      selectionHandleColor: DPalette.signal,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: DPalette.ink,
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: DPalette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: DPalette.ink),
    ),
    datePickerTheme: const DatePickerThemeData(
      todayForegroundColor: WidgetStatePropertyAll(DPalette.signal),
      todayBorder: BorderSide(color: DPalette.signal),
    ),
  );
}
