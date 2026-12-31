import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../widgets/app_card.dart';

class StockDistributionHistoryScreen extends StatefulWidget {
  const StockDistributionHistoryScreen({super.key});

  @override
  State<StockDistributionHistoryScreen> createState() =>
      _StockDistributionHistoryScreenState();
}

class _StockDistributionHistoryScreenState
    extends State<StockDistributionHistoryScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Update history')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('shops')
            .where('ownerUid', isEqualTo: user.uid)
            .limit(1)
            .snapshots(),
        builder: (context, shopSnapshot) {
          if (!shopSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (shopSnapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No registered shop found'));
          }
          final shopRef = shopSnapshot.data!.docs.first.reference;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Stock')),
                    ButtonSegment(value: 1, label: Text('Distribution')),
                    ButtonSegment(value: 2, label: Text('Summary')),
                  ],
                  selected: {_tabIndex},
                  onSelectionChanged: (values) {
                    setState(() => _tabIndex = values.first);
                  },
                ),
              ),
              Expanded(
                child: switch (_tabIndex) {
                  0 => _StockHistoryList(shopRef: shopRef),
                  1 => _DistributionHistoryList(shopRef: shopRef),
                  _ => _SummaryReport(shopRef: shopRef),
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StockHistoryList extends StatelessWidget {
  const _StockHistoryList({required this.shopRef});

  final DocumentReference<Map<String, dynamic>> shopRef;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: shopRef
          .collection('stockHistory')
          .orderBy('updatedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('No stock updates recorded'));
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          itemCount: snapshot.data!.docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final data = snapshot.data!.docs[index].data();
            final timestamp = data['updatedAt'] as Timestamp?;
            final previous =
                (data['previousItems'] as List<dynamic>? ?? []);
            final current = (data['items'] as List<dynamic>? ?? []);
            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    timestamp == null
                        ? 'Updating...'
                        : _formatDateTime(timestamp),
                    style: const TextStyle(
                      color: Color(0xFF176B45),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ...current.map((raw) {
                    final item = raw as Map<String, dynamic>;
                    final name = item['name'] as String? ?? 'Item';
                    final quantity =
                        (item['quantity'] as num?)?.toInt() ?? 0;
                    final unit = item['unit'] as String? ?? '';
                    Map<String, dynamic>? previousItem;
                    for (final old in previous.whereType<Map<String, dynamic>>()) {
                      if (old['name'] == name) {
                        previousItem = old;
                        break;
                      }
                    }
                    final previousQuantity =
                        (previousItem?['quantity'] as num?)?.toInt();
                    final changed = previousQuantity != null &&
                        previousQuantity != quantity;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            previousQuantity == null
                                ? '$quantity $unit'
                                : '$previousQuantity -> $quantity $unit',
                            style: TextStyle(
                              color: changed
                                  ? const Color(0xFFA15C00)
                                  : null,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _DistributionHistoryList extends StatelessWidget {
  const _DistributionHistoryList({required this.shopRef});

  final DocumentReference<Map<String, dynamic>> shopRef;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: shopRef
          .collection('distributionHistory')
          .orderBy('changedAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.data!.docs.isEmpty) {
          return const Center(
            child: Text('No distribution changes recorded'),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          itemCount: snapshot.data!.docs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final data = snapshot.data!.docs[index].data();
            final timestamp = data['changedAt'] as Timestamp?;
            final type = data['type'] as String? ?? '';
            final title = type == 'schedule_changed'
                ? 'Distribution schedule changed'
                : type == 'opened'
                    ? 'Shop opened'
                    : 'Shop closed';
            String detail = '';
            if (type == 'schedule_changed') {
              final previous = data['previousDate'] as Timestamp?;
              final next = data['nextDate'] as Timestamp?;
              detail =
                  '${previous == null ? 'No previous date' : _formatDate(previous)} -> ${next == null ? 'Not set' : _formatDate(next)}';
            }
            return AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  if (detail.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(detail),
                  ],
                  if (timestamp != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      _formatDateTime(timestamp),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _SummaryReport extends StatelessWidget {
  const _SummaryReport({required this.shopRef});

  final DocumentReference<Map<String, dynamic>> shopRef;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: shopRef
          .collection('stockHistory')
          .orderBy('updatedAt', descending: true)
          .snapshots(),
      builder: (context, stockSnapshot) {
        if (!stockSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final now = DateTime.now();
        final docs = stockSnapshot.data!.docs;
        final daily = docs.where((doc) {
          final timestamp = doc.data()['updatedAt'] as Timestamp?;
          if (timestamp == null) return false;
          final date = timestamp.toDate();
          return date.year == now.year &&
              date.month == now.month &&
              date.day == now.day;
        }).length;
        final monthly = docs.where((doc) {
          final timestamp = doc.data()['updatedAt'] as Timestamp?;
          if (timestamp == null) return false;
          final date = timestamp.toDate();
          return date.year == now.year && date.month == now.month;
        }).length;
        final latestItems =
            docs.isEmpty ? <dynamic>[] : (docs.first.data()['items'] as List<dynamic>? ?? []);
        final quantity =
            latestItems.fold<int>(0, (total, raw) {
          final item = raw as Map<String, dynamic>;
          return total + ((item['quantity'] as num?)?.toInt() ?? 0);
        });
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            Text(
              'Stock summary',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 14),
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: _SummaryMetric(
                      label: 'Updates today',
                      value: daily.toString(),
                    ),
                  ),
                  Expanded(
                    child: _SummaryMetric(
                      label: 'Updates this month',
                      value: monthly.toString(),
                    ),
                  ),
                  Expanded(
                    child: _SummaryMetric(
                      label: 'Latest quantity',
                      value: quantity.toString(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Latest stock report',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  ...latestItems.map((raw) {
                    final item = raw as Map<String, dynamic>;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '${item['name']}: ${item['quantity']} ${item['unit']}',
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

String _formatDate(Timestamp timestamp) {
  final date = timestamp.toDate();
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

String _formatDateTime(Timestamp timestamp) {
  final date = timestamp.toDate();
  final dateText =
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  final timeText =
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  return '$dateText at $timeText';
}
