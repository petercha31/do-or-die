import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

enum AppUi { a, b }

const controlRouteName = '/control';

/// 지금 보여주는 화면 버전. 디버그에서 고른 값은 앱을 다시 열어도 유지한다.
class UiVersion {
  UiVersion._();

  static AppUi current = AppUi.a;

  /// 테스트는 저장소를 읽거나 쓰지 않는다.
  static var remember = true;

  static Future<void> load() async {
    if (!remember || !kDebugMode) {
      return;
    }
    try {
      final file = await _file();
      if (!await file.exists()) {
        return;
      }
      final stored = (await file.readAsString()).trim();
      current = stored == 'b' ? AppUi.b : AppUi.a;
    } catch (_) {
      current = AppUi.a;
    }
  }

  static Future<void> select(AppUi ui) async {
    current = ui;
    if (!remember || !kDebugMode) {
      return;
    }
    try {
      final file = await _file();
      await file.writeAsString(ui == AppUi.b ? 'b' : 'a');
    } catch (_) {
      return;
    }
  }

  static Future<File> _file() async {
    final directory = await getDatabasesPath();
    return File('$directory/ui_version.txt');
  }
}
