import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../data/demo_plants.dart';
import '../models/analysis.dart';
import '../state/analysis_flow_controller.dart';
import '../state/app_state.dart';
import '../main.dart';

/// Sozlesme 4.4 / 4.5 + FR-13..17:
/// - POST /analyses -> 202 (sonuc hemen YOK, polling sart)
/// - GET /analyses/{id} -> pending | completed | failed
/// - "Takibe Ekle" -> POST /plants (FR-17)
class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key});

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

enum _Phase { uploading, polling, done, failed }

class _AnalysisScreenState extends State<AnalysisScreen> {
  _Phase _phase = _Phase.uploading;
  Analysis? _analysis;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    if (!mounted) return;
    setState(() {
      _phase = _Phase.uploading;
      _errorMessage = null;
    });
    final app = context.read<AppState>();
    final flow = context.read<AnalysisFlowController>();
    try {
      final photo = flow.photo;
      if (photo == null) {
        throw const ApiException(code: 'VALIDATION_ERROR', message: 'Once fotograf secin.');
      }
      // 1) Yukle: 202 {id, status: pending}
      final started = await app.analyses.start(
        photo: photo,
        environmentId: flow.environmentId,
      );
      // 2) Poll: 2 sn arayla, completed/failed olunca dur (60 sn limiti)
      if (!mounted) return;
      setState(() => _phase = _Phase.polling);
      final result = await app.analyses.waitForResult(started.id);
      if (!mounted) return;
      if (result.isFailed) {
        setState(() {
          _phase = _Phase.failed;
          _errorMessage = result.errorMessage ?? 'Analiz yapilamadi, tekrar deneyin.';
        });
      } else {
        setState(() {
          _phase = _Phase.done;
          _analysis = result;
        });
      }
    } on AnalysisTimeoutException catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.failed;
        _errorMessage = e.toString();
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'NETWORK_ERROR') {
        // Sunucu yok -> gecici demo analizi goster
        await _runDemoSimulation();
        return;
      }
      setState(() {
        _phase = _Phase.failed;
        _errorMessage = e.message;
      });
    }
  }

  /// GECICI: backend olmadan analiz akisini denemek icin.
  /// Gercek akisla ayni his: yukleniyor -> bekleniyor -> sonuc.
  Future<void> _runDemoSimulation() async {
    setState(() => _phase = _Phase.polling);
    await Future.delayed(const Duration(seconds: 3));
    if (!mounted) return;
    setState(() {
      _phase = _Phase.done;
      _analysis = demoAnalysisResult();
    });
  }

  /// FR-17 / Sozlesme 4.6: Takibe ekle -> POST /plants
  Future<void> _addToLibrary() async {
    final analysis = _analysis;
    if (analysis == null) return;
    final nicknameCtrl = TextEditingController(text: analysis.detectedSpecies ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Takibe ekle'),
        content: TextField(
          controller: nicknameCtrl,
          decoration: const InputDecoration(labelText: 'Takma ad'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgec')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Kaydet')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await context.read<AppState>().plants.addToLibrary(
            analysisId: analysis.id,
            nickname: nicknameCtrl.text.trim(),
          );
    } on ApiException catch (e) {
      if (e.code == 'NETWORK_ERROR' && analysis.id >= 900) {
        // Demo analizi -> yerel ekle
        demoAddPlant(analysis, nicknameCtrl.text.trim());
      } else {
        rethrow;
      }
    }
      // Akisi temizle, kitapliga don.
      if (!mounted) return;
      context.read<AnalysisFlowController>().reset();
      shellKey.currentState?.setTab(0);
      Navigator.of(context).popUntil((r) => r.isFirst);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bitki kitapliga eklendi. Sulama hatirlatmasi olusturuldu.')),
      );
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yapay zeka analizi')),
      body: switch (_phase) {
        _Phase.uploading => const _Centered(
            icon: Icons.cloud_upload_outlined,
            title: 'Fotograf yukleniyor…',
            subtitle: 'POST /analyses (multipart)',
          ),
        _Phase.polling => const _Centered(
            icon: Icons.psychology_outlined,
            title: 'Analiz suruyor…',
            subtitle: '2 sn arayla sonuc sorgulaniyor',
            showSpinner: true,
          ),
        _Phase.failed => _Centered(
            icon: Icons.error_outline,
            title: 'Analiz basarisiz',
            subtitle: _errorMessage,
            actionLabel: 'Tekrar dene',
            onAction: _run,
          ),
        _Phase.done => _buildResult(context),
      },
    );
  }

  Widget _buildResult(BuildContext context) {
    final a = _analysis!;
    final health = a.healthPercent ?? 0;
    final care = a.care;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Tur + saglik yuzdesi (FR-13)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.detectedSpecies ?? 'Tur belirlenemedi',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text('Analiz #${a.id}',
                          style: Theme.of(context).textTheme.bodySmall),
                      if (a.plantId != null) ...[
                        const SizedBox(height: 4),
                        Text('Takipteki bitki #${a.plantId}',
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ],
                  ),
                ),
                SizedBox(
                  width: 72,
                  height: 72,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: health / 100,
                        strokeWidth: 6,
                        backgroundColor: Theme.of(context).colorScheme.outlineVariant,
                      ),
                      Text('%$health',
                          style: const TextStyle(fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // Bakim puani (FR-13)
        if (a.careScore != null)
          Card(
            child: ListTile(
              title: const Text('Bakim puani'),
              trailing: Text('${a.careScore}/10',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
          ),
        // Ozet analiz (FR-15)
        if (a.summaryText != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(a.summaryText!),
            ),
          ),
        // Bakim onerisi kartlari (FR-14)
        if (care != null) ...[
          const SizedBox(height: 4),
          Text('Bakim onerileri',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.2,
            children: [
              _CareTile(icon: Icons.water_drop_outlined, title: 'Sulama',
                  value: care.wateringIntervalDays == null
                      ? '-'
                      : '${care.wateringIntervalDays} gunde bir'),
              _CareTile(icon: Icons.wb_sunny_outlined, title: 'Isik',
                  value: care.lightRequirement ?? '-'),
              _CareTile(icon: Icons.thermostat_outlined, title: 'Sicaklik',
                  value: care.tempMinC != null && care.tempMaxC != null
                      ? '${care.tempMinC!.round()}-${care.tempMaxC!.round()} °C'
                      : '-'),
              _CareTile(icon: Icons.science_outlined, title: 'Gubreleme',
                  value: care.fertilizerIntervalDays == null
                      ? '-'
                      : '${care.fertilizerIntervalDays} gunde bir'),
            ],
          ),
          if (care.extraNotes != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(care.extraNotes!,
                  style: Theme.of(context).textTheme.bodySmall),
            ),
        ],
        const SizedBox(height: 16),
        // BR-03: Bitki ancak kullanici "Takibe Ekle" dediginde plants'a eklenir.
        // Yeniden analizde (plant_id dolu) buton gizlenir.
        if (a.plantId == null)
          FilledButton.icon(
            onPressed: _addToLibrary,
            icon: const Icon(Icons.bookmark_add_outlined),
            label: const Text('Takibe ekle'),
          ),
        OutlinedButton.icon(
          onPressed: _run,
          icon: const Icon(Icons.refresh),
          label: const Text('Yeniden analiz et'),
        ),
      ],
    );
  }
}

class _CareTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  const _CareTile({required this.icon, required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: Theme.of(context).textTheme.labelSmall),
                  Text(value,
                      style: Theme.of(context).textTheme.bodyMedium,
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

class _Centered extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool showSpinner;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _Centered({
    required this.icon,
    required this.title,
    this.subtitle,
    this.showSpinner = false,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (showSpinner)
              const Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: CircularProgressIndicator(),
              )
            else
              Icon(icon, size: 48,
                  color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton.tonal(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
