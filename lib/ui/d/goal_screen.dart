import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../penalty_option.dart';
import '../../services/api/goal_sync.dart';
import '../../services/gemini/api_key.dart';
import '../../services/gemini/gemini_service.dart';
import '../../services/gemini/prompts.dart';
import '../../services/gemini/verification_options.dart';
import '../../services/goals/goal_status.dart';
import '../../services/goals/goal_store.dart';
import '../../services/notifications/goal_reminders.dart';
import '../../youtube_blocker.dart';
import 'format.dart';
import 'palette.dart';
import 'session.dart';
import 'widgets.dart';

class GoalScreen extends StatefulWidget {
  const GoalScreen({super.key, required this.goal, this.verifyNow = false});

  final StoredGoal goal;

  /// 열자마자 카메라를 띄운다. 홈과 잠금 화면의 인증 버튼이 쓴다.
  final bool verifyNow;

  @override
  State<GoalScreen> createState() => _GoalScreenState();
}

class _GoalScreenState extends State<GoalScreen> {
  late StoredGoal _goal = widget.goal;
  var _verifying = false;
  var _deleting = false;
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
    if (widget.verifyNow) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _verify());
    }
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  String get _methodDetail {
    try {
      final decoded = jsonDecode(_goal.responseJson);
      if (decoded is Map) {
        final value = decoded['description'] ?? decoded['설명'];
        if (value is String) {
          return value.trim();
        }
      }
    } catch (_) {
      return '';
    }
    return '';
  }

  Future<void> _verify() async {
    final submittedAt = DateTime.now();
    final windowMessage = verificationWindowMessage(_goal, submittedAt);
    if (windowMessage != null) {
      _toast(windowMessage);
      return;
    }
    final photo = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    if (!mounted || photo == null) {
      return;
    }
    setState(() => _verifying = true);
    try {
      final verdict = await _requestVerdict(
        await photo.readAsBytes(),
        photo.mimeType ?? 'image/jpeg',
        submittedAt,
      );
      final verifiedAt = DateTime.now();
      await GoalSyncService.saveVerdict(
        id: _goal.id,
        verdict: verdict.result,
        verdictReason: verdict.reason,
        verifiedAt: verifiedAt,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _goal = _goal.withVerdict(
          verdict: verdict.result,
          verdictReason: verdict.reason,
          verifiedAt: verifiedAt,
        );
      });
      if (verdict.result == 'pass') {
        await _release();
      }
    } catch (error) {
      _toast('인증하지 못했습니다: ${dErrorText(error)}');
    } finally {
      if (mounted) {
        setState(() => _verifying = false);
      }
    }
  }

  Future<VerificationVerdict> _requestVerdict(
    Uint8List image,
    String mimeType,
    DateTime submittedAt,
  ) async {
    final apiKey = await loadGeminiApiKey();
    if (apiKey == null) {
      throw StateError('GEMINI_API_KEY가 없습니다');
    }
    final startAt = _goal.startAt;
    final endAt = _goal.endAt;
    final method = _goal.responseJson.isNotEmpty
        ? _goal.responseJson
        : _goal.verification;
    final prompt =
        '${GeminiPrompts.verifyEvidence}'
        '목표: ${_goal.text}\n'
        '인증 방법: $method\n'
        '시작시각: ${startAt == null ? '' : localIso8601(startAt)}\n'
        '종료시각: ${endAt == null ? '' : localIso8601(endAt)}\n'
        '제출시각: ${localIso8601(submittedAt)}\n';
    final response = await GeminiService(
      apiKey: apiKey,
    ).generateWithImage(prompt, image, mimeType);
    return parseVerificationVerdict(response ?? '');
  }

  Future<void> _release() async {
    try {
      if (await const YoutubeBlocker().stop() == 'stopped') {
        _toast('약속을 지켜서 잠금을 풀었습니다');
      }
    } catch (_) {
      _toast('인증은 통과했지만 잠금을 풀지 못했습니다');
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('약속 지우기'),
        content: const Text('서버와 이 기기에서 이 약속을 지웁니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              '지우기',
              style: TextStyle(color: DPalette.fail),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _deleting = true);
    try {
      await GoalSyncService.deleteGoal(_goal.id);
      try {
        await GoalReminders.instance.cancel(_goal.id);
      } catch (_) {
        _toast('약속은 지웠지만 시작 알림을 취소하지 못했습니다');
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      _toast('약속을 지우지 못했습니다: ${dErrorText(error)}');
    } finally {
      if (mounted) {
        setState(() => _deleting = false);
      }
    }
  }

  void _toast(String message) {
    if (mounted) {
      dToast(context, message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = goalStatus(_goal, _now);
    final look = dLook(_goal, _now);
    final penalty = penaltyByCode(_goal.penalty);
    final windowMessage = verificationWindowMessage(_goal, _now);
    final String label;
    if (_goal.verdict == 'pass') {
      label = '이미 지켰습니다';
    } else if (_verifying) {
      label = 'AI가 사진을 보는 중';
    } else if (windowMessage != null) {
      label = windowMessage;
    } else {
      label = '사진으로 인증';
    }
    final canVerify =
        _goal.verdict != 'pass' &&
        windowMessage == null &&
        !_verifying &&
        !_deleting;
    return DPage(
      title: '약속',
      action: IconButton(
        tooltip: '지우기',
        onPressed: _verifying || _deleting ? null : _confirmDelete,
        icon: const Icon(Icons.delete_outline, color: DPalette.ink),
      ),
      bottom: DButton(
        label: label,
        icon: canVerify ? Icons.photo_camera : null,
        tone: DTone.signal,
        onPressed: canVerify ? _verify : null,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        children: [
          Row(children: [DTag(look)]),
          const SizedBox(height: 14),
          Text(
            _goal.text,
            style: const TextStyle(
              fontSize: 26,
              height: 1.3,
              fontWeight: FontWeight.w900,
              color: DPalette.ink,
            ),
          ),
          if (status == GoalStatus.before || status == GoalStatus.during) ...[
            const SizedBox(height: 20),
            _Countdown(goal: _goal, status: status!, now: _now),
          ],
          if (_goal.verdict.isNotEmpty) ...[
            const SizedBox(height: 20),
            _Verdict(goal: _goal),
          ],
          const SizedBox(height: 20),
          DCard(
            padding: EdgeInsets.zero,
            child: DDivided(
              children: [
                DInfoRow(
                  label: '언제',
                  value: dWindow(_goal.startAt, _goal.endAt),
                ),
                if (_goal.verification.isNotEmpty)
                  DInfoRow(
                    label: '어떻게',
                    value: _goal.verification,
                    detail: _methodDetail,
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
      ),
    );
  }
}

class _Countdown extends StatelessWidget {
  const _Countdown({
    required this.goal,
    required this.status,
    required this.now,
  });

  final StoredGoal goal;
  final GoalStatus status;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final during = status == GoalStatus.during;
    final target = during
        ? goal.endAt
        : goal.startAt?.subtract(verificationLead);
    if (target == null) {
      return const SizedBox.shrink();
    }
    return DCard(
      color: during ? DPalette.ink : DPalette.surface,
      borderColor: during ? DPalette.ink : DPalette.line,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DLabel(
            during ? '인증 마감까지' : '인증 열림까지',
            color: during ? DPalette.signal : DPalette.sub,
          ),
          const SizedBox(height: 6),
          Text(
            dCountdown(target.difference(now)),
            style: TextStyle(
              fontSize: 44,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
              color: during ? Colors.white : DPalette.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict({required this.goal});

  final StoredGoal goal;

  @override
  Widget build(BuildContext context) {
    final (title, color, soft) = switch (goal.verdict) {
      'pass' => ('지켰습니다', DPalette.pass, DPalette.passSoft),
      'fail' => ('인증 실패', DPalette.fail, DPalette.failSoft),
      _ => ('판정 보류', DPalette.sub, DPalette.surface),
    };
    final verifiedAt = goal.verifiedAt;
    return DCard(
      color: soft,
      borderColor: color.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              const Spacer(),
              if (verifiedAt != null)
                Text(
                  '${dDay(verifiedAt)} ${dClock(verifiedAt)}',
                  style: const TextStyle(fontSize: 12, color: DPalette.sub),
                ),
            ],
          ),
          if (goal.verdictReason.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              goal.verdictReason,
              style: const TextStyle(
                fontSize: 14,
                height: 1.45,
                color: DPalette.ink,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
