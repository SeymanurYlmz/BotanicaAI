import 'dart:async';

import 'package:dio/dio.dart';

import '../config.dart';
import 'api_exception.dart';
import 'session.dart';

/// Tum isteklerin tek gecis noktasi.
///
/// - Sozlesme 2.3: Access token her istekte `Authorization: Bearer ...` olarak eklenir.
///   401 donerse `POST /auth/refresh` ile sessiz yenileme yapilip istek tekrarlanir.
///   Refresh de gecersizse oturum temizlenir (AppState giris ekranina duser).
/// - Sozlesme 2.5: Tum hatalar [ApiException] olarak normalize edilir.
class ApiClient {
  final SessionManager session;
  late final Dio dio;

  bool _refreshing = false;
  final List<Completer<String>> _refreshWaiters = [];

  ApiClient(this.session) {
    dio = Dio(BaseOptions(
      baseUrl: AppConfig.baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 20),
      contentType: 'application/json',
    ));
  }

  Map<String, dynamic> _headers() => session.accessToken != null
      ? {'Authorization': 'Bearer ${session.accessToken}'}
      : const {};

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _run(() => dio.get(path, queryParameters: query, options: Options(headers: _headers())));

  Future<dynamic> post(String path, {Map<String, dynamic>? body}) =>
      _run(() => dio.post(path, data: body ?? const {}, options: Options(headers: _headers())));

  Future<dynamic> patch(String path, {Map<String, dynamic>? body}) =>
      _run(() => dio.patch(path, data: body ?? const {}, options: Options(headers: _headers())));

  Future<dynamic> delete(String path) =>
      _run(() => dio.delete(path, options: Options(headers: _headers())));

  /// Sozlesme 4.4: Fotograf yukleme multipart/form-data ile yapilir.
  Future<dynamic> postMultipart(String path, FormData form) =>
      _run(() => dio.post(path, data: form, options: Options(headers: _headers())));

  Future<dynamic> _run(Future<Response<dynamic>> Function() call) async {
    try {
      final res = await call();
      return res.data;
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        try {
          final token = await refreshAccessToken();
          final opts = e.requestOptions;
          opts.headers['Authorization'] = 'Bearer $token';
          final retry = await dio.fetch<dynamic>(opts);
          return retry.data;
        } on DioException catch (e2) {
          throw ApiException.fromDio(e2);
        } catch (_) {
          throw ApiException.fromDio(e);
        }
      }
      throw ApiException.fromDio(e);
    }
  }

  /// Sozlesme 2.3: Refresh token ile yeni access token alir.
  /// Es zamanli birden fazla 401 icin tek refresh yapilir (deduplication).
  Future<String> refreshAccessToken() async {
    if (_refreshing) {
      final c = Completer<String>();
      _refreshWaiters.add(c);
      return c.future;
    }
    _refreshing = true;
    try {
      final refreshToken = session.refreshToken;
      if (refreshToken == null) {
        throw const ApiException(code: 'TOKEN_EXPIRED', message: 'Oturum suresi doldu.');
      }
      final res = await Dio(BaseOptions(baseUrl: AppConfig.baseUrl)).post(
        '/auth/refresh',
        data: {'refresh_token': refreshToken},
      );
      final access = res.data['access_token'] as String;
      final newRefresh = res.data['refresh_token'] as String? ?? refreshToken;
      // Not: refresh istek govdesi openapi.yaml ile teyit edilmeli.
      await session.saveTokens(accessToken: access, refreshToken: newRefresh);
      for (final w in _refreshWaiters) {
        w.complete(access);
      }
      _refreshWaiters.clear();
      return access;
    } catch (e) {
      for (final w in _refreshWaiters) {
        w.completeError(e);
      }
      _refreshWaiters.clear();
      await session.clear();
      rethrow;
    } finally {
      _refreshing = false;
    }
  }
}
