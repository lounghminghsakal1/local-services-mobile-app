import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the JWT (and the user it belongs to) in the Keychain / Keystore.
/// The token is cached in memory so the Dio interceptor can read it synchronously.
class SessionStorage {
  SessionStorage(this._secure);

  static const _tokenKey = 'auth_token';
  static const _userKey = 'auth_user';

  final FlutterSecureStorage _secure;
  String? _token;
  Map<String, dynamic>? _user;

  String? get token => _token;
  Map<String, dynamic>? get user => _user;

  Future<void> load() async {
    try {
      _token = await _secure.read(key: _tokenKey);
      final raw = await _secure.read(key: _userKey);
      _user = raw == null ? null : jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      // Corrupt or unreadable storage: start signed out.
      _token = null;
      _user = null;
    }
  }

  Future<void> save({required String token, required Map<String, dynamic> user}) async {
    _token = token;
    _user = user;
    await _secure.write(key: _tokenKey, value: token);
    await _secure.write(key: _userKey, value: jsonEncode(user));
  }

  Future<void> clear() async {
    _token = null;
    _user = null;
    await _secure.delete(key: _tokenKey);
    await _secure.delete(key: _userKey);
  }

  /// Reads the `exp` claim of the JWT; `true` when it is missing or in the past.
  bool get isTokenExpired {
    final t = _token;
    if (t == null) return true;
    try {
      final parts = t.split('.');
      if (parts.length != 3) return false;
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      final exp = payload is Map ? payload['exp'] : null;
      if (exp is! num) return false;
      final expiry = DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000, isUtc: true);
      return DateTime.now().toUtc().isAfter(expiry);
    } catch (_) {
      return false;
    }
  }
}

/// Small, non-sensitive flags (e.g. "intro seen").
class AppPrefs {
  AppPrefs(this._prefs);
  final SharedPreferences _prefs;

  static const _introSeenKey = 'intro_seen';

  bool get introSeen => _prefs.getBool(_introSeenKey) ?? false;
  Future<void> setIntroSeen() => _prefs.setBool(_introSeenKey, true);
}

/// Both are created in `main()` before `runApp` and injected with overrides.
final sessionStorageProvider = Provider<SessionStorage>((_) => throw UnimplementedError());
final appPrefsProvider = Provider<AppPrefs>((_) => throw UnimplementedError());
