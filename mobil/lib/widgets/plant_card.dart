import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/plant_summary.dart';
import 'status_chip.dart';

/// Sozlesme 4.7: Kart gorunumu — fotograf, ad, durum, sulama bilgisi (FR-19, FR-23).
class PlantCard extends StatelessWidget {
  final PlantSummary plant;
  final VoidCallback onTap;

  const PlantCard({super.key, required this.plant, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _Photo(url: plant.coverPhotoUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(plant.nickname,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(
                      plant.species,
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  StatusChip(
                    label: plant.latestHealthPercent == null
                        ? plant.statusLabel
                        : '%${plant.latestHealthPercent} ${plant.statusLabel ?? ''}'.trim(),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _wateringText(),
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _wateringText() {
    if (plant.daysUntilWatering != null) {
      final d = plant.daysUntilWatering!;
      if (d <= 0) return 'Sula: bugun';
      if (d == 1) return 'Sula: yarin';
      return 'Sula: $d gun';
    }
    if (plant.nextWateringDate != null) {
      return 'Sula: ${DateFormat('d MMM', 'tr_TR').format(plant.nextWateringDate!)}';
    }
    return '';
  }
}

class _Photo extends StatelessWidget {
  final String? url;
  const _Photo({this.url});

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.eco_outlined),
    );
    if (url == null || url!.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        url!,
        width: 52,
        height: 52,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : fallback,
      ),
    );
  }
}
