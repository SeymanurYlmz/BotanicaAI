import 'care_recommendation.dart';
enum AnalysisStatus { pending, completed, failed }

class Analysis {
  final int id;
  final AnalysisStatus status;
  final String? photoUrl;      // photo_url
  final int? plantId;          // plant_id: null -> henuz takipte degil (BR-03)
  final String? detectedSpecies;
  final int? healthPercent;    // 0-100 (BR-02)
  final int? careScore;        // 0-10 (BR-02)
  final String? summaryText;
  final CareRecommendation? care;
  final DateTime? analyzedAt;
  final String? errorCode;
  final String? errorMessage;
  final String? recognitionStatus;

  const Analysis({
    required this.id,
    required this.status,
    this.photoUrl,
    this.plantId,
    this.detectedSpecies,
    this.healthPercent,
    this.careScore,
    this.summaryText,
    this.care,
    this.analyzedAt,
    this.errorCode,
    this.errorMessage,
    this.recognitionStatus,
  });

  bool get isCompleted => status == AnalysisStatus.completed;
  bool get isFailed => status == AnalysisStatus.failed;
  bool get isPending => status == AnalysisStatus.pending;

  factory Analysis.fromJson(Map<String, dynamic> j) {
    final rawStatus = j['status'] as String? ?? 'pending';
    final rawError = j['error'];
    Map<String, dynamic>? err;
    if (rawError is Map) err = Map<String, dynamic>.from(rawError);
    return Analysis(
      id: (j['id'] as num).toInt(),
      status: AnalysisStatus.values.asNameMap()[rawStatus] ??
          AnalysisStatus.pending,
      photoUrl: j['photo_url'],
      plantId: j['plant_id'] == null ? null : (j['plant_id'] as num).toInt(),
      detectedSpecies: j['detected_species'],
      healthPercent: (j['health_percent'] as num?)?.toInt(),
      careScore: (j['care_score'] as num?)?.toInt(),
      summaryText: j['summary_text'],
      care: j['care'] is Map
          ? CareRecommendation.fromJson(Map<String, dynamic>.from(j['care'] as Map))
          : null,
      analyzedAt:
          j['analyzed_at'] == null ? null : DateTime.parse(j['analyzed_at'] as String),
      errorCode: err?['code'],
      errorMessage: err?['message'],
      recognitionStatus: j['recognition_status'],
    );
  }
}
