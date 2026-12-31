import 'package:flutter/material.dart';

import '../../data/repositories/ration_repository.dart';
import '../widgets/app_card.dart';
import '../widgets/status_chip.dart';

class RationsScreen extends StatelessWidget {
  const RationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = const RationRepository().items;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ration inventory'),
        actions: [
          IconButton(
            tooltip: 'Add ration',
            onPressed: () => _showAddSheet(context),
            icon: const Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: 'Search ration items',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: const Icon(Icons.tune),
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 18),
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                        child: Icon(Icons.inventory_2_outlined, color: Theme.of(context).colorScheme.primary),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                            Text(item.category, style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('${item.quantity} ${item.unit}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          StatusChip(item.status),
                        ],
                      ),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }

  void _showAddSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => const Padding(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add ration item', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            SizedBox(height: 16),
            TextField(decoration: InputDecoration(labelText: 'Item name')),
            SizedBox(height: 12),
            TextField(decoration: InputDecoration(labelText: 'Quantity')),
            SizedBox(height: 18),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: null, child: Text('Save item'))),
          ],
        ),
      ),
    );
  }
}
