import 'package:flutter/material.dart';

import '../models/care_reminder.dart';
class StatusChip extends StatelessWidget {
  final String? label;
  const StatusChip({super.key, this.label});

  @override
  Widget build(BuildContext context) {
    final text = label ?? '-';
    final colors = _colors(text);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: colors.$1.withOpacity(0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: colors.$2,
        ),
      ),
    );
  }

  (Color, Color) _colors(String s) {
    final lower = s.toLowerCase();
    if (lower.contains('cok iyi') || lower.contains('mukemmel')) {
      return (Colors.green, Colors.green.shade800);
    }
    if (lower.contains('iyi')) return (Colors.green, Colors.green.shade800);
    if (lower.contains('kötü') || lower.contains('kotu')) {
      return (Colors.red, Colors.red.shade700);
    }
    if (lower.contains('orta') || lower.contains('dikkat')) {
      return (Colors.orange, Colors.orange.shade800);
    }
    return (Colors.red, Colors.red.shade700);
  }
}

String careTypeTr(String raw) =>
    CareType.values.asNameMap()[raw]?.tr ?? raw;
