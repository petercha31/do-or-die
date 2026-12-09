import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../penalty_option.dart';
import '../../services/api/goal_sync.dart';
import '../../services/gemini/api_key.dart';
import '../../services/gemini/gemini_service.dart';
import '../../services/gemini/prompts.dart';
import '../../services/gemini/verification_options.dart';
import '../../services/goals/goal_store.dart';
import '../../services/notifications/goal_reminders.dart';
import '../../youtube_blocker.dart';
import 'goal_status.dart';
import 'schedule_label.dart';
import 'widgets/b_button.dart';
import 'widgets/b_card.dart';
import 'widgets/b_chip.dart';
import 'widgets/b_page.dart';
import 'widgets/b_palette.dart';
import 'widgets/b_rows.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.goal});

  final StoredGoal goal;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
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
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('목표 삭제'),
          content: const Text('이 목표를 서버와 이 기기에서 지웁니다.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('삭제'),
            ),
          ],
        );
      },
    );
    if (confirmed == true && mounted) {
      await _delete();
    }
  }

  Future<void> _delete() async {
    setState(() => _deleting = true);
    try {
      await GoalSyncService.deleteGoal(_goal.id);
      try {
        await GoalReminders.instance.cancel(_goal.id);
      } catch (_) {
        _showMessage('목표는 지웠지만 시작 알림을 취소하지 못했습니다');
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (error) {
      _showMessage('목표를 지우지 못했습니다: $error');
    } finally {
      if (mounted) {
        setState(() => _deleting = false);
      }
    }
  }

  Future<void> _verify() async {
    final submittedAt = DateTime.now();
    final windowMessage = verificationWindowMessage(_goal, submittedAt);
    if (windowMessage != null) {
      _showMessage(windowMessage);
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
      final image = await photo.readAsBytes();
      final verdict = await _requestVerdict(
        image,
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
        await _stopControl();
      }
    } catch (error) {
      _showMessage('인증하지 못했습니다: $error');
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
    final response = await GeminiService(
      apiKey: apiKey,
    ).generateWithImage(_verdictPrompt(submittedAt), image, mimeType);
    return parseVerificationVerdict(response ?? '');
  }

  String _verdictPrompt(DateTime submittedAt) {
    final startAt = _goal.startAt;
    final endAt = _goal.endAt;
    final method = _goal.responseJson.isNotEmpty
        ? _goal.responseJson
        : _goal.verification;
    return '${GeminiPrompts.verifyEvidence}'
        '목표: ${_goal.text}\n'
        '인증 방법: $method\n'
        '시작시각: ${startAt == null ? '' : localIso8601(startAt)}\n'
        '종료시각: ${endAt == null ? '' : localIso8601(endAt)}\n'
        '제출시각: ${localIso8601(submittedAt)}\n';
  }

  Future<void> _stopControl() async {
    try {
      final result = await const YoutubeBlocker().stop();
      if (result == 'stopped') {
        _showMessage('인증을 통과해서 통제를 풀었습니다');
      }
    } catch (_) {
      _showMessage('인증은 통과했지만 통제를 풀지 못했습니다');
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final status = goalStatus(_goal, _now);
    final endAt = _goal.endAt;
    final passed = _goal.verdict == 'pass';
    final label = passed
        ? '인증 완료'
        : _verifying
        ? '판정 중'
        : '인증하기';
    return BPage(
      title: '상세',
      action: IconButton(
        onPressed: _verifying || _deleting ? null : _confirmDelete,
        icon: const Icon(Icons.delete_outline, color: BPalette.ink),
      ),
      bottom: BButton(
        label: label,
        icon: Icons.photo_camera_outlined,
        onPressed: passed || _verifying || _deleting ? null : _verify,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          BCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('목표', style: TextStyle(color: BPalette.muted)),
                const SizedBox(height: 6),
                Text(
                  _goal.text,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: BPalette.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          BCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Column(
              children: [
                BDivided(
                  children: [
                    if (_goal.startAt != null)
                      BKeyValue(
                        label: '인증 시작',
                        value: scheduleStamp(_goal.startAt!),
                      ),
                    if (endAt != null)
                      BKeyValue(label: '인증 종료', value: scheduleStamp(endAt)),
                    if (_goal.verification.isNotEmpty)
                      BKeyValue(label: '인증 방법', value: _goal.verification),
                    BKeyValue(
                      label: '패널티',
                      value: penaltyByCode(_goal.penalty).title,
                    ),
                  ],
                ),
                if (status != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: BStatusChip(status),
                    ),
                  ),
              ],
            ),
          ),
          if (endAt != null && status == GoalStatus.during) ...[
            const SizedBox(height: 16),
            Text(
              '종료까지 ${remainingClock(endAt, _now)}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: BPalette.muted),
            ),
          ],
          if (_goal.verdictReason.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              _goal.verdictReason,
              style: const TextStyle(color: BPalette.muted),
            ),
          ],
        ],
      ),
    );
  }
}
