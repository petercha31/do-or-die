import '../../penalty_option.dart';

/// 패널티를 적용할 목표 하나. 시작이나 종료가 없으면 적용하지 않는다.
class PenaltySpan {
  const PenaltySpan({required this.code, required this.startAt, required this.endAt});

  final String code;
  final DateTime? startAt;
  final DateTime? endAt;
}

/// 지금 시각에 겹친 목표 중 가장 넓은 패널티 코드.
///
/// 순서는 [penaltyOptions]와 같다. 넓은 항목이 좁은 항목을 포함한다.
/// 구간에 들어오는 목표가 없으면 `none`이다. 시작 시각과 종료 시각은 모두 포함한다.
String activePenaltyCode({
  required Iterable<PenaltySpan> spans,
  required DateTime now,
}) {
  var selected = penaltyOptions.first.code;
  var selectedRank = 0;
  for (final span in spans) {
    final rank = _rank(span.code);
    if (rank <= selectedRank || !_contains(span, now)) {
      continue;
    }
    selected = span.code;
    selectedRank = rank;
  }
  return selected;
}

int _rank(String code) {
  return penaltyOptions.indexWhere((option) => option.code == code);
}

/// 그 목표의 시작부터 종료까지면 참이다. 시각이 없으면 참이 아니다.
bool penaltyAppliesNow(PenaltySpan span, DateTime now) {
  return _contains(span, now);
}

bool _contains(PenaltySpan span, DateTime now) {
  final startAt = span.startAt;
  final endAt = span.endAt;
  if (startAt == null || endAt == null || endAt.isBefore(startAt)) {
    return false;
  }
  return !now.isBefore(startAt) && !now.isAfter(endAt);
}
