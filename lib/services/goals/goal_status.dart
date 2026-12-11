import 'goal_store.dart';

const verificationLead = Duration(minutes: 5);

enum GoalStatus {
  before,
  during,
  passed,
  failed;

  String get label {
    switch (this) {
      case GoalStatus.before:
        return '인증전';
      case GoalStatus.during:
        return '인증중';
      case GoalStatus.passed:
        return '인증완료';
      case GoalStatus.failed:
        return '인증실패';
    }
  }
}

GoalStatus? goalStatus(StoredGoal goal, DateTime now) {
  if (goal.verdict == 'pass') {
    return GoalStatus.passed;
  }
  if (goal.verdict == 'fail') {
    return GoalStatus.failed;
  }
  if (goal.verdict.isNotEmpty) {
    return null;
  }
  final startAt = goal.startAt;
  if (startAt == null || now.isBefore(startAt.subtract(verificationLead))) {
    return GoalStatus.before;
  }
  final endAt = goal.endAt;
  if (endAt != null && now.isAfter(endAt)) {
    return null;
  }
  return GoalStatus.during;
}

String? verificationWindowMessage(StoredGoal goal, DateTime now) {
  final startAt = goal.startAt;
  if (startAt == null) {
    return null;
  }
  if (now.isBefore(startAt.subtract(verificationLead))) {
    return '아직 인증 시간이 아닙니다';
  }
  final endAt = goal.endAt;
  if (endAt != null && now.isAfter(endAt)) {
    return '인증 가능 시간이 지났습니다';
  }
  return null;
}

int countStatus(List<StoredGoal> goals, GoalStatus status, DateTime now) {
  return goals.where((goal) => goalStatus(goal, now) == status).length;
}
