import 'package:flutter/material.dart';

import '../../services/goals/goal_store.dart';
import 'format.dart';
import 'goal_screen.dart';
import 'palette.dart';
import 'widgets.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.initialDate});

  final DateTime initialDate;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _selected = widget.initialDate;
  var _goals = const <StoredGoal>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final goals = await GoalStore.instance.listChronological();
      if (mounted) {
        setState(() => _goals = goals);
      }
    } catch (_) {
      if (mounted) {
        dToast(context, '약속을 불러오지 못했습니다');
      }
    }
  }

  Future<void> _open(StoredGoal goal) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (context) => GoalScreen(goal: goal)),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dayGoals = goalsOnDate(_goals, _selected);
    return DPage(
      title: '달력',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          DCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: CalendarDatePicker(
              initialDate: _selected,
              firstDate: DateTime(2020),
              lastDate: DateTime(2100),
              onDateChanged: (date) => setState(() => _selected = date),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Text(
                dDay(_selected),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: DPalette.ink,
                ),
              ),
              const Spacer(),
              Text(
                '${dayGoals.length}개',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: DPalette.sub,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (dayGoals.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text(
                '이날은 약속이 없습니다',
                textAlign: TextAlign.center,
                style: TextStyle(color: DPalette.sub),
              ),
            )
          else
            DCard(
              padding: EdgeInsets.zero,
              child: DDivided(
                children: [
                  for (final goal in dayGoals)
                    DGoalRow(goal: goal, now: now, onTap: () => _open(goal)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
