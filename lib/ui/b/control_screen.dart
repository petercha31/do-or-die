import 'package:flutter/material.dart';

import '../../services/goals/goal_store.dart';
import '../ui_version.dart';
import 'goal_status.dart';
import 'home_screen.dart';
import 'schedule_label.dart';
import 'widgets/b_button.dart';
import 'widgets/b_card.dart';
import 'widgets/b_palette.dart';
import 'widgets/b_rows.dart';

class ControlScreen extends StatefulWidget {
  const ControlScreen({super.key});

  static const routeName = controlRouteName;

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> {
  StoredGoal? _goal;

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
      StoredGoal? active;
      for (final goal in goals) {
        if (goal.penalty != 'none' && goalStatus(goal, now) == GoalStatus.during) {
          active = goal;
          break;
        }
      }
      setState(() => _goal = active);
    } catch (_) {
      return;
    }
  }

  void _openHome() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (context) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final goal = _goal;
    final endAt = goal?.endAt;
    return Scaffold(
      backgroundColor: BPalette.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              const Icon(Icons.lock_outline, size: 36, color: BPalette.ink),
              const SizedBox(height: 16),
              const Text(
                '통제중입니다',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: BPalette.ink),
              ),
              const SizedBox(height: 8),
              const Text(
                '진행 중인 목표의 패널티로\n이 앱을 사용할 수 없습니다.',
                textAlign: TextAlign.center,
                style: TextStyle(color: BPalette.muted, height: 1.4),
              ),
              if (goal != null) ...[
                const SizedBox(height: 24),
                BCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: BDivided(
                    children: [
                      BKeyValue(label: '목표', value: goal.text),
                      if (endAt != null) BKeyValue(label: '해제', value: scheduleStamp(endAt)),
                    ],
                  ),
                ),
              ],
              const Spacer(),
              BButton(label: '홈 화면', onPressed: _openHome),
            ],
          ),
        ),
      ),
    );
  }
}
