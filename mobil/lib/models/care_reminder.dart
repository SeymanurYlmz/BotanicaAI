/// Sozlesme 4.8: Bitki detayindaki `reminders` listesi elemani.
enum CareType { watering, fertilizing }

extension CareTypeX on CareType {
  String get tr => switch (this) {
        CareType.watering => 'Sulama',
        CareType.fertilizing => 'Gubreleme',
      };
}

class CareReminder {
  final int id;
  final CareType careType;
  final int intervalDays;
  final DateTime nextDueDate;
  final bool isActive;

  const CareReminder({
    required this.id,
    required this.careType,
    required this.intervalDays,
    required this.nextDueDate,
    required this.isActive,
  });

  factory CareReminder.fromJson(Map<String, dynamic> j) => CareReminder(
        id: (j['id'] as num).toInt(),
        careType: CareType.values.asNameMap()[j['care_type']] ??
            CareType.watering,
        intervalDays: (j['interval_days'] as num).toInt(),
        nextDueDate: DateTime.parse(j['next_due_date'] as String),
        isActive: j['is_active'] as bool? ?? true,
      );
}
