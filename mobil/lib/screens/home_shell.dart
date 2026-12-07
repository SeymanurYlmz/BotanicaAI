import 'package:flutter/material.dart';

import '../config.dart';
import '../data/demo_plants.dart';
import '../services/notification_service.dart';
import 'library_screen.dart';
import 'environment_screen.dart';
import 'profile_screen.dart';
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => HomeShellState();
}

class HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _scheduleDemoReminders();
  }

  Future<void> _scheduleDemoReminders() async {
    if (!AppConfig.demoMode) return;
    for (final p in demoPlantSummaries) {
      final due = DateTime.now()
          .add(Duration(days: p.daysUntilWatering ?? 7));
      await NotificationService.instance.scheduleWatering(
        plantId: p.id,
        plantName: p.nickname,
        dueDate: due,
      );
    }
  }

  void setTab(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: const [
            LibraryScreen(),
            EnvironmentScreen(),
            ProfileScreen(),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE3EDE4))),
        ),
        child: SafeArea(
          child: SizedBox(
            height: 64,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: Icons.eco_outlined,
                  activeIcon: Icons.eco,
                  label: 'Bitkiler',
                  selected: _index == 0,
                  onTap: () => setTab(0),
                ),
                Transform.translate(
                  offset: const Offset(0, -14),
                  child: Material(
                    color: scheme.primary,
                    shape: const CircleBorder(),
                    elevation: 4,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => setTab(1),
                      child: const SizedBox(
                        width: 56,
                        height: 56,
                        child: Icon(Icons.photo_camera_outlined,
                            color: Colors.white, size: 26),
                      ),
                    ),
                  ),
                ),
                _NavItem(
                  icon: Icons.person_outline,
                  activeIcon: Icons.person,
                  label: 'Profil',
                  selected: _index == 2,
                  onTap: () => setTab(2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.outline;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? activeIcon : icon, color: color, size: 24),
            const SizedBox(height: 3),
            Text(label, style: TextStyle(fontSize: 11, color: color)),
          ],
        ),
      ),
    );
  }
}
