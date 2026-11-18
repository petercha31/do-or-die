import 'package:flutter/material.dart';

import '../../../services/goals/goal_store.dart';
import '../goal_status.dart';
import '../schedule_label.dart';
import 'b_chip.dart';
import 'b_palette.dart';

class ScheduleRow extends StatelessWidget {
  const ScheduleRow({super.key, required this.goal, required this.now, this.onTap});

  final StoredGoal goal;
  final DateTime now;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final status = goalStatus(goal, now);
    final time = scheduleWindow(goal.startAt, goal.endAt);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: status?.color ?? BPalette.line,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    goal.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700, color: BPalette.ink),
                  ),
                  if (time != null) ...[
                    const SizedBox(height: 2),
                    Text(time, style: const TextStyle(fontSize: 12, color: BPalette.muted)),
                  ],
                ],
              ),
            ),
            if (status != null) ...[
              const SizedBox(width: 8),
              BStatusChip(status),
            ],
          ],
        ),
      ),
    );
  }
}
