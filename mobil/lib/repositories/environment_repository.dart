import '../core/api_client.dart';
import '../models/environment_condition.dart';

/// Sozlesme 4.3 + Bolum 5
class EnvironmentRepository {
  final ApiClient api;
  EnvironmentRepository(this.api);

  /// Yanit 201: {id, recorded_at, ...gonderilen alanlar}
  Future<EnvironmentCondition> create(EnvironmentCondition input) async {
    final data = await api.post('/environments', body: input.toJson());
    return EnvironmentCondition.fromJson(data as Map<String, dynamic>);
  }

  /// FR-10: Son giren ortam bilgisini sonraki analizlerde tekrar kullan.
  Future<EnvironmentCondition?> latest() async {
    final data = await api.get('/environments/latest');
    if (data == null) return null;
    return EnvironmentCondition.fromJson(data as Map<String, dynamic>);
  }
}
