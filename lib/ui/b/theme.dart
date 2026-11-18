import 'package:flutter/material.dart';

import 'widgets/b_palette.dart';

ThemeData themeB() {
  return ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: BPalette.background,
    colorScheme: const ColorScheme.light(
      primary: BPalette.accent,
      onPrimary: Colors.white,
      surface: Colors.white,
    ),
    dividerColor: BPalette.line,
    appBarTheme: const AppBarTheme(
      backgroundColor: BPalette.background,
      foregroundColor: BPalette.ink,
      elevation: 0,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: BPalette.accent),
  );
}
