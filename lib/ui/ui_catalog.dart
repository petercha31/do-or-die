import 'package:flutter/material.dart';

import 'b/b_ui.dart' as ui_b;

/// 앱이 여는 화면. A는 여기서 고르지 않는다.
ThemeData themeFor() => ui_b.themeB();

Widget homeFor() => const ui_b.SplashScreen();

Widget controlFor() => const ui_b.ControlScreen();
