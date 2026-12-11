import '../../services/api/account_score.dart';
import '../../services/api/goal_sync.dart';
import '../../services/api/server_login.dart';
import '../../services/api/session_token.dart';
import '../../services/api/sync_log.dart';
import '../../services/kakao/kakao_login.dart';

/// 카카오로 로그인하고 서버 세션을 연 뒤 목표를 맞춘다. 사용자가 취소하면 null.
Future<KakaoAccount?> connectKakao() async {
  final account = await signInWithKakao();
  if (account == null) {
    return null;
  }
  if (!await ServerLogin.signIn()) {
    throw StateError('서버 로그인에 실패했습니다');
  }
  try {
    await GoalSyncService.syncIfSignedIn();
  } catch (error, stackTrace) {
    logSyncError('d connect sync', error, stackTrace);
  }
  return account;
}

Future<void> disconnectKakao({required bool forget}) async {
  if (forget) {
    await deleteKakaoLogin();
  } else {
    await signOutKakao();
  }
  await clearSessionToken();
  await AccountScore.clear();
}

String dErrorText(Object error) =>
    error is StateError ? error.message : '$error';
