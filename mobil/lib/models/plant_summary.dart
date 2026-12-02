/// Sozlesme 4.7: GET /plants yanitindaki liste elemani.
class PlantSummary {
  final int id;
  final String nickname;
  final String species;
  final String? coverPhotoUrl;
  final int? latestHealthPercent;
  final String? statusLabel;
  final DateTime? nextWateringDate;
  final int? daysUntilWatering;

  const PlantSummary({
    required this.id,
    required this.nickname,
    required this.species,
    this.coverPhotoUrl,
    this.latestHealthPercent,
    this.statusLabel,
    this.nextWateringDate,
    this.daysUntilWatering,
  });

  factory PlantSummary.fromJson(Map<String, dynamic> j) => PlantSummary(
        id: (j['id'] as num).toInt(),
        nickname: j['nickname'] ?? '',
        species: j['species'] ?? '',
        coverPhotoUrl: j['cover_photo_url'],
        latestHealthPercent: (j['latest_health_percent'] as num?)?.toInt(),
        statusLabel: j['status_label'],
        nextWateringDate: j['next_waterng_date'] == null
            ? (j['next_watering_date'] == null
                ? null
                : DateTime.parse(j['next_watering_date'] as String))
            : null,
        daysUntilWatering: (j['days_until_watering'] as num?)?.toInt(),
      );
}

/// Sozlesme 2.6: Liste yanitlari sayfalanir.
class PagedResponse<T> {
  final List<T> items;
  final int page;
  final int limit;
  final int total;

  const PagedResponse({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  factory PagedResponse.fromJson(
    Map<String, dynamic> j,
    T Function(Map<String, dynamic>) fromItem,
  ) {
    final raw = j['items'];
    return PagedResponse(
      items: raw is List
          ? raw
              .whereType<Map>()
              .map((e) => fromItem(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      page: (j['page'] as num?)?.toInt() ?? 1,
      limit: (j['limit'] as num?)?.toInt() ?? 20,
      total: (j['total'] as num?)?.toInt() ?? 0,
    );
  }
}
