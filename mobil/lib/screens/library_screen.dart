import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config.dart';
import '../core/api_exception.dart';
import '../data/demo_plants.dart';
import '../models/plant_fact.dart';
import '../models/plant_summary.dart';
import '../state/app_state.dart';
import '../widgets/status_chip.dart';
import 'plant_detail_screen.dart';
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  String _query = '';
  late Future<List<PlantSummary>> _future;
  PlantFact? _fact;
  bool _demo = false;
  late final AppState _appState;
  int _seenVersion = 0;

  @override
  void initState() {
    super.initState();
    _appState = context.read<AppState>();
    _seenVersion = _appState.plantsVersion;
    _appState.addListener(_onAppStateChanged);
    _future = _load();
    _loadFact();
  }

  void _onAppStateChanged() {
    if (_appState.plantsVersion != _seenVersion) {
      _seenVersion = _appState.plantsVersion;
      if (mounted) {
        setState(() {
          _future = _load();
        });
      }
    }
  }

  Future<List<PlantSummary>> _load() async {
    try {
      final paged = await context.read<AppState>().plants.list(search: _query);
      _demo = false;
      return paged.items;
    } on ApiException catch (_) {
      if (!AppConfig.demoMode) rethrow;
      _demo = true;
      return demoPlantSummaries;
    }
  }

  Future<void> _loadFact() async {
    try {
      final f = await context.read<AppState>().plants.factOfTheDay();
      if (mounted) setState(() => _fact = f);
    } catch (_) {/* gunluk bilgi kritik degil */}
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      setState(() {
        _query = value.trim();
        _future = _load();
      });
    });
  }

  @override
  void dispose() {
    _appState.removeListener(_onAppStateChanged);
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text('Benim Bitkilerim',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: TextField(
            controller: _searchCtrl,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Bitki ara…',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30),
                borderSide: BorderSide.none,
              ),
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
        if (_fact != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Card(
              child: ListTile(
                leading: const Icon(Icons.lightbulb_outline),
                title: Text(_fact!.title, style: const TextStyle(fontSize: 14)),
                subtitle: Text(_fact!.content,
                    maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            ),
          ),
        if (_demo)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE8D9A0)),
            ),
            child: const Row(
              children: [
                Icon(Icons.science_outlined, size: 16, color: Color(0xFF8a6d1a)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Demo verisi gosteriliyor — backend baglaninca gercek veriler gelecek.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF8a6d1a)),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: FutureBuilder<List<PlantSummary>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _ErrorState(
                  message: snapshot.error is ApiException
                      ? (snapshot.error as ApiException).message
                      : 'Liste yuklenemedi.',
                  onRetry: () => setState(() => _future = _load()),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final items = snapshot.data!;
              if (items.isEmpty) {
                return ListView(
                  children: const [
                    SizedBox(height: 120),
                    Icon(Icons.eco_outlined, size: 48),
                    SizedBox(height: 12),
                    Center(child: Text('Henüz bitki yok')),
                    SizedBox(height: 4),
                    Center(
                      child: Text(
                        'Alttaki kamera butonundan ilk analizini baslat.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                );
              }
              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.68,
                ),
                itemCount: items.length,
                itemBuilder: (context, i) => _PlantGridCard(
                  plant: items[i],
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PlantDetailScreen(plantId: items[i].id),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
class _PlantGridCard extends StatelessWidget {
  final PlantSummary plant;
  final VoidCallback onTap;
  const _PlantGridCard({required this.plant, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _PlantPhoto(
                url: plant.coverPhotoUrl,
                asset: demoAssetFor(plant.species),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plant.nickname,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    plant.species,
                    style: TextStyle(fontSize: 11, color: scheme.outline),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: StatusChip(
                          label: plant.latestHealthPercent == null
                              ? plant.statusLabel
                              : '%${plant.latestHealthPercent} ${plant.statusLabel ?? ''}'
                                  .trim(),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.water_drop_outlined,
                          size: 14, color: scheme.outline),
                      Text(_wateringText(),
                          style:
                              TextStyle(fontSize: 11, color: scheme.outline)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _wateringText() {
    if (plant.daysUntilWatering != null) {
      final d = plant.daysUntilWatering!;
      if (d <= 0) return 'bugun';
      if (d == 1) return 'yarin';
      return '$d gun';
    }
    return '-';
  }
}
String? demoAssetFor(String species) {
  final s = species.toLowerCase();
  if (s.contains('monstera')) return 'assets/images/monstera.jpg';
  if (s.contains('sansevieria') || s.contains('kilic') || s.contains('snake'))
    return 'assets/images/snake_plant.jpg';
  if (s.contains('ficus') || s.contains('incir'))
    return 'assets/images/fiddle_leaf.jpg';
  if (s.contains('aloe')) return 'assets/images/aloe_vera.jpg';
  if (s.contains('cactus') || s.contains('kaktus') || s.contains('cactaceae'))
    return 'assets/images/cactus.jpg';
  if (s.contains('money') || s.contains('pothos') || s.contains('epipremnum') ||
      s.contains('para'))
    return 'assets/images/money_plant.jpg';
  if (s.contains('spider') || s.contains('chlorophytum') || s.contains('kurdele'))
    return 'assets/images/spider_plant.jpg';
  return null;
}

class _PlantPhoto extends StatelessWidget {
  final String? url;
  final String? asset;
  const _PlantPhoto({this.url, this.asset});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fallback = Container(
      width: double.infinity,
      color: scheme.primary.withOpacity(0.15),
      child: Icon(Icons.eco_outlined, size: 40, color: scheme.primary),
    );
    if ((url == null || url!.isEmpty) && asset != null) {
      return Image.asset(asset!, fit: BoxFit.cover);
    }
    if (url == null || url!.isEmpty) return fallback;
    final api = context.read<AppState>().api;
    return Image.network(
      api.absoluteUrl(url!),
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => fallback,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : fallback,
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 120),
        Icon(Icons.wifi_off, color: Theme.of(context).colorScheme.outline),
        const SizedBox(height: 8),
        Center(child: Text(message)),
        const SizedBox(height: 8),
        Center(
          child: FilledButton.tonal(
              onPressed: onRetry, child: const Text('Tekrar dene')),
        ),
      ],
    );
  }
}