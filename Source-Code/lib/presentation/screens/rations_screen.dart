import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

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
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ration stock'),
      ),
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .snapshots(),
              builder: (context, profileSnapshot) {
                final profile = profileSnapshot.data?.data();
                final selectedShop =
                    profile?['selectedShop'] as Map<String, dynamic>?;
                final shopId = selectedShop?['id'] as String?;
                if (shopId == null) {
                  return _buildInventory(allItems, null);
                }
                return StreamBuilder<
                    DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('shops')
                      .doc(shopId)
                      .snapshots(),
                  builder: (context, shopSnapshot) {
                    final stock =
                        shopSnapshot.data?.data()?['stock']
                            as Map<String, dynamic>?;
                    final items = stock == null
                        ? allItems
                        : _itemsFromStock(stock);
                    final updatedAt =
                        stock?['updatedAt'] as Timestamp?;
                    return _buildInventory(items, updatedAt);
                  },
                );
              },
            ),
    );
  }

  List<RationItem> _itemsFromStock(Map<String, dynamic> stock) {
    final rawItems = stock['items'] as List<dynamic>? ?? [];
    final itemTimestamps =
        stock['itemUpdatedAt'] as Map<String, dynamic>? ?? {};
    if (rawItems.isNotEmpty) {
      return rawItems.map((raw) {
        final item = raw as Map<String, dynamic>;
        final quantity = (item['quantity'] as num?)?.toInt() ?? 0;
        final key = _itemKey(item['name'] as String? ?? '');
        final timestamp = itemTimestamps[key] as Timestamp?;
        final status = quantity == 0
            ? RationStatus.outOfStock
            : quantity <= 5
                ? RationStatus.lowStock
                : RationStatus.inStock;
        return RationItem(
          name: item['name'] as String? ?? 'Ration item',
          category: 'Ration',
          quantity: quantity,
          unit: item['unit'] as String? ?? 'kg',
          status: status,
          updatedAt: timestamp?.toDate(),
        );
      }).toList();
    }
    return const RationRepository().items;
  }

  Widget _buildInventory(
    List<RationItem> allItems,
    Timestamp? updatedAt,
  ) {
    allItems = allItems.map((item) {
      if (item.updatedAt != null || updatedAt == null) return item;
      return RationItem(
        name: item.name,
        category: item.category,
        quantity: item.quantity,
        unit: item.unit,
        status: item.status,
        updatedAt: updatedAt.toDate(),
      );
    }).toList();
    final query = _searchController.text.trim().toLowerCase();
    final items = allItems.where((item) {
      final matchesQuery =
          query.isEmpty || item.name.toLowerCase().contains(query);
      final matchesFilter = _filter == 'All' ||
          (_filter == 'In stock' &&
              item.status != RationStatus.outOfStock) ||
          (_filter == 'Out of stock' &&
              item.status == RationStatus.outOfStock);
      return matchesQuery && matchesFilter;
    }).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        if (updatedAt != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: AppCard(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.update,
                    color: Color(0xFF176B45),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _formatUpdatedTime(updatedAt),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF176B45),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Search ration items',
            prefixIcon: Icon(Icons.search),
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
                      onSelected: (_) => setState(() => _filter = filter),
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
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundColor:
                          Theme.of(context).colorScheme.primaryContainer,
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
                          Text(
                            item.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            item.category,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (item.updatedAt != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              _isOutdated(item.updatedAt!)
                                  ? 'Outdated - Updated ${_formatItemTime(item.updatedAt!)}'
                                  : 'Updated ${_formatItemTime(item.updatedAt!)}',
                              style: TextStyle(
                                color: _isOutdated(item.updatedAt!)
                                    ? const Color(0xFFB42318)
                                    : const Color(0xFF557164),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ] else ...[
                            const SizedBox(height: 4),
                            const Text(
                              'Outdated - Update time unavailable',
                              style: TextStyle(
                                color: Color(0xFFB42318),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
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
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        StatusChip(item.status),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _formatUpdatedTime(Timestamp timestamp) {
    final date = timestamp.toDate();
    final dateText =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    final timeText =
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    return 'Latest stock update: $dateText at $timeText';
  }

  bool _isOutdated(DateTime timestamp) =>
      DateTime.now().difference(timestamp) > const Duration(hours: 24);

  String _formatItemTime(DateTime timestamp) {
    final dateText =
        '${timestamp.day.toString().padLeft(2, '0')}/${timestamp.month.toString().padLeft(2, '0')}/${timestamp.year}';
    final timeText =
        '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}';
    return '$dateText at $timeText';
  }

  String _itemKey(String name) {
    final normalized = name.toLowerCase();
    if (normalized.contains('rice')) return 'rice';
    if (normalized.contains('wheat')) return 'wheat';
    if (normalized.contains('sugar')) return 'sugar';
    if (normalized.contains('toor')) return 'toorDal';
    if (normalized.contains('moong')) return 'moongDal';
    if (normalized.contains('oil')) return 'oil';
    if (normalized.contains('salt')) return 'salt';
    return normalized.replaceAll(RegExp(r'[^a-z0-9]'), '');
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
