import 'package:flutter/material.dart';

import '../../services/goals/goal_store.dart';
import 'detail_screen.dart';
import 'widgets/b_card.dart';
import 'widgets/b_page.dart';
import 'widgets/b_palette.dart';
import 'widgets/schedule_row.dart';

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
        setState(() => _goals = const []);
      }
    }
  }

  Future<void> _open(StoredGoal goal) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (context) => DetailScreen(goal: goal)),
    );
    if (mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dayGoals = goalsOnDate(_goals, _selected);
    final now = DateTime.now();
    return BPage(
      title: '캘린더',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          BCard(
            child: SizedBox(
              height: 340,
              child: CalendarDatePicker(
                initialDate: _selected,
                firstDate: DateTime(2020),
                lastDate: DateTime(2100, 12, 31),
                currentDate: widget.initialDate,
                onDateChanged: (date) => setState(() => _selected = date),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '${_selected.month}월 ${_selected.day}일',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: BPalette.ink),
          ),
          const SizedBox(height: 8),
          if (dayGoals.isEmpty)
            const Text('이 날짜에 등록된 일정이 없습니다', style: TextStyle(color: BPalette.muted))
          else
            BCard(
              padding: EdgeInsets.zero,
              child: BDivided(
                children: [
                  for (final goal in dayGoals)
                    ScheduleRow(goal: goal, now: now, onTap: () => _open(goal)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
