import 'package:flutter/material.dart';

import '../../services/api/account_score.dart';
import '../../services/notifications/goal_reminders.dart';
import 'palette.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key, required this.onLogin});

  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: CPalette.greenBright,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '시작 전에 알림',
                  style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  '다짐이 시작되기 5분 전에 알려 드립니다.',
                  style: TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => GoalReminders.instance.requestPermission(),
                  style: TextButton.styleFrom(
                    foregroundColor: CPalette.green,
                    backgroundColor: Colors.white,
                  ),
                  child: const Text('알림 허용'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        _MoreRow(icon: Icons.login, label: '로그인', onTap: onLogin),
        ValueListenableBuilder<int>(
          valueListenable: AccountScore.score,
          builder: (context, score, child) {
            return _MoreRow(icon: Icons.star_outline, label: '계정 점수 $score점');
          },
        ),
      ],
    );
  }
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: Row(
                children: [
                  Icon(icon, color: CPalette.muted),
                  const SizedBox(width: 20),
                  Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            const Divider(height: 1, color: CPalette.line),
          ],
        ),
      ),
    );
  }
}
