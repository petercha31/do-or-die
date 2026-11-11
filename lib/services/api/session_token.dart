import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const _sessionKey = 'server_session_token';
const _storage = FlutterSecureStorage();

Future<void> writeSessionToken(String token) {
  return _storage.write(key: _sessionKey, value: token);
}

Future<String?> readSessionToken() {
  return _storage.read(key: _sessionKey);
}

Future<void> clearSessionToken() {
  return _storage.delete(key: _sessionKey);
}
