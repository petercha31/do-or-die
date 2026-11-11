import 'package:do_or_die/services/penalty/penalty_enforcement.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final startAt = DateTime(2026, 11, 10, 18);
  final endAt = DateTime(2026, 11, 10, 20);

  PenaltySpan span(String code) {
    return PenaltySpan(code: code, startAt: startAt, endAt: endAt);
  }

  test('구간 밖이거나 시각이 없으면 막지 않는다', () {
    expect(
      activePenaltyCode(spans: [span('youtube')], now: startAt.subtract(const Duration(seconds: 1))),
      'none',
    );
    expect(
      activePenaltyCode(spans: [span('youtube')], now: endAt.add(const Duration(seconds: 1))),
      'none',
    );
    expect(
      activePenaltyCode(
        spans: [const PenaltySpan(code: 'sns', startAt: null, endAt: null)],
        now: startAt,
      ),
      'none',
    );
  });

  test('시작과 종료 시각은 포함한다', () {
    expect(activePenaltyCode(spans: [span('youtube')], now: startAt), 'youtube');
    expect(activePenaltyCode(spans: [span('youtube')], now: endAt), 'youtube');
  });

  test('겹치면 더 넓은 패널티를 고른다', () {
    expect(
      activePenaltyCode(
        spans: [span('youtube'), span('sns'), span('none')],
        now: startAt.add(const Duration(minutes: 30)),
      ),
      'sns',
    );
    expect(
      activePenaltyCode(
        spans: [span('sns'), span('communication')],
        now: endAt,
      ),
      'communication',
    );
  });

  test('구간 안의 넓은 패널티만 남긴다', () {
    expect(
      activePenaltyCode(
        spans: [
          span('communication'),
          PenaltySpan(
            code: 'youtube',
            startAt: endAt,
            endAt: endAt.add(const Duration(hours: 1)),
          ),
        ],
        now: startAt,
      ),
      'communication',
    );
  });
}
