import '../core/api_client.dart';
import '../models/calendar_event.dart';
import '../models/care_log.dart';
import '../models/plant_detail.dart';
import '../models/plant_fact.dart';
import '../models/plant_summary.dart';

/// Sozlesme 4.6 / 4.7 / 4.8 / 4.9 / 4.10
class PlantRepository {
  final ApiClient api;
  PlantRepository(this.api);

  /// Sozlesme 4.6: Takibe Ekle.
  /// Backend bu cagriyla plants kaydini olusturur, analizi baglar ve
  /// watering_interval_days'e gore sulama hatirlatcisini OTOMATIK olusturur.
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

  /// Sozlesme 4.7: Kitaplik. ?search=&page=&limit= (varsayilan limit 20, en fazla 50)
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

  /// Sozlesme 4.8: Bilgi + Bakim + Takvim sekmelerinin verisi tek yanitta.
  Future<PlantDetail> detail(int id) async {
    final data = await api.get('/plants/$id');
    return PlantDetail.fromJson(data as Map<String, dynamic>);
  }

  /// Sozlesme 4.9: "Suladim". Yanittaki yeni next_due_date'i ekranda hemen goster.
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

  /// FR-30: Gunluk bilgi bildirimi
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

  /// BR-08: Silme soft delete'tir (deleted_at).
  Future<void> delete(int plantId) => api.delete('/plants/$plantId');
}
