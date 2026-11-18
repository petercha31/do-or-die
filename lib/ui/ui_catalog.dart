import 'package:flutter/material.dart';

import 'a/a_ui.dart' as ui_a;
import 'b/b_ui.dart' as ui_b;
import 'ui_version.dart';

ThemeData themeFor(AppUi ui) {
  return ui == AppUi.a ? ui_a.themeA() : ui_b.themeB();
}

Widget homeFor(AppUi ui) {
  return ui == AppUi.a ? const ui_a.HomeScreen() : const ui_b.SplashScreen();
}

Widget controlFor(AppUi ui) {
  return ui == AppUi.a ? const ui_a.ControlScreen() : const ui_b.ControlScreen();
}
