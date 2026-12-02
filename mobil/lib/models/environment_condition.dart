/// Sozlesme 4.3: POST /environments istek govdesi ve yaniti.
enum LightLevel { low, medium, high }

enum Placement { indoor, outdoor }

extension LightLevelX on LightLevel {
  String get tr => switch (this) {
        LightLevel.low => 'Dusuk',
        LightLevel.medium => 'Orta',
        LightLevel.high => 'Yuksek',
      };
}

extension PlacementX on Placement {
  String get tr => switch (this) {
        Placement.indoor => 'Ic mekan',
        Placement.outdoor => 'Dis mekan',
      };
}

class EnvironmentCondition {
  final int? id;
  final double? temperatureC;
  final int? humidityPct;
  final LightLevel? lightLevel;
  final String? locationCity;
  final Placement? placement;
  final String? notes;
  final DateTime? recordedAt;

  const EnvironmentCondition({
    this.id,
    this.temperatureC,
    this.humidityPct,
    this.lightLevel,
    this.locationCity,
    this.placement,
    this.notes,
    this.recordedAt,
  });

  /// Sozlesme 2.2: Alan adlari snake_case; tarihler ISO 8601 (UTC).
  Map<String, dynamic> toJson() => {
        if (temperatureC != null) 'temperature_c': temperatureC,
        if (humidityPct != null) 'humidity_pct': humidityPct,
        if (lightLevel != null) 'light_level': lightLevel!.name,
        if (locationCity != null && locationCity!.isNotEmpty)
          'location_city': locationCity,
        if (placement != null) 'indoor_outdoor': placement!.name,
        if (notes != null && notes!.isNotEmpty) 'notes': notes,
      };

  factory EnvironmentCondition.fromJson(Map<String, dynamic> j) {
    LightLevel? lv;
    final rawLv = j['light_level'];
    if (rawLv is String) {
      lv = LightLevel.values.asNameMap()[rawLv];
    }
    Placement? pl;
    final rawPl = j['indoor_outdoor'];
    if (rawPl is String) {
      pl = Placement.values.asNameMap()[rawPl];
    }
    return EnvironmentCondition(
      id: j['id'] == null ? null : (j['id'] as num).toInt(),
      temperatureC: (j['temperature_c'] as num?)?.toDouble(),
      humidityPct: (j['humidity_pct'] as num?)?.toInt(),
      lightLevel: lv,
      locationCity: j['location_city'],
      placement: pl,
      notes: j['notes'],
      recordedAt: j['recorded_at'] == null
          ? null
          : DateTime.parse(j['recorded_at'] as String),
    );
  }
}
