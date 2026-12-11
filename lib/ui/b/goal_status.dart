import 'package:flutter/material.dart';

import '../../services/goals/goal_status.dart';
import 'widgets/b_palette.dart';

export '../../services/goals/goal_status.dart';

extension GoalStatusColor on GoalStatus {
  Color get color {
    switch (this) {
      case GoalStatus.before:
        return BPalette.muted;
      case GoalStatus.during:
        return BPalette.accent;
      case GoalStatus.passed:
        return BPalette.green;
      case GoalStatus.failed:
        return BPalette.red;
    }
  }
}
