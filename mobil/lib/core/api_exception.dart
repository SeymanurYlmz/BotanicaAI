import 'package:dio/dio.dart';

/// Sozlesme 2.5: Her hata ayni bicimde doner:
/// {"error": {"code": "...", "message": "...", "fields": {...}}}
/// Frontend `code` alanina gore davranir, `message` kullaniciya gosterilir.
class ApiException implements Exception {
  final String code;
  final String message;
  final Map<String, dynamic>? fields;
  final int? statusCode;

  const ApiException({
    required this.code,
    required this.message,
    this.fields,
    this.statusCode,
  });

  factory ApiException.fromDio(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] is Map) {
      final err = data['error'] as Map;
      final rawFields = err['fields'];
      return ApiException(
        code: (err['code'] ?? 'INTERNAL_ERROR').toString(),
        message: (err['message'] ?? 'Beklenmeyen bir hata olustu.').toString(),
        fields: rawFields is Map<String, dynamic>
            ? rawFields
            : rawFields is Map
                ? Map<String, dynamic>.from(rawFields)
                : null,
        statusCode: e.response?.statusCode,
      );
    }
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout) {
      return const ApiException(
        code: 'NETWORK_ERROR',
        message: 'Sunucuya ulasilamadi. Internet baglantinizi kontrol edin.',
      );
    }
    return const ApiException(
      code: 'INTERNAL_ERROR',
      message: 'Beklenmeyen bir hata olustu.',
    );
  }

  @override
  String toString() => message;
}

/// Sozlesme 4.5: 60 saniyede sonuc gelmezse
class AnalysisTimeoutException implements Exception {
  const AnalysisTimeoutException();
  @override
  String toString() => 'Analiz zaman asimina ugradi. Lutfen tekrar deneyin.';
}
