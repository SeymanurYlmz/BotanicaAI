import 'analysis.dart';
import 'care_reminder.dart';

/// Sozlesme 4.8: GET /plants/{id}
/// Bilgi + Bakim + Takvim sekmelerinin verisini tek yanitta verir.
class PlantDetail {
  final int id;
  final String nickname;
  final String? notes;
  final String? species;
  final Analysis? latestAnalysis;
  final List<CareReminder> reminders;
  final List<AnalysisHistoryEntry> analysisHistory;

  const PlantDetail({
    required this.id,
    required this.nickname,
    this.notes,
    this.species,
    this.latestAnalysis,
    this.reminders = const [],
    this.analysisHistory = const [],
  });

  factory PlantDetail.fromJson(Map<String, dynamic> j) => PlantDetail(
        id: (j['id'] as num).toInt(),
        nickname: j['nickname'] ?? '',
        notes: j['notes'],
        species: j['species'],
        latestAnalysis: j['latest_analysis'] is Map
            ? Analysis.fromJson(
                Map<String, dynamic>.from(j['latest_analysis'] as Map))
            : null,
        reminders: j['reminders'] is List
            ? (j['reminders'] as List)
                .whereType<Map>()
                .map((e) =>
                    CareReminder.fromJson(Map<String, dynamic>.from(e)))
                .toList()
            : const [],
        analysisHistory: j['analysis_history'] is List
            ? (j['analysis_history'] as List)
                .whereType<Map>()
                .map((e) => AnalysisHistoryEntry.fromJson(
                    Map<String, dynamic>.from(e)))
                .toList()
            : const [],
      );
}

class AnalysisHistoryEntry {
  final int id;
  final int? healthPercent;
  final DateTime? analyzedAt;

  const AnalysisHistoryEntry({required this.id, this.healthPercent, this.analyzedAt});

  factory AnalysisHistoryEntry.fromJson(Map<String, dynamic> j) =>
      AnalysisHistoryEntry(
        id: (j['id'] as num).toInt(),
        healthPercent: (j['health_percent'] as num?)?.toInt(),
        analyzedAt: j['analyzed_at'] == null
            ? null
            : DateTime.parse(j['analyzed_at'] as String),
      );
}
