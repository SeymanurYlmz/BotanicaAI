import 'user.dart';

/// Sozlesme 4.1 / 4.2: {user, access_token, refresh_token}
class AuthResponse {
  final User user;
  final String accessToken;
  final String refreshToken;

  const AuthResponse({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> j) => AuthResponse(
        user: User.fromJson(j['user'] as Map<String, dynamic>),
        accessToken: j['access_token'] as String,
        refreshToken: j['refresh_token'] as String,
      );
}
