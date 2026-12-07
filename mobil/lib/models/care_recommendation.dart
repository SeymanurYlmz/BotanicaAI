class CareRecommendation {
  final int? wateringIntervalDays;
  final String? lightRequirement;
  final double? tempMinC;
  final double? tempMaxC;
  final String? humidityNote;
  final String? potType;
  final String? soilType;
  final int? fertilizerIntervalDays;
  final String? extraNotes;

  const CareRecommendation({
    this.wateringIntervalDays,
    this.lightRequirement,
    this.tempMinC,
    this.tempMaxC,
    this.humidityNote,
    this.potType,
    this.soilType,
    this.fertilizerIntervalDays,
    this.extraNotes,
  });

  factory CareRecommendation.fromJson(Map<String, dynamic> j) =>
      CareRecommendation(
        wateringIntervalDays:
            (j['watering_interval_days'] as num?)?.toInt(),
        lightRequirement: j['light_requirement'],
        tempMinC: (j['temp_min_c'] as num?)?.toDouble(),
        tempMaxC: (j['temp_max_c'] as num?)?.toDouble(),
        humidityNote: j['humidity_note'],
        potType: j['pot_type'],
        soilType: j['soil_type'],
        fertilizerIntervalDays:
            (j['fertilizer_interval_days'] as num?)?.toInt(),
        extraNotes: j['extra_notes'],
      );
}
