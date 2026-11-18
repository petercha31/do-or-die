import 'package:flutter/material.dart';

import '../../penalty_option.dart';
import '../../services/goals/registration_schedule.dart';
import 'registered_goal.dart';
import 'widgets/b_button.dart';
import 'widgets/b_card.dart';
import 'widgets/b_page.dart';
import 'widgets/b_palette.dart';
import 'widgets/b_rows.dart';

class PenaltyScreen extends StatefulWidget {
  const PenaltyScreen({super.key, required this.choice, required this.sentence});

  final VerificationChoice choice;
  final String sentence;

  @override
  State<PenaltyScreen> createState() => _PenaltyScreenState();
}

class _PenaltyScreenState extends State<PenaltyScreen> {
  String _code = 'youtube';

  void _next() {
    final penalty = penaltyByCode(_code);
    final schedule = scheduleAtRegistration(
      sentence: widget.sentence,
      startAt: widget.choice.startAt,
      endAt: widget.choice.endAt,
      registeredAt: DateTime.now(),
    );
    Navigator.of(context).pop(
      RegisteredGoal(
        text: widget.sentence,
        verificationTitle: widget.choice.option.title,
        responseJson: widget.choice.option.json,
        startAt: schedule.startAt,
        endAt: schedule.endAt,
        penalty: penalty.code,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BPage(
      title: '패널티 선택',
      bottom: BButton(label: '다음', onPressed: _next),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          const Text(
            '실패하면 적용될 제한을 고르세요.',
            style: TextStyle(color: BPalette.ink),
          ),
          const SizedBox(height: 12),
          BCard(
            padding: EdgeInsets.zero,
            child: BDivided(
              children: [
                for (final option in penaltyOptions)
                  BChoice(
                    title: option.title,
                    description: option.description,
                    selected: _code == option.code,
                    onTap: () => setState(() => _code = option.code),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
