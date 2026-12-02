import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../models/environment_condition.dart';
import '../state/analysis_flow_controller.dart';
import '../state/app_state.dart';
import 'photo_screen.dart';

/// FR-08 / FR-09 / FR-10: AI hava/ortam kosullarini sorar; kullanici girip kaydeder.
class EnvironmentScreen extends StatefulWidget {
  const EnvironmentScreen({super.key});

  @override
  State<EnvironmentScreen> createState() => _EnvironmentScreenState();
}

class _EnvironmentScreenState extends State<EnvironmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tempCtrl = TextEditingController(text: '22');
  final _humidityCtrl = TextEditingController(text: '55');
  final _cityCtrl = TextEditingController(text: 'Sivas');
  final _notesCtrl = TextEditingController();

  LightLevel _light = LightLevel.medium;
  Placement _placement = Placement.indoor;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _tempCtrl.dispose();
    _humidityCtrl.dispose();
    _cityCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final app = context.read<AppState>();
    try {
      final saved = await app.environments.create(EnvironmentCondition(
        temperatureC: double.tryParse(_tempCtrl.text.replaceAll(',', '.')),
        humidityPct: int.tryParse(_humidityCtrl.text),
        lightLevel: _light,
        locationCity: _cityCtrl.text.trim(),
        placement: _placement,
        notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      ));
      if (!mounted) return;
      // Kaydedilen ortam id'si analiz istegine baglanir.
      context.read<AnalysisFlowController>().setEnvironment(saved.id!);
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PhotoScreen()),
      );
    } on ApiException catch (e) {
      if (e.code == 'NETWORK_ERROR') {
        // Sunucu yok -> gecici demo ortam id'siyle devam et
        if (!mounted) return;
        context.read<AnalysisFlowController>().setEnvironment(999);
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PhotoScreen()),
        );
        return;
      }
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('AI daha dogru oneri icin ortam kosullarini soruyor.',
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
            TextFormField(
              controller: _tempCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Sicaklik (°C)'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _humidityCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Nem (%)'),
            ),
            const SizedBox(height: 12),
            Text('Isik seviyesi', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 6),
            SegmentedButton<LightLevel>(
              segments: const [
                ButtonSegment(value: LightLevel.low, label: Text('Dusuk')),
                ButtonSegment(value: LightLevel.medium, label: Text('Orta')),
                ButtonSegment(value: LightLevel.high, label: Text('Yuksek')),
              ],
              selected: {_light},
              onSelectionChanged: (s) => setState(() => _light = s.first),
            ),
            const SizedBox(height: 12),
            SegmentedButton<Placement>(
              segments: const [
                ButtonSegment(value: Placement.indoor, label: Text('Ic mekan')),
                ButtonSegment(value: Placement.outdoor, label: Text('Dis mekan')),
              ],
              selected: {_placement},
              onSelectionChanged: (s) => setState(() => _placement = s.first),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _cityCtrl,
              decoration: const InputDecoration(labelText: 'Sehir'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesCtrl,
              decoration: const InputDecoration(labelText: 'Not (opsiyonel)'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Devam: fotograf cek'),
            ),
          ],
        ),
      ),
    );
  }
}
