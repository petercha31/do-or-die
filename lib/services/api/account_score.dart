import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

/// 로그인한 계정의 점수. 테스트는 저장소를 읽거나 쓰지 않는다.
class AccountScore {
  AccountScore._();

  static var remember = true;
  static final score = ValueNotifier<int>(0);

  static Future<void> load() async {
    if (!remember) {
      return;
    }
    try {
      final file = await _file();
      if (!await file.exists()) {
        score.value = 0;
        return;
      }
      score.value = int.tryParse((await file.readAsString()).trim()) ?? 0;
    } catch (_) {
      score.value = 0;
    }
  }

  static Future<void> write(int value) async {
    score.value = value;
    if (!remember) {
      return;
    }
    try {
      final file = await _file();
      await file.writeAsString('$value');
    } catch (_) {
      return;
    }
  }

  static Future<void> clear() async {
    score.value = 0;
    if (!remember) {
      return;
    }
    try {
      final file = await _file();
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      return;
    }
  }

  static Future<File> _file() async {
    final directory = await getDatabasesPath();
    return File('$directory/account_score.txt');
  }
}
