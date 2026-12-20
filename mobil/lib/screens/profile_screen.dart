import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../repositories/profile_repository.dart';
import '../state/app_state.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Future<UserSettings>? _settingsFuture;

  @override
  void initState() {
    super.initState();
    _settingsFuture = _load();
  }

  Future<UserSettings> _load() => context.read<AppState>().profile.settings();

  void _snack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _applySettings(UserSettings saved) {
    if (!mounted) return;
    setState(() {
      _settingsFuture = Future.value(saved);
    });
  }

  Future<void> _toggle(UserSettings s, {bool? watering, bool? daily}) async {
    final updated = UserSettings(
      wateringNotifEnabled: watering ?? s.wateringNotifEnabled,
      dailyFactEnabled: daily ?? s.dailyFactEnabled,
      reminderTime: s.reminderTime,
      timezone: s.timezone,
    );
    try {
      final saved = await context.read<AppState>().profile.updateSettings(updated);
      _applySettings(saved);
    } on ApiException catch (e) {
      if (mounted) _snack(e.message);
    }
  }

  TimeOfDay _parseTime(String? value) {
    if (value == null || value.length < 5) {
      return const TimeOfDay(hour: 9, minute: 0);
    }
    final h = int.tryParse(value.substring(0, 2));
    final m = int.tryParse(value.substring(3, 5));
    if (h == null || m == null) return const TimeOfDay(hour: 9, minute: 0);
    return TimeOfDay(hour: h, minute: m);
  }

  String _timeLabel(String? value) {
    if (value == null || value.length < 5) return '09:00';
    return value.substring(0, 5);
  }

  Future<void> _pickTime(UserSettings? s) async {
    if (s == null) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: _parseTime(s.reminderTime),
    );
    if (picked == null) return;
    final text =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    final updated = UserSettings(
      wateringNotifEnabled: s.wateringNotifEnabled,
      dailyFactEnabled: s.dailyFactEnabled,
      reminderTime: text,
      timezone: s.timezone,
    );
    try {
      final saved = await context.read<AppState>().profile.updateSettings(updated);
      _applySettings(saved);
    } on ApiException catch (e) {
      if (mounted) _snack(e.message);
    }
  }

  Future<void> _editProfile() async {
    final app = context.read<AppState>();
    final nameCtrl = TextEditingController(text: app.user?.fullName ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Profili duzenle'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(labelText: 'Ad soyad'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Vazgec')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Kaydet')),
        ],
      ),
    );
    if (ok != true) return;
    final name = nameCtrl.text.trim();
    if (name.isEmpty) return;
    try {
      final updated = await app.profile.updateMe(fullName: name);
      await app.updateUser(updated);
      if (mounted) _snack('Profil guncellendi.');
    } on ApiException catch (e) {
      if (mounted) _snack(e.message);
    }
  }

  Future<void> _changePassword() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sifre degistir'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Mevcut sifre'),
            ),
            TextField(
              controller: newCtrl,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: 'Yeni sifre (en az 8 karakter)'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Vazgec')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Kaydet')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await context.read<AppState>().profile.changePassword(
            currentPassword: currentCtrl.text,
            newPassword: newCtrl.text,
          );
      if (mounted) _snack('Sifre degistirildi.');
    } on ApiException catch (e) {
      if (mounted) _snack(e.message);
    }
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hesabi sil'),
        content: const Text(
            'Kisisel verilerin silinecek veya anonimlestirilecek (KVKK / BR-07). Emin misin?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgec')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<AppState>().profile.deleteAccount();
    } on ApiException catch (e) {
      if (mounted) _snack(e.message);
      return;
    } catch (_) {
      if (mounted) _snack('Hesap silinemedi, tekrar deneyin.');
      return;
    }
    if (mounted) await context.read<AppState>().logout();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final user = app.user;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const CircleAvatar(child: Icon(Icons.person_outline)),
          title: Text(user?.fullName ?? ''),
          subtitle: Text(user?.email ?? ''),
          trailing: IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: _editProfile,
          ),
        ),
        const SizedBox(height: 16),
        FutureBuilder<UserSettings>(
          future: _settingsFuture,
          builder: (context, snapshot) {
            final s = snapshot.data;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bildirimler',
                    style: Theme.of(context).textTheme.titleSmall),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sulama hatirlatmalari'),
                  value: s?.wateringNotifEnabled ?? true,
                  onChanged: s == null
                      ? null
                      : (v) => _toggle(s, watering: v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Gunluk bitki bilgisi'),
                  value: s?.dailyFactEnabled ?? true,
                  onChanged: s == null
                      ? null
                      : (v) => _toggle(s, daily: v),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Hatirlatma saati'),
                  trailing: Text(_timeLabel(s?.reminderTime)),
                  onTap: () => _pickTime(s),
                ),
              ],
            );
          },
        ),
        const Divider(height: 32),
        ListTile(
          leading: Icon(Icons.lock_outline,
              color: Theme.of(context).colorScheme.outline),
          title: const Text('Sifre degistir'),
          onTap: _changePassword,
        ),
        ListTile(
          leading: Icon(Icons.delete_outline,
              color: Theme.of(context).colorScheme.error),
          title: Text('Hesabi sil',
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
          onTap: _confirmDelete,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => context.read<AppState>().logout(),
          icon: const Icon(Icons.logout),
          label: const Text('Cikis yap'),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text('BotanicaAI v1.0',
              style: Theme.of(context).textTheme.labelSmall),
        ),
      ],
    );
  }
}