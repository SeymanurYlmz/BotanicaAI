import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../core/session.dart';
import '../models/auth_response.dart';
import '../models/user.dart';
import '../repositories/analysis_repository.dart';
import '../repositories/auth_repository.dart';
import '../repositories/environment_repository.dart';
import '../repositories/plant_repository.dart';
import '../repositories/profile_repository.dart';

/// Oturum durumunu ve repository'leri tutan ana state.
/// Provider ile sunulur.
class AppState extends ChangeNotifier {
  final SessionManager session = SessionManager();
  late final ApiClient api;
  late final AuthRepository auth;
  late final EnvironmentRepository environments;
  late final AnalysisRepository analyses;
  late final PlantRepository plants;
  late final ProfileRepository profile;

  User? user;

  AppState() {
    api = ApiClient(session);
    auth = AuthRepository(api);
    environments = EnvironmentRepository(api);
    analyses = AnalysisRepository(api);
    plants = PlantRepository(api);
    profile = ProfileRepository(api);
  }

    /// GECICI: backend hazir olana kadar giris ekranini atla.
  static const bool devSkipLogin = true;

  bool get isLoggedIn => devSkipLogin || (session.accessToken != null && user != null);

  Future<void> init() async {
    await session.init();
    user = session.cachedUser;
    notifyListeners();
  }

  Future<void> _applyAuth(AuthResponse res) async {
    user = res.user;
    await session.saveTokens(
      accessToken: res.accessToken,
      refreshToken: res.refreshToken,
    );
    await session.saveUser(res.user);
    notifyListeners();
  }

  Future<void> login({required String email, required String password}) async {
    final res = await auth.login(email: email, password: password);
    await _applyAuth(res);
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final res = await auth.register(
      fullName: fullName,
      email: email,
      password: password,
    );
    await _applyAuth(res);
  }

  Future<void> logout() async {
    try {
      await auth.logout();
    } catch (_) {/* agir hata cikisi engellemez */}
    await session.clear();
    user = null;
    notifyListeners();
  }

  /// ApiClient 401 -> refresh basarisiz oldugunda oturumu temizler;
  /// UI'in giris ekranina dusmesi icin cagrilir.
  void onSessionExpired() {
    user = null;
    notifyListeners();
  }
}
