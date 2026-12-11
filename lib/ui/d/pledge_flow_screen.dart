import 'package:flutter/material.dart';

import '../../penalty_option.dart';
import '../../services/gemini/api_key.dart';
import '../../services/gemini/gemini_service.dart';
import '../../services/gemini/prompts.dart';
import '../../services/gemini/verification_options.dart';
import '../../services/goals/registration_schedule.dart';
import 'format.dart';
import 'palette.dart';
import 'session.dart';
import 'widgets.dart';

/// 약속 만들기에서 고른 값. 홈이 서버에 저장한다.
class DPledge {
  const DPledge({
    required this.text,
    required this.verificationTitle,
    required this.responseJson,
    required this.startAt,
    required this.endAt,
    required this.penalty,
  });

  final String text;
  final String verificationTitle;
  final String responseJson;
  final DateTime startAt;
  final DateTime endAt;
  final String penalty;
}

const _penaltyIcons = {
  'none': Icons.do_not_disturb_off_outlined,
  'youtube': Icons.smart_display_outlined,
  'sns': Icons.forum_outlined,
  'communication': Icons.phone_in_talk_outlined,
};

/// 한 줄 다짐을 받아 인증 방법, 패널티, 확인 세 단계를 거친다.
class PledgeFlowScreen extends StatefulWidget {
  const PledgeFlowScreen({super.key, required this.sentence, this.options});

  final String sentence;

  /// 테스트를 위해 AI 대신 이 결과를 쓴다.
  final ParsedVerificationOptions? options;

  @override
  State<PledgeFlowScreen> createState() => _PledgeFlowScreenState();
}

class _PledgeFlowScreenState extends State<PledgeFlowScreen> {
  var _step = 0;
  var _loading = true;
  String? _error;
  ParsedVerificationOptions? _parsed;
  var _method = -1;
  var _penalty = 'youtube';

  @override
  void initState() {
    super.initState();
    final preset = widget.options;
    if (preset != null) {
      _parsed = preset;
      _loading = false;
      return;
    }
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final apiKey = await loadGeminiApiKey();
      if (apiKey == null) {
        throw StateError('GEMINI_API_KEY가 없습니다');
      }
      final response = await GeminiService(apiKey: apiKey).generate(
        '${GeminiPrompts.verificationOptions}${localIso8601(DateTime.now())}\n문장:\n${widget.sentence}',
      );
      final parsed = parseVerificationOptions(response ?? '');
      if (mounted) {
        setState(() {
          _parsed = parsed;
          _loading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = dErrorText(error);
        });
      }
    }
  }

  GoalSchedule get _schedule {
    final parsed = _parsed!;
    return scheduleAtRegistration(
      sentence: widget.sentence,
      startAt: parsed.startAt,
      endAt: parsed.endAt,
      registeredAt: DateTime.now(),
    );
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _step--);
  }

  void _next() {
    if (_step < 2) {
      setState(() => _step++);
      return;
    }
    final option = _parsed!.options[_method];
    final schedule = _schedule;
    Navigator.of(context).pop(
      DPledge(
        text: widget.sentence,
        verificationTitle: option.title,
        responseJson: option.json,
        startAt: schedule.startAt,
        endAt: schedule.endAt,
        penalty: _penalty,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canNext = switch (_step) {
      0 => _parsed != null && _method >= 0,
      _ => true,
    };
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _back();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 20, 0),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: '뒤로',
                      onPressed: _back,
                      icon: const Icon(Icons.arrow_back, color: DPalette.ink),
                    ),
                    const SizedBox(width: 4),
                    for (var i = 0; i < 3; i++)
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          height: 4,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: i <= _step ? DPalette.ink : DPalette.line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    const SizedBox(width: 12),
                    Text(
                      '${_step + 1}/3',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: DPalette.sub,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: _Quote(widget.sentence),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: KeyedSubtree(
                    key: ValueKey(_step),
                    child: switch (_step) {
                      0 => _methodStep(),
                      1 => _penaltyStep(),
                      _ => _confirmStep(),
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: DButton(
                  label: _step == 2 ? '이대로 약속하기' : '다음',
                  tone: _step == 2 ? DTone.signal : DTone.ink,
                  onPressed: canNext ? _next : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _methodStep() {
    final parsed = _parsed;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      children: [
        const _StepTitle('무엇으로 증명할까요?'),
        const SizedBox(height: 6),
        Text(
          parsed == null
              ? 'AI가 다짐을 읽고 인증 방법과 시간을 정합니다.'
              : dWindow(parsed.startAt, parsed.endAt),
          style: const TextStyle(fontSize: 15, color: DPalette.sub),
        ),
        const SizedBox(height: 20),
        if (_loading)
          const _Thinking()
        else if (_error != null) ...[
          Text(
            _error!,
            style: const TextStyle(height: 1.4, color: DPalette.fail),
          ),
          const SizedBox(height: 16),
          DButton(label: '다시 시도', tone: DTone.ghost, onPressed: _load),
        ] else
          for (var i = 0; i < parsed!.options.length; i++) ...[
            _Choice(
              title: parsed.options[i].title,
              description: parsed.options[i].description,
              selected: _method == i,
              onTap: () => setState(() => _method = i),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }

  Widget _penaltyStep() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      children: [
        const _StepTitle('못 지키면 무엇을 잠글까요?'),
        const SizedBox(height: 6),
        const Text(
          '인증 시간 안에 증명하지 못하면 그동안 이 앱들이 열리지 않습니다.',
          style: TextStyle(fontSize: 15, height: 1.45, color: DPalette.sub),
        ),
        const SizedBox(height: 20),
        for (final option in penaltyOptions) ...[
          _Choice(
            icon: _penaltyIcons[option.code],
            title: option.title,
            description: option.description,
            selected: _penalty == option.code,
            onTap: () => setState(() => _penalty = option.code),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _confirmStep() {
    final schedule = _schedule;
    final option = _parsed!.options[_method];
    final penalty = penaltyByCode(_penalty);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      children: [
        const _StepTitle('이렇게 약속합니다'),
        const SizedBox(height: 20),
        DCard(
          padding: EdgeInsets.zero,
          child: DDivided(
            children: [
              DInfoRow(
                label: '언제',
                value: dWindow(schedule.startAt, schedule.endAt),
                detail: '시작 5분 전에 알림을 보내고, 그때부터 인증할 수 있습니다.',
              ),
              DInfoRow(
                label: '어떻게',
                value: option.title,
                detail: option.description,
              ),
              DInfoRow(
                label: '어기면',
                value: penalty.title,
                detail: penalty.description,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Quote extends StatelessWidget {
  const _Quote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 14),
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: DPalette.signal, width: 3)),
      ),
      child: Text(
        text,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 16,
          height: 1.4,
          fontWeight: FontWeight.w700,
          color: DPalette.ink,
        ),
      ),
    );
  }
}

class _StepTitle extends StatelessWidget {
  const _StepTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 26,
        height: 1.25,
        fontWeight: FontWeight.w900,
        color: DPalette.ink,
      ),
    );
  }
}

class _Thinking extends StatelessWidget {
  const _Thinking();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: DPalette.signal,
            ),
          ),
          SizedBox(height: 16),
          Text(
            '인증 방법을 고르는 중',
            style: TextStyle(fontWeight: FontWeight.w700, color: DPalette.sub),
          ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String title;
  final String description;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        color: selected ? DPalette.ink : DPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: selected ? DPalette.ink : DPalette.line),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, color: selected ? Colors.white : DPalette.ink),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: selected ? Colors.white : DPalette.ink,
                        ),
                      ),
                      if (description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          description,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: selected
                                ? Colors.white.withValues(alpha: 0.75)
                                : DPalette.sub,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  selected ? Icons.check_circle : Icons.circle_outlined,
                  color: selected ? DPalette.signal : DPalette.line,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
