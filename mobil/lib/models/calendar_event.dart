class CalendarEvent {
  final String careType; // 'watering' | 'fertilizing'
  final DateTime date;
  final bool isPlanned;

  const CalendarEvent({
    required this.careType,
    required this.date,
    required this.isPlanned,
  });

  factory CalendarEvent.fromJson(Map<String, dynamic> j) {
    final raw = j['date'] ?? j['performed_at'] ?? j['next_due_date'];
    return CalendarEvent(
      careType: (j['care_type'] ?? '').toString(),
      date: raw == null ? DateTime.now() : DateTime.parse(raw as String),
      isPlanned: j['is_planned'] as bool? ?? j.containsKey('next_due_date'),
    );
  }
}
