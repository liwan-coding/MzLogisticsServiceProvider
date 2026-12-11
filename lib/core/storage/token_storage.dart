import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Auth token persistence.
///
/// Web uses SharedPreferences (localStorage) with a short timeout — secure
/// storage has hung session restore on Flutter web and left the app on splash.
/// Mobile keeps flutter_secure_storage.
class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
      : _secure = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static const _tokenKey = 'mz_provider_token';
  static const _timeout = Duration(seconds: 2);

  final FlutterSecureStorage _secure;
  String? _memory;

  Future<String?> read() async {
    if (_memory != null) return _memory;
    try {
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance().timeout(_timeout);
        _memory = prefs.getString(_tokenKey);
        return _memory;
      }
      _memory = await _secure.read(key: _tokenKey).timeout(_timeout);
      return _memory;
    } catch (_) {
      return _memory;
    }
  }

  Future<void> write(String token) async {
    _memory = token;
    try {
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance().timeout(_timeout);
        await prefs.setString(_tokenKey, token);
        return;
      }
      await _secure.write(key: _tokenKey, value: token).timeout(_timeout);
    } catch (_) {}
  }

  Future<void> clear() async {
    _memory = null;
    try {
      if (kIsWeb) {
        final prefs = await SharedPreferences.getInstance().timeout(_timeout);
        await prefs.remove(_tokenKey);
        return;
      }
      await _secure.delete(key: _tokenKey).timeout(_timeout);
    } catch (_) {}
  }
}
