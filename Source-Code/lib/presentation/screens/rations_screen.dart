import 'package:flutter/material.dart';

import '../../data/repositories/ration_repository.dart';
import '../../domain/entities/ration_item.dart';
import '../widgets/app_card.dart';
import '../widgets/status_chip.dart';

class RationsScreen extends StatefulWidget {
  const RationsScreen({super.key});

  @override
  State<RationsScreen> createState() => _RationsScreenState();
}

class _RationsScreenState extends State<RationsScreen> {
  final _searchController = TextEditingController();
  String _filter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allItems = const RationRepository().items;
    final query = _searchController.text.trim().toLowerCase();
    final items = allItems.where((item) {
      final matchesQuery =
          query.isEmpty || item.name.toLowerCase().contains(query);
      final matchesFilter = _filter == 'All' ||
          (_filter == 'In stock' && item.status != RationStatus.outOfStock) ||
          (_filter == 'Out of stock' &&
              item.status == RationStatus.outOfStock);
      return matchesQuery && matchesFilter;
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ration stock'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search ration items',
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'In stock', 'Out of stock']
                  .map(
                    (filter) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        selected: _filter == filter,
                        label: Text(filter),
                        onSelected: (_) =>
                            setState(() => _filter = filter),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(child: Text('No ration items found')),
            )
          else
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                        child: Icon(
                          _itemIcon(item.name),
                          color: Theme.of(context).colorScheme.primary,
                        ),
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
                          Text(
                            item.quantity == 0
                                ? 'Unavailable'
                                : '${item.quantity} ${item.unit}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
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

  IconData _itemIcon(String name) {
    final normalized = name.toLowerCase();
    if (normalized.contains('rice')) return Icons.rice_bowl_outlined;
    if (normalized.contains('wheat')) return Icons.breakfast_dining_outlined;
    if (normalized.contains('sugar')) return Icons.icecream_outlined;
    if (normalized.contains('dal')) return Icons.circle_outlined;
    if (normalized.contains('oil')) return Icons.opacity_outlined;
    if (normalized.contains('salt')) return Icons.dining_outlined;
    return Icons.inventory_2_outlined;
  }
}
