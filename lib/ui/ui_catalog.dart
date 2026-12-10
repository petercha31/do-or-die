import 'package:flutter/material.dart';

import 'a/a_ui.dart' as ui_a;
import 'b/b_ui.dart' as ui_b;
import 'c/c_ui.dart' as ui_c;
import 'ui_version.dart';

/// 앱이 여는 화면. 트리는 [UiVersion.current]가 고른다.
ThemeData themeFor() => switch (UiVersion.current) {
  AppUi.a => ui_a.themeA(),
  AppUi.b => ui_b.themeB(),
  AppUi.c => ui_c.themeC(),
};

Widget homeFor() => switch (UiVersion.current) {
  AppUi.a => const ui_a.HomeScreen(),
  AppUi.b => const ui_b.SplashScreen(),
  AppUi.c => const ui_c.HomeScreen(),
};

Widget controlFor() => switch (UiVersion.current) {
  AppUi.a => const ui_a.ControlScreen(),
  AppUi.b => const ui_b.ControlScreen(),
  AppUi.c => const ui_c.ControlScreen(),
};
