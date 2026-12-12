class AppConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000/api/v1',
  );
  static const Duration pollInterval = Duration(seconds: 2);
  static const int maxPollAttempts = 30;
  static const int maxPhotoBytes = 10 * 1024 * 1024; // 10 MB
  static const bool demoMode = false;
}
