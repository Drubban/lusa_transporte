import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Token y datos de sesion cifrados en el dispositivo (Keystore en Android).
class SecureStore {
  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';
  static const _expiresKey = 'auth_expires';

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  Future<void> saveSession({required String token, required String userJson, String? expiresAt}) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _userKey, value: userJson);
    if (expiresAt != null) {
      await _storage.write(key: _expiresKey, value: expiresAt);
    }
  }

  Future<String?> token() => _storage.read(key: _tokenKey);

  Future<String?> userJson() => _storage.read(key: _userKey);

  Future<DateTime?> expiresAt() async {
    final raw = await _storage.read(key: _expiresKey);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<void> clear() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
    await _storage.delete(key: _expiresKey);
  }
}
