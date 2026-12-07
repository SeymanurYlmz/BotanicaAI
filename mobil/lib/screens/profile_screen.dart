import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../models/user.dart';
import '../repositories/profile_repository.dart';
import '../services/notification_service.dart';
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

  void _toast(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _toggle(UserSettings s, {bool? watering, bool? daily}) async {
    final updated = UserSettings(
      wateringNotifEnabled: watering ?? s.wateringNotifEnabled,
      dailyFactEnabled: daily ?? s.dailyFactEnabled,
      reminderTime: s.reminderTime,
      timezone: s.timezone,
    );
    try {
      final saved =
          await context.read<AppState>().profile.updateSettings(updated);
      if (mounted) setState(() => _settingsFuture = Future.value(saved));
    } on ApiException catch (e) {
      if (mounted) _toast(e.message);
    }
  }
  Future<void> _editName(User user) async {
    final ctrl = TextEditingController(text: user.fullName);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Adini duzenle'),
        content: TextField(
          controller: ctrl,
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
    try {
      final updated = await context
          .read<AppState>()
          .profile
          .updateMe(fullName: ctrl.text.trim());
      if (mounted) {
        context.read<AppState>().user = updated;
        setState(() {});
        _toast('Profil guncellendi');
      }
    } on ApiException catch (e) {
      if (mounted) _toast(e.message);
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
              decoration:
                  const InputDecoration(labelText: 'Mevcut sifre'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: newCtrl,
              obscureText: true,
              decoration:
                  const InputDecoration(labelText: 'Yeni sifre (en az 8)'),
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
    if (newCtrl.text.length < 8) {
      _toast('Yeni sifre en az 8 karakter olmali');
      return;
    }
    try {
      await context.read<AppState>().api.post('/me/change-password', body: {
        'current_password': currentCtrl.text,
        'new_password': newCtrl.text,
      });
      if (mounted) _toast('Sifre guncellendi');
    } on ApiException catch (e) {
      if (mounted) _toast(e.message);
    }
  }
  Future<void> _pickReminderTime(UserSettings s) async {
    final parts = (s.reminderTime ?? '09:00').split(':');
    final initial = TimeOfDay(
        hour: int.tryParse(parts[0]) ?? 9,
        minute: int.tryParse(parts[1]) ?? 0);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final value =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    await _toggle(UserSettings(
      wateringNotifEnabled: s.wateringNotifEnabled,
      dailyFactEnabled: s.dailyFactEnabled,
      reminderTime: value,
      timezone: s.timezone,
    ));
  }

  Future<void> _confirmDelete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hesabi sil'),
        content: const Text(
            'Kisisel verilerin silinecek veya anonimlestirilecek (KVKK). Emin misin?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Vazgec')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await context.read<AppState>().profile.deleteAccount();
      if (mounted) await context.read<AppState>().logout();
    }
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
            onPressed: user == null ? null : () => _editName(user),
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
                  onChanged:
                      s == null ? null : (v) => _toggle(s, watering: v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Gunluk bitki bilgisi'),
                  value: s?.dailyFactEnabled ?? true,
                  onChanged: s == null ? null : (v) => _toggle(s, daily: v),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Hatirlatma saati'),
                  trailing: Text(s?.reminderTime ?? '09:00'),
                  onTap: s == null ? null : () => _pickReminderTime(s),
                ),
              ],
            );
          },
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.notifications_outlined),
          title: const Text('Bildirim testi'),
          subtitle:
              const Text('Yerel bildirimin calistigini dogrular'),
          onTap: () => NotificationService.instance.showTest(),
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
          child: Text('BotanicAI v1.0',
              style: Theme.of(context).textTheme.labelSmall),
        ),
      ],
    );
  }
}
