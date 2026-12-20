class PlantCalendar {
  final String month;
  final List<CareLogEntry> logs;
  final List<UpcomingCare> upcoming;

  const PlantCalendar({
    required this.month,
    this.logs = const [],
    this.upcoming = const [],
  });

  factory PlantCalendar.fromJson(Map<String, dynamic> j) {
    List<T> list<T>(dynamic raw, T Function(Map<String, dynamic>) f) => raw is List
        ? raw.whereType<Map>().map((e) => f(Map<String, dynamic>.from(e))).toList()
        : const [];
    return PlantCalendar(
      month: j['month'] ?? '',
      logs: list(j['logs'], CareLogEntry.fromJson),
      upcoming: list(j['upcoming'], UpcomingCare.fromJson),
    );
  }
}

class CareLogEntry {
  final int id;
  final String careType; // 'watering' | 'fertilizing'
  final DateTime? performedAt;
  final String? note;

  const CareLogEntry({
    required this.id,
    required this.careType,
    this.performedAt,
    this.note,
  });

  factory CareLogEntry.fromJson(Map<String, dynamic> j) => CareLogEntry(
        id: (j['id'] as num).toInt(),
        careType: j['care_type'] ?? '',
        performedAt: j['performed_at'] == null
            ? null
            : DateTime.parse(j['performed_at'] as String),
        note: j['note'],
      );
}

class UpcomingCare {
  final String careType;
  final DateTime dueDate;

  const UpcomingCare({required this.careType, required this.dueDate});

  factory UpcomingCare.fromJson(Map<String, dynamic> j) => UpcomingCare(
        careType: j['care_type'] ?? '',
        dueDate: DateTime.parse(j['due_date'] as String),
      );
}
