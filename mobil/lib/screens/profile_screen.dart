import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api_exception.dart';
import '../repositories/profile_repository.dart';
import '../state/app_state.dart';

/// FR-34 / FR-36: Profil bilgileri + bildirim tercihleri.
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

  Future<void> _toggle(UserSettings s, {bool? watering, bool? daily}) async {
    final updated = UserSettings(
      wateringNotifEnabled: watering ?? s.wateringNotifEnabled,
      dailyFactEnabled: daily ?? s.dailyFactEnabled,
      reminderTime: s.reminderTime,
      timezone: s.timezone,
    );
    try {
      final saved = await context.read<AppState>().profile.updateSettings(updated);
      if (mounted) setState(() => _settingsFuture = Future.value(saved));
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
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
            onPressed: () =>
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Profil duzenleme: PATCH /me')),
                ),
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
                  trailing: Text(s?.reminderTime ?? '09:00'),
                  onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Saat secici: PATCH /me/settings')),
                  ),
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
          onTap: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('POST /me/change-password')),
          ),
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
