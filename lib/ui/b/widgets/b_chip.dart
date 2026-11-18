import 'package:flutter/material.dart';

import '../goal_status.dart';

class BStatusChip extends StatelessWidget {
  const BStatusChip(this.status, {super.key});

  final GoalStatus status;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: status.color.withValues(alpha: 0.45)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          status.label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: status.color),
        ),
      ),
    );
  }
}
