import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../data/demo_plants.dart';
import '../models/calendar_event.dart'; // PlantCalendar, CareLogEntry, UpcomingCare
import '../models/care_reminder.dart';
import '../models/plant_detail.dart';
import '../state/app_state.dart';
import '../widgets/status_chip.dart';
class PlantDetailScreen extends StatefulWidget {
  final int plantId;
  const PlantDetailScreen({super.key, required this.plantId});

  @override
  State<PlantDetailScreen> createState() => _PlantDetailScreenState();
}

class _PlantDetailScreenState extends State<PlantDetailScreen> {
  late Future<PlantDetail> _future;
  DateTime? _nextWatering;
  bool _demo = false;

  @override
  void initState() {
    super.initState();
    _demo = demoPlantDetail(widget.plantId) != null;
    _future = _load();
  }

  Future<PlantDetail> _load() =>
      context.read<AppState>().plants.detail(widget.plantId);

  Future<void> _watered() async {
    try {
      final result = await context.read<AppState>().plants.logCare(
            plantId: widget.plantId,
            careType: 'watering',
          );
      setState(() => _nextWatering = result.nextDueDate);
      if (mounted) _toast('Sulama kaydedildi. Sonraki: ${DateFormat('d MMM', 'tr_TR').format(result.nextDueDate)}');
    } on ApiException catch (e) {
      if (_demo) {
        setState(() => _nextWatering =
            DateTime.now().add(const Duration(days: 7)));
        if (mounted) _toast('Demo: sulama kaydedildi (yerel)');
      } else if (mounted) {
        _toast(e.message);
      }
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bitkiyi sil'),
        content: const Text('Bu bitki kitapliktan silinecek. Emin misin?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Vazgec')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Sil')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await context.read<AppState>().plants.delete(widget.plantId);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      context.read<AppState>().notifyPlantsChanged();
      Navigator.pop(context);
      messenger.showSnackBar(
        const SnackBar(content: Text('Bitki silindi.')),
      );
    } catch (e) {
      if (mounted) {
        _toast(e is ApiException ? e.message : 'Bitki silinemedi.');
      }
    }
  }

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<PlantDetail>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            final demo = demoPlantDetail(widget.plantId);
            if (demo != null) return _detailBody(context, demo);
            return Center(child: Text(snapshot.error.toString()));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return _detailBody(context, snapshot.data!);
        },
      ),
    );
  }

  Widget _detailBody(BuildContext context, PlantDetail d) {
    final watering =
        d.reminders.where((r) => r.careType == CareType.watering).firstOrNull;
    final nextDue = _nextWatering ?? watering?.nextDueDate;

    return DefaultTabController(
      length: 3,
      child: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            expandedHeight: 260,
            pinned: true,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: Colors.black.withOpacity(0.35),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back,
                      color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: CircleAvatar(
                  backgroundColor: Colors.black.withOpacity(0.35),
                  child: IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: Colors.white, size: 20),
                    onPressed: _delete,
                  ),
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: _HeaderPhoto(url: d.latestAnalysis?.photoUrl),
            ),
            bottom: TabBar(
              tabs: const [
                Tab(text: 'Bilgi'),
                Tab(text: 'Bakim'),
                Tab(text: 'Takvim'),
              ],
              labelColor: Theme.of(context).colorScheme.primary,
              unselectedLabelColor: Theme.of(context).colorScheme.outline,
              indicatorColor: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
        body: TabBarView(
          children: [
            _InfoTab(detail: d, nextDue: nextDue, onWatered: _watered),
            _CareTab(detail: d),
            _CalendarTab(plantId: d.id),
          ],
        ),
      ),
    );
  }
}
class _HeaderPhoto extends StatelessWidget {
  final String? url;
  const _HeaderPhoto({this.url});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fallback = Container(
      color: scheme.primary.withOpacity(0.2),
      child: Center(child: Icon(Icons.eco_outlined, size: 72, color: scheme.primary)),
    );
    if (url == null || url!.isEmpty) return fallback;
    final api = context.read<AppState>().api;
    return Image.network(
      api.absoluteUrl(url!),
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : fallback,
    );
  }
}

class _InfoTab extends StatelessWidget {
  final PlantDetail detail;
  final DateTime? nextDue;
  final VoidCallback onWatered;
  const _InfoTab(
      {required this.detail, required this.nextDue, required this.onWatered});

  @override
  Widget build(BuildContext context) {
    final care = detail.latestAnalysis?.care;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(detail.nickname, style: Theme.of(context).textTheme.titleLarge),
        if (detail.species != null)
          Text(detail.species!,
              style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.water_drop_outlined),
            title: Text(nextDue == null
                ? 'Sulama plani yok'
                : 'Sonraki sulama: ${DateFormat('d MMMM', 'tr_TR').format(nextDue!)}'),
            trailing: FilledButton.tonal(
              onPressed: onWatered,
              child: const Text('Suladim'),
            ),
          ),
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.1,
          children: [
            _CareInfoCard(
              icon: Icons.wb_sunny_outlined,
              label: 'Gunes Isigi',
              value: care?.lightRequirement ?? '-',
            ),
            _CareInfoCard(
              icon: Icons.water_drop_outlined,
              label: 'Su',
              value: care?.wateringIntervalDays == null
                  ? '-'
                  : '${care!.wateringIntervalDays} gunde bir',
            ),
            _CareInfoCard(
              icon: Icons.thermostat_outlined,
              label: 'Sicaklik',
              value: care?.tempMinC != null && care?.tempMaxC != null
                  ? '${care!.tempMinC!.round()}-${care.tempMaxC!.round()}°C'
                  : '-',
            ),
            _CareInfoCard(
              icon: Icons.spa_outlined,
              label: 'Gubreleme',
              value: care?.fertilizerIntervalDays == null
                  ? '-'
                  : '${care!.fertilizerIntervalDays} gunde bir',
            ),
          ],
        ),
        if (detail.notes != null && detail.notes!.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Bitki Notlari', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(detail.notes!),
            ),
          ),
        ],
        if (care?.extraNotes != null) ...[
          const SizedBox(height: 8),
          Text(care!.extraNotes!,
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }
}

class _CareInfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _CareInfoCard(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: scheme.primary.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: scheme.primary),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style:
                          TextStyle(fontSize: 11, color: scheme.outline)),
                  Text(value,
                      style: const TextStyle(fontSize: 13),
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CareTab extends StatelessWidget {
  final PlantDetail detail;
  const _CareTab({required this.detail});

  @override
  Widget build(BuildContext context) {
    final history = detail.analysisHistory;
    if (history.isEmpty) {
      return const Center(child: Text('Henüz analiz gecmisi yok'));
    }
    final maxH = history
        .map((e) => e.healthPercent ?? 0)
        .fold<int>(0, (a, b) => a > b ? a : b);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Saglik gecmisi', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 16),
        SizedBox(
          height: 120,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final e in history)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text('${e.healthPercent ?? 0}',
                            style: Theme.of(context).textTheme.labelSmall),
                        const SizedBox(height: 4),
                        Container(
                          height:
                              maxH == 0 ? 0 : 80 * (e.healthPercent ?? 0) / maxH,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 32),
        for (final e in history)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Analiz #${e.id}'),
            subtitle: Text(e.analyzedAt == null
                ? ''
                : DateFormat('d MMM yyyy', 'tr_TR').format(e.analyzedAt!)),
            trailing: StatusChip(label: '%${e.healthPercent ?? '-'}'),
          ),
      ],
    );
  }
}

class _CalendarTab extends StatelessWidget {
  final int plantId;
  const _CalendarTab({required this.plantId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PlantCalendar>(
      future: context.read<AppState>().plants.calendar(plantId),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final cal = snapshot.data!;
        final fmt = DateFormat('d MMMM yyyy', 'tr_TR');
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(cal.month,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            if (cal.upcoming.isNotEmpty) ...[
              Text('Planlanan', style: Theme.of(context).textTheme.titleSmall),
              for (final u in cal.upcoming)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_note_outlined),
                  title: Text(careTypeTr(u.careType)),
                  subtitle: Text(fmt.format(u.dueDate)),
                  trailing: Text('Planlandi',
                      style: Theme.of(context).textTheme.labelSmall),
                ),
              const Divider(height: 28),
            ],
            Text('Gecmis', style: Theme.of(context).textTheme.titleSmall),
            if (cal.logs.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Kayit yok'),
              ),
            for (final l in cal.logs)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.check_circle_outline),
                title: Text(careTypeTr(l.careType)),
                subtitle: Text(l.performedAt == null
                    ? (l.note ?? '')
                    : '${fmt.format(l.performedAt!)}${l.note != null ? ' - ${l.note}' : ''}'),
                trailing: Text('Yapildi',
                    style: Theme.of(context).textTheme.labelSmall),
              ),
          ],
        );
      },
    );
  }
}