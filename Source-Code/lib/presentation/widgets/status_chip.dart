import 'package:flutter/material.dart';

import '../../domain/entities/ration_item.dart';

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final RationStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      RationStatus.healthy => ('Healthy', const Color(0xFF176B45)),
      RationStatus.low => ('Low', const Color(0xFFA15C00)),
      RationStatus.critical => ('Critical', const Color(0xFFB42318)),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}
