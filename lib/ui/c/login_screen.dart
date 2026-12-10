import 'package:flutter/material.dart';

import '../../services/api/goal_sync.dart';
import '../../services/api/server_login.dart';
import '../../services/api/sync_log.dart';
import '../../services/kakao/kakao_login.dart';
import 'palette.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  var _busy = false;

  Future<void> _kakao() async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      final account = await signInWithKakao();
      if (!mounted) {
        return;
      }
      if (account == null) {
        _message('로그인을 취소했습니다');
        return;
      }
      try {
        if (!await ServerLogin.signIn()) {
          _message('서버 로그인에 실패했습니다');
          return;
        }
      } catch (error, stackTrace) {
        logSyncError('c login server', error, stackTrace);
        _message('서버 로그인에 실패했습니다: $error');
        return;
      }
      try {
        await GoalSyncService.syncIfSignedIn();
      } catch (error, stackTrace) {
        logSyncError('c login sync', error, stackTrace);
      }
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop(true);
    } catch (error) {
      _message('로그인하지 못했습니다: $error');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _message(String text) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CPalette.page,
      appBar: AppBar(title: const Text('로그인')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          child: Column(
            children: [
              const Spacer(),
              const Text(
                'do or die',
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  decoration: TextDecoration.underline,
                  decorationThickness: 2,
                ),
              ),
              const SizedBox(height: 12),
              const Text('카카오로 시작합니다.', style: TextStyle(color: CPalette.muted, fontSize: 16)),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: TextButton(
                  onPressed: _busy ? null : _kakao,
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFFFEE500),
                    foregroundColor: const Color(0xFF191919),
                    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                  ),
                  child: Text(_busy ? '로그인 중' : '카카오로 계속'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
