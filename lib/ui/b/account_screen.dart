import 'package:flutter/material.dart';

import '../../services/api/account_score.dart';
import '../../services/api/goal_sync.dart';
import '../../services/api/server_login.dart';
import '../../services/api/session_token.dart';
import '../../services/api/sync_log.dart';
import '../../services/goals/goal_store.dart';
import '../../services/kakao/kakao_login.dart';
import 'goal_status.dart';
import 'penalty_status_screen.dart';
import 'widgets/b_button.dart';
import 'widgets/b_card.dart';
import 'widgets/b_page.dart';
import 'widgets/b_palette.dart';
import 'widgets/b_rows.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  KakaoAccount? _account;
  var _signingIn = false;
  var _signingOut = false;
  var _deleting = false;
  var _activePenalties = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final account = await signedInKakaoAccount();
    if (!mounted || account == null) {
      return;
    }
    if (!await _establishServerSession('account load') || !mounted) {
      return;
    }
    final goals = await _activeCount();
    if (!mounted) {
      return;
    }
    setState(() {
      _account = account;
      _activePenalties = goals;
    });
  }

  Future<int> _activeCount() async {
    try {
      final goals = await GoalStore.instance.list();
      final now = DateTime.now();
      return goals
          .where(
            (goal) =>
                goal.penalty != 'none' &&
                goalStatus(goal, now) == GoalStatus.during,
          )
          .length;
    } catch (_) {
      return 0;
    }
  }

  Future<bool> _establishServerSession(String context) async {
    try {
      if (!await ServerLogin.signIn()) {
        return false;
      }
    } catch (error, stackTrace) {
      logSyncError('$context server login', error, stackTrace);
      _showMessage('서버 로그인에 실패했습니다: $error');
      return false;
    }
    try {
      await GoalSyncService.syncIfSignedIn();
    } catch (error, stackTrace) {
      logSyncError('$context syncIfSignedIn', error, stackTrace);
      _showMessage('서버와 목표를 맞추지 못했습니다: $error');
    }
    return true;
  }

  Future<void> _signIn() async {
    setState(() => _signingIn = true);
    try {
      final account = await signInWithKakao();
      if (!mounted) {
        return;
      }
      if (account == null) {
        _showMessage('로그인을 취소했습니다');
        return;
      }
      if (!await _establishServerSession('account sign in') || !mounted) {
        return;
      }
      setState(() => _account = account);
      final count = await _activeCount();
      if (mounted) {
        setState(() => _activePenalties = count);
      }
    } catch (error) {
      _showMessage('로그인하지 못했습니다: $error');
    } finally {
      if (mounted) {
        setState(() => _signingIn = false);
      }
    }
  }

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    try {
      await signOutKakao();
      await clearSessionToken();
      await AccountScore.clear();
      if (mounted) {
        setState(() => _account = null);
      }
    } catch (error) {
      _showMessage('로그아웃하지 못했습니다: $error');
    } finally {
      if (mounted) {
        setState(() => _signingOut = false);
      }
    }
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('로그인 정보 삭제'),
          content: const Text('카카오 연결을 끊고 이 기기에 저장된 로그인 정보를 지웁니다.'),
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
    if (confirmed != true || !mounted) {
      return;
    }
    setState(() => _deleting = true);
    try {
      await deleteKakaoLogin();
      await clearSessionToken();
      await AccountScore.clear();
      if (mounted) {
        setState(() => _account = null);
        _showMessage('로그인 정보를 지웠습니다');
      }
    } catch (error) {
      _showMessage('로그인 정보를 지우지 못했습니다: $error');
    } finally {
      if (mounted) {
        setState(() => _deleting = false);
      }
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
    final account = _account;
    final busy = _signingIn || _signingOut || _deleting;
    if (account == null) {
      return BPage(
        title: '로그인',
        bottom: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            BButton(
              label: _signingIn ? '로그인 중' : '카카오로 로그인',
              onPressed: busy ? null : _signIn,
            ),
            TextButton(
              onPressed: busy ? null : _confirmDelete,
              child: Text(_deleting ? '삭제 중' : '로그인 정보 삭제'),
            ),
          ],
        ),
        body: const Padding(
          padding: EdgeInsets.all(20),
          child: Text('카카오 계정으로 로그인합니다', style: TextStyle(color: BPalette.ink)),
        ),
      );
    }
    return BPage(
      title: '내정보',
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BButton(
            label: _signingOut ? '로그아웃 중' : '로그아웃',
            outlined: true,
            onPressed: busy ? null : _signOut,
          ),
          TextButton(
            onPressed: busy ? null : _confirmDelete,
            child: Text(_deleting ? '삭제 중' : '로그인 정보 삭제'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        children: [
          BCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: BDivided(
              children: [
                BKeyValue(label: '닉네임', value: account.nickname ?? '-'),
                BKeyValue(label: '이메일', value: account.email ?? '-'),
                ValueListenableBuilder<int>(
                  valueListenable: AccountScore.score,
                  builder: (context, score, child) {
                    return BKeyValue(label: '점수', value: '$score');
                  },
                ),
                BKeyValue(label: '로그인', value: '카카오'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          BCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              title: const Text(
                '패널티 현황',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_activePenalties > 0)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: BPalette.accent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        child: Text(
                          '적용 중 $_activePenalties',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  const Icon(Icons.chevron_right, color: BPalette.muted),
                ],
              ),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => const PenaltyStatusScreen(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
