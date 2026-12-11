import 'package:flutter/material.dart';

import '../../services/goals/goal_status.dart';
import '../../services/goals/goal_store.dart';
import 'palette.dart';

const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

String _two(int value) => value.toString().padLeft(2, '0');

String dClock(DateTime time) => '${_two(time.hour)}:${_two(time.minute)}';

String dDay(DateTime time) =>
    '${time.month}월 ${time.day}일 (${_weekdays[time.weekday - 1]})';

bool dSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String dWindow(DateTime? startAt, DateTime? endAt) {
  if (startAt == null) {
    return endAt == null ? '시간 미정' : '${dDay(endAt)} ${dClock(endAt)}까지';
  }
  if (endAt == null) {
    return '${dDay(startAt)} ${dClock(startAt)}부터';
  }
  if (dSameDay(startAt, endAt)) {
    return '${dDay(startAt)} ${dClock(startAt)} – ${dClock(endAt)}';
  }
  return '${dDay(startAt)} ${dClock(startAt)} – ${dDay(endAt)} ${dClock(endAt)}';
}

/// 1시간 안쪽은 분:초, 하루 안쪽은 시:분:초, 그 이상은 일과 시간.
String dCountdown(Duration left) {
  if (left.isNegative) {
    return '00:00';
  }
  if (left.inDays >= 1) {
    return '${left.inDays}일 ${left.inHours % 24}시간';
  }
  final minutes = _two(left.inMinutes % 60);
  final seconds = _two(left.inSeconds % 60);
  if (left.inHours == 0) {
    return '$minutes:$seconds';
  }
  return '${_two(left.inHours)}:$minutes:$seconds';
}

class DGoalLook {
  const DGoalLook(this.label, this.color, this.soft);

  final String label;
  final Color color;
  final Color soft;
}

DGoalLook dLook(StoredGoal goal, DateTime now) {
  switch (goalStatus(goal, now)) {
    case GoalStatus.before:
      return const DGoalLook('대기', DPalette.sub, DPalette.paper);
    case GoalStatus.during:
      return const DGoalLook('지금', DPalette.signal, DPalette.signalSoft);
    case GoalStatus.passed:
      return const DGoalLook('지킴', DPalette.pass, DPalette.passSoft);
    case GoalStatus.failed:
      return const DGoalLook('놓침', DPalette.fail, DPalette.failSoft);
    case null:
      if (goal.verdict.isNotEmpty) {
        return const DGoalLook('보류', DPalette.sub, DPalette.paper);
      }
      return const DGoalLook('미인증', DPalette.fail, DPalette.failSoft);
  }
}

void dToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
