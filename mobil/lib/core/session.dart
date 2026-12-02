import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/user.dart';

/// Token + kullanici bilgisini guvenli saklama.
/// Sifre/token gibi hassas alanlar hicbir yantta loglanmamali (Sozlesme 8.1).
class SessionManager {
  static const _kAccess = 'access_token';
  static const _kRefresh = 'refresh_token';
  static const _kUser = 'user_json';

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  String? _accessToken;
  String? _refreshToken;
  User? cachedUser;

  String? get accessToken => _accessToken;
  String? get refreshToken => _refreshToken;

  Future<void> init() async {
    _accessToken = await _storage.read(key: _kAccess);
    _refreshToken = await _storage.read(key: _kRefresh);
    final raw = await _storage.read(key: _kUser);
    if (raw != null) {
      try {
        cachedUser = User.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {/* bozuk cache yoksayilir */}
    }
  }

  Future<void> saveTokens({required String accessToken, required String refreshToken}) async {
    _accessToken = accessToken;
    _refreshToken = refreshToken;
    await _storage.write(key: _kAccess, value: accessToken);
    await _storage.write(key: _kRefresh, value: refreshToken);
  }

  Future<void> saveUser(User user) async {
    cachedUser = user;
    await _storage.write(key: _kUser, value: jsonEncode(user.toJson()));
  }

  Future<void> clear() async {
    _accessToken = null;
    _refreshToken = null;
    cachedUser = null;
    await _storage.deleteAll();
  }
}
