import 'package:flutter/material.dart';

import '../widgets/app_card.dart';

class FamilyScreen extends StatelessWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Family members')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const AppCard(
            child: Row(
              children: [
                CircleAvatar(child: Icon(Icons.family_restroom)),
                SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Household', style: TextStyle(fontWeight: FontWeight.w800)), Text('Primary family group')])),
                Text('4', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text('Members', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          ...['Asha Rao', 'Ravi Rao', 'Maya Rao', 'Arjun Rao'].asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        CircleAvatar(child: Text(entry.value.substring(0, 1))),
                        const SizedBox(width: 14),
                        Expanded(child: Text(entry.value, style: const TextStyle(fontWeight: FontWeight.w700))),
                        Text(entry.key == 0 ? 'Admin' : 'Member', style: Theme.of(context).textTheme.bodySmall),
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
