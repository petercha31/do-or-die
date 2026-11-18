import 'package:flutter/material.dart';

import '../../penalty_option.dart';
import '../../services/goals/goal_store.dart';
import '../../services/penalty/penalty_blocker.dart';
import '../../services/penalty/penalty_enforcement.dart';
import 'widgets/section_label.dart';

/// 이 화면에서 테스트로 고른 패널티. 앱을 다시 열면 비운다.
class PenaltyTestSelection {
  PenaltyTestSelection._();

  static String? code;
  static String? appliedCode;
}

class PenaltyStatusScreen extends StatefulWidget {
  const PenaltyStatusScreen({super.key});

  @override
  State<PenaltyStatusScreen> createState() => _PenaltyStatusScreenState();
}

class _PenaltyStatusScreenState extends State<PenaltyStatusScreen> {
  final _goals = <StoredGoal>[];
  String? _testCode = PenaltyTestSelection.code;
  String? _appliedCode = PenaltyTestSelection.appliedCode;

  @override
  void initState() {
    super.initState();
    _loadGoals();
  }

  Future<void> _loadGoals() async {
    final goals = await GoalStore.instance.list();
    if (!mounted) {
      return;
    }
    setState(() {
      _goals
        ..clear()
        ..addAll(goals);
    });
    final now = DateTime.now();
    final fromGoals = activePenaltyCode(
      spans: [
        for (final goal in goals)
          PenaltySpan(code: goal.penalty, startAt: goal.startAt, endAt: goal.endAt),
      ],
      now: now,
    );
    await _enforce(_appliedCode ?? fromGoals, announce: false);
  }

  void _selectTest(String code) {
    PenaltyTestSelection.code = code;
    setState(() => _testCode = code);
  }

  Future<void> _apply() async {
    final code = _testCode;
    if (code == null) {
      return;
    }
    PenaltyTestSelection.appliedCode = code;
    setState(() => _appliedCode = code);
    await _enforce(code, announce: true);
  }

  Future<void> _enforce(String code, {required bool announce}) async {
    try {
      final result = await const PenaltyBlocker().apply(code);
      if (!mounted) {
        return;
      }
      if (result == 'need_usage_access') {
        _showMessage('사용 정보 접근을 켜야 합니다');
        return;
      }
      if (result == 'need_overlay') {
        _showMessage('다른 앱 위에 표시를 허용해야 합니다');
        return;
      }
      if (!announce || result == 'unsupported') {
        return;
      }
      _showMessage(code == 'none' ? '패널티를 껐습니다' : '패널티를 적용했습니다');
    } catch (error) {
      _showMessage('패널티를 적용하지 못했습니다: $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final spans = [
      for (final goal in _goals)
        PenaltySpan(code: goal.penalty, startAt: goal.startAt, endAt: goal.endAt),
    ];
    final fromGoals = activePenaltyCode(spans: spans, now: now);
    final active = penaltyByCode(_appliedCode ?? fromGoals);
    final testCode = _testCode;

    return Scaffold(
      appBar: AppBar(
        title: const Text('패널티 현황'),
        actions: [
          TextButton(
            onPressed: testCode == null ? null : _apply,
            child: const Text('적용'),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SectionLabel('현황'),
            const SizedBox(height: 8),
            Text(active.title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(active.description),
            const SizedBox(height: 24),
            const SectionLabel('테스트 선택'),
            const SizedBox(height: 8),
            Text(
              testCode == null ? '아직 고르지 않았습니다' : '테스트: ${penaltyByCode(testCode).title}',
            ),
            for (final option in penaltyOptions)
              _TestPenaltyButton(
                option: option,
                selected: option.code == testCode,
                onSelected: () => _selectTest(option.code),
              ),
          ],
        ),
      ),
    );
  }
}

class _TestPenaltyButton extends StatelessWidget {
  const _TestPenaltyButton({
    required this.option,
    required this.selected,
    required this.onSelected,
  });

  final PenaltyOption option;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? scheme.primary : Colors.transparent, width: 2),
        ),
        child: InkWell(
          onTap: onSelected,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(option.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(option.description),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
