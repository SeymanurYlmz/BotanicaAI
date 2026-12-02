/// Sozlesme 4.9: POST /plants/{id}/care-logs
/// Istek: {care_type, performed_at (ISO 8601 UTC), note}
/// Yanit 201: {id, care_type, next_due_date}
class CareLogResult {
  final int id;
  final String careType;
  final DateTime nextDueDate;

  const CareLogResult({
    required this.id,
    required this.careType,
    required this.nextDueDate,
  });

  factory CareLogResult.fromJson(Map<String, dynamic> j) => CareLogResult(
        id: (j['id'] as num).toInt(),
        careType: j['care_type'] ?? 'watering',
        nextDueDate: DateTime.parse(j['next_due_date'] as String),
      );
}
