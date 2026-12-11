import 'dart:io';

import 'package:sqflite/sqflite.dart';

/// 첫 실행에서 온보딩을 봤는지. 테스트는 저장소를 읽거나 쓰지 않는다.
class OnboardingGate {
  OnboardingGate._();

  static var remember = true;
  static var seen = false;

  static Future<void> load() async {
    if (!remember) {
      return;
    }
    try {
      final file = await _file();
      seen = await file.exists();
    } catch (_) {
      seen = false;
    }
  }

  static Future<void> markSeen() async {
    seen = true;
    if (!remember) {
      return;
    }
    try {
      final file = await _file();
      await file.writeAsString('1');
    } catch (_) {
      return;
    }
  }

  static Future<File> _file() async {
    final directory = await getDatabasesPath();
    return File('$directory/onboarding_seen.txt');
  }
}

enum FirstQuestStep { photo, pledge, done }

/// 첫 실행 퀘스트 진행. 테스트는 저장소를 읽거나 쓰지 않는다.
class FirstQuest {
  FirstQuest._();

  static var remember = true;
  static var step = FirstQuestStep.photo;

  static bool get photoPending => step == FirstQuestStep.photo;

  static bool get pledgePending => step == FirstQuestStep.pledge;

  static Future<void> load() async {
    if (!remember) {
      return;
    }
    try {
      final file = await _file();
      if (!await file.exists()) {
        step = FirstQuestStep.photo;
        return;
      }
      step = switch ((await file.readAsString()).trim()) {
        'pledge' => FirstQuestStep.pledge,
        'done' => FirstQuestStep.done,
        _ => FirstQuestStep.photo,
      };
    } catch (_) {
      step = FirstQuestStep.photo;
    }
  }

  static Future<void> markPhotoDone() async {
    step = FirstQuestStep.pledge;
    await _write('pledge');
  }

  static Future<void> markDone() async {
    step = FirstQuestStep.done;
    await _write('done');
  }

  static Future<void> _write(String value) async {
    if (!remember) {
      return;
    }
    try {
      final file = await _file();
      await file.writeAsString(value);
    } catch (_) {
      return;
    }
  }

  static Future<File> _file() async {
    final directory = await getDatabasesPath();
    return File('$directory/first_quest.txt');
  }
}
