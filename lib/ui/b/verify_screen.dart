import 'package:flutter/material.dart';

import '../../services/gemini/api_key.dart';
import '../../services/gemini/gemini_service.dart';
import '../../services/gemini/prompts.dart';
import '../../services/gemini/verification_options.dart';
import 'penalty_screen.dart';
import 'registered_goal.dart';
import 'widgets/b_button.dart';
import 'widgets/b_card.dart';
import 'widgets/b_page.dart';
import 'widgets/b_palette.dart';
import 'widgets/b_rows.dart';

class VerifyScreen extends StatefulWidget {
  const VerifyScreen({super.key, required this.sentence});

  final String sentence;

  @override
  State<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends State<VerifyScreen> {
  var _loading = true;
  String? _error;
  var _options = const <VerificationOption>[];
  DateTime? _startAt;
  DateTime? _endAt;
  var _selected = -1;

  @override
  void initState() {
    super.initState();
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
      if (!mounted) {
        return;
      }
      setState(() {
        _options = parsed.options;
        _startAt = parsed.startAt;
        _endAt = parsed.endAt;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = '$error';
      });
    }
  }

  Future<void> _next() async {
    final startAt = _startAt;
    final endAt = _endAt;
    if (_selected < 0 || startAt == null || endAt == null) {
      return;
    }
    final registered = await Navigator.of(context).push<RegisteredGoal>(
      MaterialPageRoute<RegisteredGoal>(
        builder: (context) => PenaltyScreen(
          sentence: widget.sentence,
          choice: VerificationChoice(
            option: _options[_selected],
            startAt: startAt,
            endAt: endAt,
          ),
        ),
      ),
    );
    if (!mounted || registered == null) {
      return;
    }
    Navigator.of(context).pop(registered);
  }

  @override
  Widget build(BuildContext context) {
    return BPage(
      title: '인증 방법',
      bottom: BButton(label: '다음', onPressed: _selected < 0 ? null : _next),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          Text(widget.sentence, style: const TextStyle(color: BPalette.ink)),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Center(child: CircularProgressIndicator(color: BPalette.accent)),
            )
          else if (_error != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(_error!, style: const TextStyle(color: BPalette.red)),
                const SizedBox(height: 12),
                BButton(label: '다시 시도', outlined: true, onPressed: _load),
              ],
            )
          else
            BCard(
              padding: EdgeInsets.zero,
              child: BDivided(
                children: [
                  for (var i = 0; i < _options.length; i++)
                    BChoice(
                      title: _options[i].title,
                      description: _options[i].description,
                      selected: _selected == i,
                      onTap: () => setState(() => _selected = i),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
