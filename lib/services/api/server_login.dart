import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../kakao/kakao_login.dart';
import 'account_score.dart';
import 'api_base_url.dart';
import 'session_token.dart';
import 'sync_log.dart';

const _connectTimeout = Duration(seconds: 8);

class ServerLogin {
  ServerLogin._();

  /// Widget tests set this so opening the login screen does not call the server.
  static bool allowLogin = true;

  /// 카카오 액세스 토큰으로 `POST /login/`을 호출하고 서명 토큰을 저장한다.
  /// 성공하면 true. 테스트에서 꺼져 있으면 false.
  static Future<bool> signIn() async {
    if (!allowLogin) {
      return false;
    }
    final base = await apiBaseUrl();
    if (base == null) {
      throw StateError('.env에 API_BASE_URL을 설정하세요');
    }
    final access = await kakaoAccessToken();
    if (access == null) {
      throw StateError('액세스 토큰이 없습니다');
    }
    final session = await _postLogin(base: base, accessToken: access);
    await writeSessionToken(session.token);
    await AccountScore.write(session.score);
    return true;
  }

  static Future<({String token, int score})> _postLogin({
    required Uri base,
    required String accessToken,
  }) async {
    final uri = base.resolve('login/');
    if (kDebugMode) {
      logSyncDebug('POST $uri');
    }
    final client = HttpClient()..connectionTimeout = _connectTimeout;
    try {
      final request = await client.postUrl(uri);
      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json; charset=utf-8',
      );
      final bodyBytes = Uint8List.fromList(
        utf8.encode(jsonEncode({'accessToken': accessToken})),
      );
      request.contentLength = bodyBytes.length;
      request.add(bodyBytes);
      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException('${response.statusCode}: $body', uri: uri);
      }
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw FormatException('login', body);
      }
      final token = decoded['token'];
      final createdAt = decoded['createdAt'];
      final score = decoded['score'];
      if (token is! String ||
          token.isEmpty ||
          decoded['id'] is! int ||
          decoded['kakaoId'] is! int ||
          score is! int ||
          createdAt is! String) {
        throw FormatException('login', body);
      }
      DateTime.parse(createdAt);
      return (token: token, score: score);
    } finally {
      client.close();
    }
  }
}
