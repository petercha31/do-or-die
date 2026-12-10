import 'package:flutter/material.dart';

import '../../services/goals/goal_store.dart';
import 'palette.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({
    super.key,
    required this.goals,
    required this.selected,
    required this.onSelect,
  });

  final List<StoredGoal> goals;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late DateTime _month = DateTime(widget.selected.year, widget.selected.month);

  @override
  Widget build(BuildContext context) {
    final days = _days(_month);
    final selectedGoals = [
      for (final goal in widget.goals)
        if (_sameDay(_when(goal), widget.selected)) goal,
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: CPalette.page,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: CPalette.cardLine),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 16),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => setState(() {
                        _month = DateTime(_month.year, _month.month - 1);
                      }),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        '${_month.month}월 ${_month.year}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFF2F6BFF),
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() {
                        _month = DateTime(_month.year, _month.month + 1);
                      }),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                Row(
                  children: [
                    for (final label in ['일', '월', '화', '수', '목', '금', '토'])
                      Expanded(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                for (var week = 0; week < days.length; week += 7)
                  Row(
                    children: [
                      for (var i = 0; i < 7; i++)
                        Expanded(child: _dayCell(days[week + i])),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: CPalette.cardLine),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: selectedGoals.isEmpty
                ? Text(
                    '${widget.selected.month}월 ${widget.selected.day}일의 다짐이 없습니다.',
                    style: const TextStyle(color: CPalette.muted, fontSize: 16),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final goal in selectedGoals)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            goal.text,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _dayCell(DateTime? day) {
    if (day == null) {
      return const SizedBox(height: 40);
    }
    final selected = _sameDay(day, widget.selected);
    final marked = widget.goals.any((goal) => _sameDay(_when(goal), day));
    return InkWell(
      onTap: () => widget.onSelect(day),
      child: SizedBox(
        height: 46,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? const Color(0xFFE6E6E8) : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Text('${day.day}', style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: marked ? CPalette.green : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

DateTime _when(StoredGoal goal) => goal.startAt ?? goal.createdAt;

bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

List<DateTime?> _days(DateTime month) {
  final first = DateTime(month.year, month.month);
  final count = DateTime(month.year, month.month + 1, 0).day;
  final leading = first.weekday % 7;
  final cells = <DateTime?>[for (var i = 0; i < leading; i++) null];
  for (var day = 1; day <= count; day++) {
    cells.add(DateTime(month.year, month.month, day));
  }
  while (cells.length % 7 != 0) {
    cells.add(null);
  }
  return cells;
}
