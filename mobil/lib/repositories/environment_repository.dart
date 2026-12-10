import '../core/api_client.dart';
import '../models/environment_condition.dart';

class EnvironmentRepository {
  final ApiClient api;
  EnvironmentRepository(this.api);

  Future<EnvironmentCondition> create(EnvironmentCondition input) async {
    final data = await api.post('/environments', body: input.toJson());
    return EnvironmentCondition.fromJson(data as Map<String, dynamic>);
  }

  Future<EnvironmentCondition?> latest() async {
    final data = await api.get('/environments/latest');
    if (data == null) return null;
    return EnvironmentCondition.fromJson(data as Map<String, dynamic>);
  }
}
