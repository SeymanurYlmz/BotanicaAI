import 'dart:math';

import '../models/analysis.dart';
import '../models/care_recommendation.dart';
import '../models/care_reminder.dart';
import '../models/plant_detail.dart';
import '../models/plant_summary.dart';

/// GECICI DEMO VERI — backend calismadan arayuzu gormek icin.
/// Backend devreye girince bu dosya silinir; veri API'den gelir.
/// Not: species adlari lib/screens/library_screen.dart'daki
/// demoAssetFor() ile eslesir, gercek fotograflar assets'ten yuklenir.
final demoPlantSummaries = <PlantSummary>[
  const PlantSummary(
    id: 1, nickname: "Monstera'm", species: 'Monstera Deliciosa',
    latestHealthPercent: 91, statusLabel: 'Cok Iyi',
    daysUntilWatering: 5,
  ),
  const PlantSummary(
    id: 2, nickname: 'Pasa Kilicim', species: 'Sansevieria Trifasciata',
    latestHealthPercent: 86, statusLabel: 'Iyi',
    daysUntilWatering: 12,
  ),
  const PlantSummary(
    id: 3, nickname: 'Salon Incirim', species: 'Ficus Lyrata',
    latestHealthPercent: 72, statusLabel: 'Iyi',
    daysUntilWatering: 2,
  ),
  const PlantSummary(
    id: 4, nickname: "Aloe'm", species: 'Aloe Vera',
    latestHealthPercent: 88, statusLabel: 'Iyi',
    daysUntilWatering: 9,
  ),
  const PlantSummary(
    id: 5, nickname: 'Kaktusum', species: 'Cactaceae',
    latestHealthPercent: 93, statusLabel: 'Cok Iyi',
    daysUntilWatering: 14,
  ),
];

/// Demo bitki detayi: Bilgi/Bakim/Takvim sekmeleri dolu gorunur.
PlantDetail? demoPlantDetail(int id) {
  final summary = demoPlantSummaries.where((p) => p.id == id).firstOrNull;
  if (summary == null) return null;
  return PlantDetail(
    id: summary.id,
    nickname: summary.nickname,
    species: summary.species,
    notes: 'Pencere kenarinda, dogu cephe. Yapraklari haftada bir nemli bezle silinir.',
    latestAnalysis: Analysis(
      id: 100 + summary.id,
      status: AnalysisStatus.completed,
      healthPercent: summary.latestHealthPercent,
      careScore: 8,
      summaryText:
          'Genel olarak saglikli; yapraklarda hafif toz birikimi var, nemli bezle silin.',
      care: const CareRecommendation(
        wateringIntervalDays: 7,
        lightRequirement: 'Orta-Yuksek',
        tempMinC: 18, tempMaxC: 24,
        humidityNote: 'Orta nem tercih eder',
        potType: 'Drenaj delikli seramik saksi',
        soilType: 'Havadar torf karisimi',
        fertilizerIntervalDays: 30,
        extraNotes: 'Dogrudan gunes isigindan uzak tut.',
      ),
      analyzedAt: DateTime.now().subtract(const Duration(days: 10)),
    ),
    reminders: [
      CareReminder(
        id: 1000 + summary.id,
        careType: CareType.watering,
        intervalDays: 7,
        nextDueDate: DateTime.now()
            .add(Duration(days: summary.daysUntilWatering ?? 7)),
        isActive: true,
      ),
    ],
    analysisHistory: const [
      AnalysisHistoryEntry(
          id: 41, healthPercent: 72,
          analyzedAt: null),
      AnalysisHistoryEntry(
          id: 38, healthPercent: 68,
          analyzedAt: null),
      AnalysisHistoryEntry(
          id: 35, healthPercent: 75,
          analyzedAt: null),
    ],
  );
}

/// GECICI: Sunucu yokken analiz ekraninda gosterilecek sahte sonuc.
Analysis demoAnalysisResult() {
  final pick = demoPlantSummaries[_demoRand.nextInt(demoPlantSummaries.length)];
  return Analysis(
    id: 900 + _demoRand.nextInt(90),
    status: AnalysisStatus.completed,
    detectedSpecies: pick.species,
    healthPercent: 68 + _demoRand.nextInt(24), // 68-91
    careScore: 8,
    summaryText:
        'Demo analiz: ${pick.nickname} genel olarak saglikli. Gercek analiz backend hazir olunca yapay zeka servisinden gelecek.',
    care: const CareRecommendation(
      wateringIntervalDays: 7,
      lightRequirement: 'Orta-Yuksek',
      tempMinC: 18,
      tempMaxC: 24,
      fertilizerIntervalDays: 30,
      extraNotes: 'Dogrudan gunes isigindan uzak tut.',
    ),
    analyzedAt: DateTime.now(),
  );
}

/// GECICI: Takibe Ekle (demo) — bitkiyi yerel listeye ekler.
void demoAddPlant(Analysis a, String nickname) {
  demoPlantSummaries.add(PlantSummary(
    id: 100 + demoPlantSummaries.length,
    nickname: nickname,
    species: a.detectedSpecies ?? 'Bitki',
    latestHealthPercent: a.healthPercent,
    statusLabel: 'Iyi',
    daysUntilWatering: a.care?.wateringIntervalDays ?? 7,
  ));
}

final _demoRand = Random();
