import 'package:flutter/material.dart';

import '../../services/goals/goal_store.dart';
import '../../penalty_option.dart';
import 'goal_status.dart';
import 'widgets/b_card.dart';
import 'widgets/b_page.dart';
import 'widgets/b_palette.dart';
import 'widgets/schedule_row.dart';

class PenaltyStatusScreen extends StatefulWidget {
  const PenaltyStatusScreen({super.key});

  @override
  State<PenaltyStatusScreen> createState() => _PenaltyStatusScreenState();
}

class _PenaltyStatusScreenState extends State<PenaltyStatusScreen> {
  var _goals = const <StoredGoal>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final goals = await GoalStore.instance.listChronological();
      if (!mounted) {
        return;
      }
      final now = DateTime.now();
      setState(() {
        _goals = [
          for (final goal in goals)
            if (goal.penalty != 'none' && goalStatus(goal, now) == GoalStatus.during) goal,
        ];
      });
    } catch (_) {
      if (mounted) {
        setState(() => _goals = const []);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return BPage(
      title: '패널티 현황',
      body: _goals.isEmpty
          ? const Center(child: Text('적용 중인 패널티가 없습니다', style: TextStyle(color: BPalette.muted)))
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              children: [
                BCard(
                  padding: EdgeInsets.zero,
                  child: BDivided(
                    children: [
                      for (final goal in _goals)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ScheduleRow(goal: goal, now: now),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(36, 0, 16, 12),
                              child: Text(
                                penaltyByCode(goal.penalty).title,
                                style: const TextStyle(color: BPalette.muted, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
