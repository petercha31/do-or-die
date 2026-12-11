import 'package:flutter/material.dart';

import '../../penalty_option.dart';
import '../../services/api/account_score.dart';
import '../../services/api/goal_sync.dart';
import '../../services/api/server_login.dart';
import '../../services/api/sync_log.dart';
import '../../services/goals/goal_status.dart';
import '../../services/goals/goal_store.dart';
import '../../services/kakao/kakao_login.dart';
import 'format.dart';
import 'palette.dart';
import 'session.dart';
import 'settings_screen.dart';
import 'widgets.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  KakaoAccount? _account;
  var _locked = const <StoredGoal>[];
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    KakaoAccount? account;
    try {
      account = await signedInKakaoAccount();
    } catch (error, stackTrace) {
      logSyncError('d account load', error, stackTrace);
    }
    if (account != null) {
      try {
        if (await ServerLogin.signIn()) {
          await GoalSyncService.syncIfSignedIn();
        }
      } catch (error, stackTrace) {
        logSyncError('d account session', error, stackTrace);
      }
    }
    final locked = await _lockedGoals();
    if (mounted) {
      setState(() {
        _account = account;
        _locked = locked;
      });
    }
  }

  Future<List<StoredGoal>> _lockedGoals() async {
    try {
      final now = DateTime.now();
      final goals = await GoalStore.instance.listChronological();
      return [
        for (final goal in goals)
          if (goal.penalty != 'none' &&
              goalStatus(goal, now) == GoalStatus.during)
            goal,
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        dToast(context, dErrorText(error));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _signIn() => _run(() async {
    final account = await connectKakao();
    if (!mounted) {
      return;
    }
    if (account == null) {
      dToast(context, '로그인을 취소했습니다');
      return;
    }
    final locked = await _lockedGoals();
    if (mounted) {
      setState(() {
        _account = account;
        _locked = locked;
      });
    }
  });

  Future<void> _signOut({required bool forget}) => _run(() async {
    await disconnectKakao(forget: forget);
    if (mounted) {
      setState(() => _account = null);
      dToast(context, forget ? '로그인 정보를 지웠습니다' : '로그아웃했습니다');
    }
  });

  Future<void> _confirmForget() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('로그인 정보 삭제'),
        content: const Text('카카오 연결을 끊고 이 기기의 로그인 정보를 지웁니다.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('삭제', style: TextStyle(color: DPalette.fail)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _signOut(forget: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final account = _account;
    return DPage(
      title: '내 정보',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          DCard(
            color: DPalette.ink,
            borderColor: DPalette.ink,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DLabel(
                  account == null ? '로그인 전' : account.nickname ?? '카카오 계정',
                  color: DPalette.signal,
                ),
                const SizedBox(height: 8),
                ValueListenableBuilder<int>(
                  valueListenable: AccountScore.score,
                  builder: (context, score, child) => Text(
                    '$score점',
                    style: const TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  account == null
                      ? '로그인하면 약속과 점수가 서버에 남습니다.'
                      : account.email ?? '지킨 약속만큼 점수가 쌓입니다.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const DLabel('지금 걸린 잠금'),
          const SizedBox(height: 10),
          if (_locked.isEmpty)
            const DCard(
              child: Text(
                '잠긴 앱이 없습니다',
                style: TextStyle(color: DPalette.sub),
              ),
            )
          else
            DCard(
              padding: EdgeInsets.zero,
              child: DDivided(
                children: [
                  for (final goal in _locked)
                    DInfoRow(
                      label: penaltyByCode(goal.penalty).title,
                      value: goal.text,
                      detail: goal.endAt == null
                          ? ''
                          : '${dClock(goal.endAt!)}에 풀립니다',
                    ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          DCard(
            padding: EdgeInsets.zero,
            onTap: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (context) => const SettingsScreen(),
              ),
            ),
            child: const ListTile(
              contentPadding: EdgeInsets.symmetric(horizontal: 20),
              leading: Icon(Icons.tune, color: DPalette.ink),
              title: Text(
                '권한 설정',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              trailing: Icon(Icons.chevron_right, color: DPalette.sub),
            ),
          ),
          const SizedBox(height: 24),
          if (account == null)
            DButton(
              label: _busy ? '로그인 중' : '카카오로 로그인',
              tone: DTone.kakao,
              onPressed: _busy ? null : _signIn,
            )
          else
            DButton(
              label: _busy ? '처리 중' : '로그아웃',
              tone: DTone.ghost,
              onPressed: _busy ? null : () => _signOut(forget: false),
            ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _busy ? null : _confirmForget,
            child: const Text(
              '로그인 정보 삭제',
              style: TextStyle(color: DPalette.sub),
            ),
          ),
        ],
      ),
    );
  }
}
