import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'penalty_status_screen.dart';
import '../../services/api/account_score.dart';
import '../../services/api/goal_sync.dart';
import '../../services/api/server_login.dart';
import '../../services/api/session_token.dart';
import '../../services/api/sync_log.dart';
import '../../services/kakao/kakao_login.dart';
import 'widgets/app_button.dart';
import 'widgets/section_label.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  KakaoAccount? _account;
  String? _accessToken;
  var _signingIn = false;
  var _signingOut = false;
  var _deleting = false;

  @override
  void initState() {
    super.initState();
    _loadSignedIn();
  }

  Future<void> _loadSignedIn() async {
    final account = await signedInKakaoAccount();
    if (!mounted || account == null) {
      return;
    }
    final serverReady = await _establishServerSession('_loadSignedIn');
    if (!serverReady || !mounted) {
      return;
    }
    final token = await kakaoAccessToken();
    setState(() {
      _account = account;
      _accessToken = token;
    });
  }

  Future<void> _signIn() async {
    if (kDebugMode) {
      debugPrint('[login] 카카오 로그인 버튼 탭');
    }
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
      final serverReady = await _establishServerSession('_signIn');
      if (!serverReady || !mounted) {
        return;
      }
      final token = await kakaoAccessToken();
      if (!mounted) {
        return;
      }
      setState(() {
        _account = account;
        _accessToken = token;
      });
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
      if (!mounted) {
        return;
      }
      setState(() {
        _account = null;
        _accessToken = null;
      });
    } catch (error) {
      _showMessage('로그아웃하지 못했습니다: $error');
    } finally {
      if (mounted) {
        setState(() => _signingOut = false);
      }
    }
  }

  Future<void> _confirmDeleteLogin() async {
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
    await _deleteLogin();
  }

  Future<void> _deleteLogin() async {
    setState(() => _deleting = true);
    try {
      await deleteKakaoLogin();
      await clearSessionToken();
      await AccountScore.clear();
      if (!mounted) {
        return;
      }
      setState(() {
        _account = null;
        _accessToken = null;
      });
      _showMessage('로그인 정보를 지웠습니다');
    } catch (error) {
      _showMessage('로그인 정보를 지우지 못했습니다: $error');
    } finally {
      if (mounted) {
        setState(() => _deleting = false);
      }
    }
  }

  bool get _busy => _signingIn || _signingOut || _deleting;

  VoidCallback? _buttonAction() {
    if (_busy) {
      return null;
    }
    if (_account != null) {
      return _signOut;
    }
    return _signIn;
  }

  /// 서버 로그인이 성공한 뒤에만 목표를 가져온다. 실패하면 내정보를 열지 않는다.
  Future<bool> _establishServerSession(String context) async {
    try {
      final ready = await ServerLogin.signIn();
      if (!ready) {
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

  void _openPenaltyStatus() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => const PenaltyStatusScreen(),
      ),
    );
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
    return Scaffold(
      appBar: AppBar(title: Text(_account == null ? '로그인' : '내정보')),
      body: SafeArea(
        child: _account == null ? _signedOutBody() : _signedInBody(),
      ),
    );
  }

  Widget _signedOutBody() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionLabel('계정'),
                  SizedBox(height: 8),
                  Text('카카오 계정으로 로그인합니다'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          AppButton(
            label: _buttonLabel(
              signedIn: false,
              signingIn: _signingIn,
              signingOut: false,
            ),
            onPressed: _buttonAction(),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.center,
            child: TextButton(
              onPressed: _busy ? null : _confirmDeleteLogin,
              child: Text(_deleting ? '삭제 중' : '로그인 정보 삭제'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _signedInBody() {
    final account = _account;
    if (account == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: _AccountInfo(account: account, accessToken: _accessToken),
            ),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _busy ? null : _openPenaltyStatus,
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.primary,
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('패널티 현황'),
            ),
          ),
          const SizedBox(height: 16),
          AppButton(
            label: _buttonLabel(
              signedIn: true,
              signingIn: false,
              signingOut: _signingOut,
            ),
            onPressed: _buttonAction(),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.center,
            child: TextButton(
              onPressed: _busy ? null : _confirmDeleteLogin,
              child: Text(_deleting ? '삭제 중' : '로그인 정보 삭제'),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountInfo extends StatelessWidget {
  const _AccountInfo({required this.account, this.accessToken});

  final KakaoAccount account;
  final String? accessToken;

  @override
  Widget build(BuildContext context) {
    final nickname = account.nickname;
    final email = account.email;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('회원번호'),
        const SizedBox(height: 8),
        Text('${account.id}'),
        if (nickname != null) ...[
          const SizedBox(height: 24),
          const SectionLabel('닉네임'),
          const SizedBox(height: 8),
          Text(nickname),
        ],
        if (email != null) ...[
          const SizedBox(height: 24),
          const SectionLabel('이메일'),
          const SizedBox(height: 8),
          Text(email),
        ],
        if (accessToken != null) ...[
          const SizedBox(height: 24),
          const SectionLabel('액세스 토큰'),
          const SizedBox(height: 8),
          SelectableText(accessToken!, style: const TextStyle(fontSize: 12)),
        ],
      ],
    );
  }
}

String _buttonLabel({
  required bool signedIn,
  required bool signingIn,
  required bool signingOut,
}) {
  if (signingOut) {
    return '로그아웃 중';
  }
  if (signedIn) {
    return '로그아웃';
  }
  if (signingIn) {
    return '로그인 중';
  }
  return '카카오로 로그인';
}
