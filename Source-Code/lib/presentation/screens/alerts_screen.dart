import 'package:flutter/material.dart';

import '../widgets/app_card.dart';

class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final alerts = [
      ('Toor dal is critically low', 'Only 3 kg remains. Add stock soon.', Icons.warning_amber_rounded, Colors.red),
      ('Wheat flour is running low', 'You have 7 kg remaining.', Icons.inventory_2_outlined, Colors.orange),
      ('Monthly stock check', 'Your next review is in 5 days.', Icons.calendar_today_outlined, Colors.green),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Stock alerts')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text('Stay ahead of shortages', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 18),
          ...alerts.map(
            (alert) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(alert.$3, color: alert.$4),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(alert.$1, style: const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(alert.$2, style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
