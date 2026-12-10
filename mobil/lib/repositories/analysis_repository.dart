import 'dart:io';

import 'package:dio/dio.dart';

import '../config.dart';
import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../models/analysis.dart';

class AnalysisRepository {
  final ApiClient api;
  AnalysisRepository(this.api);

  Future<Analysis> start({
    required File photo,
    int? environmentId,
    int? plantId,
  }) async {
    final size = await photo.length();
    if (size > AppConfig.maxPhotoBytes) {
      throw const ApiException(
        code: 'FILE_TOO_LARGE',
        message: 'Fotograf 10 MB sinirini asiyor. Daha kucuk bir fotograf secin.',
      );
    }
    final form = FormData.fromMap({
      'photo': await MultipartFile.fromFile(
        photo.path,
        filename: photo.path.split(Platform.pathSeparator).last,
      ),
      if (environmentId != null) 'environment_id': environmentId,
      if (plantId != null) 'plant_id': plantId,
    });
    final data = await api.postMultipart('/analyses', form);
    return Analysis.fromJson(data as Map<String, dynamic>);
  }

  Future<Analysis> getById(int id) async {
    final data = await api.get('/analyses/$id');
    return Analysis.fromJson(data as Map<String, dynamic>);
  }

  Future<Analysis> waitForResult(int id) async {
    for (var i = 0; i < AppConfig.maxPollAttempts; i++) {
      await Future.delayed(AppConfig.pollInterval);
      final analysis = await getById(id);
      if (!analysis.isPending) return analysis;
    }
    throw const AnalysisTimeoutException();
  }
}
