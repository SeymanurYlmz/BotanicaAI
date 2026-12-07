import 'dart:async';

import 'package:dio/dio.dart';

import '../config.dart';
import 'api_exception.dart';
import 'session.dart';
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
  String absoluteUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    if (url.startsWith('http')) return url;
    final origin = AppConfig.baseUrl.replaceFirst(RegExp(r'/api/v1/?\$'), '');
    return origin + url;
  }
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
