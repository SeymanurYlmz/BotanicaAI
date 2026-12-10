import '../core/api_client.dart';
import '../models/auth_response.dart';

class AuthRepository {
  final ApiClient api;
  AuthRepository(this.api);

  Future<AuthResponse> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final data = await api.post('/auth/register', body: {
      'full_name': fullName,
      'email': email,
      'password': password,
    });
    return AuthResponse.fromJson(data as Map<String, dynamic>);
  }

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final data = await api.post('/auth/login', body: {
      'email': email,
      'password': password,
    });
    return AuthResponse.fromJson(data as Map<String, dynamic>);
  }

  Future<void> logout() => api.post('/auth/logout');
}
