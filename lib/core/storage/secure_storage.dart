import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorage {
  static final _storage = const FlutterSecureStorage();

  static Future<void> saveToken(String token) =>
      _storage.write(key: 'jwt_token', value: token);

  static Future<String?> readToken() => _storage.read(key: 'jwt_token');

  static Future<void> deleteToken() => _storage.delete(key: 'jwt_token');

  static Future<void> saveUserId(String userId) =>
      _storage.write(key: 'user_id', value: userId);

  static Future<String?> readUserId() => _storage.read(key: 'user_id');

  static Future<void> deleteUserId() => _storage.delete(key: 'user_id');
}
