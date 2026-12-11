import 'dart:async';

import 'package:flutter/material.dart';

import '../../penalty_option.dart';
import '../../services/goals/goal_status.dart';
import '../../services/goals/goal_store.dart';
import '../ui_version.dart';
import 'format.dart';
import 'goal_screen.dart';
import 'home_screen.dart';
import 'palette.dart';
import 'widgets.dart';

/// 패널티로 막힌 앱을 열었을 때 뜨는 화면.
class ControlScreen extends StatefulWidget {
  const ControlScreen({super.key});

  static const routeName = controlRouteName;

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> {
  StoredGoal? _goal;
  var _now = DateTime.now();
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
    _load();
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final goals = await GoalStore.instance.listChronological();
      final now = DateTime.now();
      final active = goals.where(
        (goal) =>
            goal.penalty != 'none' &&
            goalStatus(goal, now) == GoalStatus.during,
      );
      if (mounted) {
        setState(() => _goal = active.isEmpty ? null : active.first);
      }
    } catch (_) {
      return;
    }
  }

  void _home() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (context) => const HomeScreen()),
    );
  }

  Future<void> _verify(StoredGoal goal) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (context) => GoalScreen(goal: goal, verifyNow: true),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final goal = _goal;
    final endAt = goal?.endAt;
    return Scaffold(
      backgroundColor: DPalette.ink,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DWordmark(size: 20, color: Colors.white),
              const Spacer(),
              const Icon(Icons.lock, size: 44, color: DPalette.signal),
              const SizedBox(height: 20),
              const Text(
                '지금은\n잠겨 있습니다',
                style: TextStyle(
                  fontSize: 38,
                  height: 1.15,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                goal == null
                    ? '진행 중인 약속의 패널티로 이 앱을 쓸 수 없습니다.'
                    : '“${goal.text}”를 지키는 동안 ${penaltyByCode(goal.penalty).title}입니다.',
                style: TextStyle(
                  fontSize: 16,
                  height: 1.5,
                  color: Colors.white.withValues(alpha: 0.7),
                ),
              ),
              if (endAt != null) ...[
                const SizedBox(height: 28),
                const DLabel('풀릴 때까지', color: DPalette.signal),
                const SizedBox(height: 6),
                Text(
                  dCountdown(endAt.difference(_now)),
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                    color: Colors.white,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  '${dClock(endAt)}에 풀립니다',
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.6)),
                ),
              ],
              const Spacer(flex: 2),
              if (goal != null) ...[
                DButton(
                  label: '사진으로 인증하고 풀기',
                  icon: Icons.photo_camera,
                  tone: DTone.signal,
                  onPressed: () => _verify(goal),
                ),
                const SizedBox(height: 10),
              ],
              SizedBox(
                height: 52,
                child: TextButton(
                  onPressed: _home,
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  child: const Text(
                    '홈으로',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
