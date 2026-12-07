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
