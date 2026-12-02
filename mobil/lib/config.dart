/// Uygulama yapilandirmasi.
///
/// Sozlesme (BotanicaAI API Sozlesmesi Rehberi, Bolum 2.1):
/// Lokal:  http://localhost:8000/api/v1
/// Mock sunucu icin: --dart-define=API_BASE_URL=http://localhost:4010/api/v1
class AppConfig {
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000/api/v1',
  );

  /// Sozlesme 4.5: 2 saniyede bir sonuc sorgula
  static const Duration pollInterval = Duration(seconds: 2);

  /// Sozlesme 4.5: 30 deneme = 60 saniye, sonra "tekrar dene"
  static const int maxPollAttempts = 30;

  /// Sozlesme 4.4: Fotograf boyut siniri
  static const int maxPhotoBytes = 10 * 1024 * 1024; // 10 MB
}
