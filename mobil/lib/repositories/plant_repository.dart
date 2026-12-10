import '../core/api_client.dart';
import '../models/calendar_event.dart';
import '../models/care_log.dart';
import '../models/plant_detail.dart';
import '../models/plant_fact.dart';
import '../models/plant_summary.dart';

class PlantRepository {
  final ApiClient api;
  PlantRepository(this.api);

  Future<PlantSummary> addToLibrary({
    required int analysisId,
    required String nickname,
  }) async {
    final data = await api.post('/plants', body: {
      'analysis_id': analysisId,
      'nickname': nickname,
    });
    return PlantSummary.fromJson(data as Map<String, dynamic>);
  }

  Future<PagedResponse<PlantSummary>> list({String? search, int page = 1}) async {
    final data = await api.get('/plants', query: {
      if (search != null && search.isNotEmpty) 'search': search,
      'page': page,
      'limit': 20,
    });
    return PagedResponse.fromJson(
      data as Map<String, dynamic>,
      PlantSummary.fromJson,
    );
  }

  Future<PlantDetail> detail(int id) async {
    final data = await api.get('/plants/$id');
    return PlantDetail.fromJson(data as Map<String, dynamic>);
  }

  Future<CareLogResult> logCare({
    required int plantId,
    required String careType, // 'watering' | 'fertilizing'
    String? note,
  }) async {
    final data = await api.post('/plants/$plantId/care-logs', body: {
      'care_type': careType,
      'performed_at': DateTime.now().toUtc().toIso8601String(),
      if (note != null && note.isNotEmpty) 'note': note,
    });
    return CareLogResult.fromJson(data as Map<String, dynamic>);
  }

  Future<List<CalendarEvent>> calendar(int plantId) async {
    final data = await api.get('/plants/$plantId/calendar');
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => CalendarEvent.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return const [];
  }

  Future<PlantFact?> factOfTheDay() async {
    final data = await api.get('/facts/today');
    if (data == null) return null;
    return PlantFact.fromJson(data as Map<String, dynamic>);
  }

  Future<void> update(int plantId, {String? nickname, String? notes}) =>
      api.patch('/plants/$plantId', body: {
        if (nickname != null) 'nickname': nickname,
        if (notes != null) 'notes': notes,
      });

  Future<void> delete(int plantId) => api.delete('/plants/$plantId');
}
