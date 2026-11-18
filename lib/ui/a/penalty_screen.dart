import 'package:flutter/material.dart';

import 'goal_register_screen.dart';
import '../../penalty_option.dart';
import '../../services/gemini/verification_options.dart';
import 'widgets/section_label.dart';

class PenaltyScreen extends StatelessWidget {
  const PenaltyScreen({
    super.key,
    required this.sentence,
    required this.option,
    required this.responseJson,
    required this.startAt,
    required this.endAt,
  });

  final String sentence;
  final VerificationOption option;
  final String responseJson;
  final DateTime startAt;
  final DateTime endAt;

  Future<void> _select(BuildContext context, PenaltyOption penalty) async {
    final registered = await Navigator.of(context).push<RegisteredGoal>(
      MaterialPageRoute<RegisteredGoal>(
        builder: (context) => GoalRegisterScreen(
          sentence: sentence,
          option: option,
          responseJson: responseJson,
          startAt: startAt,
          endAt: endAt,
          penalty: penalty,
        ),
      ),
    );
    if (!context.mounted || registered == null) {
      return;
    }
    Navigator.of(context).pop(registered);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('패널티')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const SectionLabel('인증 방법'),
            const SizedBox(height: 8),
            Text(option.title, style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 24),
            const SectionLabel('패널티'),
            for (final penalty in penaltyOptions)
              _PenaltyTile(
                penalty: penalty,
                onSelected: () => _select(context, penalty),
              ),
          ],
        ),
      ),
    );
  }
}

class _PenaltyTile extends StatelessWidget {
  const _PenaltyTile({required this.penalty, required this.onSelected});

  final PenaltyOption penalty;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onSelected,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  penalty.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(penalty.description),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
