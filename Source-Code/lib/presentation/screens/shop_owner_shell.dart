import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/services/auth_service.dart';
import '../../data/services/notification_service.dart';
import '../widgets/app_card.dart';
import 'login_screen.dart';
import 'stock_distribution_history_screen.dart';

class ShopOwnerShell extends StatefulWidget {
  const ShopOwnerShell({super.key});

  @override
  State<ShopOwnerShell> createState() => _ShopOwnerShellState();
}

class _ShopOwnerShellState extends State<ShopOwnerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    const screens = [
      ShopManagementScreen(),
      StockDistributionHistoryScreen(),
      ShopOwnerProfileScreen(),
    ];
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.data == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
              (_) => false,
            );
          });
        }
        return Scaffold(
          body: IndexedStack(index: _index, children: screens),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (index) =>
                setState(() => _index = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.manage_accounts_outlined),
                selectedIcon: Icon(Icons.manage_accounts),
                label: 'Manage',
              ),
              NavigationDestination(
                icon: Icon(Icons.history),
                selectedIcon: Icon(Icons.history),
                label: 'History',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}

class ShopManagementScreen extends StatefulWidget {
  const ShopManagementScreen({super.key});

  @override
  State<ShopManagementScreen> createState() => _ShopManagementScreenState();
}

int quantityValue(TextEditingController controller) =>
    int.tryParse(controller.text.trim()) ?? 0;

String _stockKey(String name) {
  final normalized = name.toLowerCase();
  if (normalized.contains('rice')) return 'rice';
  if (normalized.contains('wheat')) return 'wheat';
  if (normalized.contains('sugar')) return 'sugar';
  if (normalized.contains('toor')) return 'toorDal';
  if (normalized.contains('moong')) return 'moongDal';
  if (normalized.contains('oil')) return 'oil';
  if (normalized.contains('salt')) return 'salt';
  return normalized;
}

class _ShopManagementScreenState extends State<ShopManagementScreen> {
  final _riceController = TextEditingController(text: '0');
  final _wheatController = TextEditingController(text: '0');
  final _sugarController = TextEditingController(text: '0');
  final _toorDalController = TextEditingController(text: '0');
  final _moongDalController = TextEditingController(text: '0');
  final _oilController = TextEditingController(text: '0');
  final _saltController = TextEditingController(text: '0');
  bool _saving = false;
  bool _loaded = false;

  @override
  void dispose() {
    _riceController.dispose();
    _wheatController.dispose();
    _sugarController.dispose();
    _toorDalController.dispose();
    _moongDalController.dispose();
    _oilController.dispose();
    _saltController.dispose();
    super.dispose();
  }

  Future<void> _saveStock(
    DocumentReference<Map<String, dynamic>> shopRef,
  ) async {
    setState(() => _saving = true);
    try {
      int quantity(TextEditingController controller) =>
        (int.tryParse(controller.text.trim()) ?? 0).clamp(0, 999999).toInt();
      final existing = await shopRef.get();
      final existingStock =
          existing.data()?['stock'] as Map<String, dynamic>? ?? {};
      final existingTimestamps = Map<String, dynamic>.from(
        existingStock['itemUpdatedAt'] as Map<String, dynamic>? ?? {},
      );

      final rice = quantity(_riceController);
      final wheat = quantity(_wheatController);
      final sugar = quantity(_sugarController);
      final toorDal = quantity(_toorDalController);
      final moongDal = quantity(_moongDalController);
      final oil = quantity(_oilController);
      final salt = quantity(_saltController);
      final items = [
        {'name': 'Rice', 'quantity': rice, 'unit': 'kg'},
        {'name': 'Wheat', 'quantity': wheat, 'unit': 'kg'},
        {'name': 'Sugar', 'quantity': sugar, 'unit': 'kg'},
        {'name': 'Toor Dal', 'quantity': toorDal, 'unit': 'kg'},
        {'name': 'Moong Dal', 'quantity': moongDal, 'unit': 'kg'},
        {'name': 'Cooking Oil', 'quantity': oil, 'unit': 'L'},
        {'name': 'Salt', 'quantity': salt, 'unit': 'kg'},
      ];
      final now = FieldValue.serverTimestamp();
      final currentQuantities = {
        'rice': existingStock['riceKg'] as num?,
        'wheat': existingStock['wheatKg'] as num?,
        'sugar': existingStock['sugarKg'] as num?,
        'toorDal': existingStock['toorDalKg'] as num?,
        'moongDal': existingStock['moongDalKg'] as num?,
        'oil': existingStock['oilL'] as num?,
        'salt': existingStock['saltKg'] as num?,
      };
      final nextQuantities = {
        'rice': rice,
        'wheat': wheat,
        'sugar': sugar,
        'toorDal': toorDal,
        'moongDal': moongDal,
        'oil': oil,
        'salt': salt,
      };
      final changedItemKeys = <String>{};
      for (final entry in nextQuantities.entries) {
        if (currentQuantities[entry.key]?.toInt() != entry.value) {
          changedItemKeys.add(entry.key);
          existingTimestamps[entry.key] = now;
        }
      }
      final batch = FirebaseFirestore.instance.batch();
      batch.set(shopRef, {
        'stock': {
          'riceKg': rice,
          'wheatKg': wheat,
          'sugarKg': sugar,
          'toorDalKg': toorDal,
          'moongDalKg': moongDal,
          'oilL': oil,
          'saltKg': salt,
          'items': items,
          'itemUpdatedAt': existingTimestamps,
          'updatedAt': now,
        },
        'updatedAt': now,
      }, SetOptions(merge: true));
      batch.set(shopRef.collection('stockHistory').doc(), {
        'items': items,
        'previousItems': existingStock['items'] as List<dynamic>? ?? [],
        'changedItemKeys': changedItemKeys.toList(),
        'updatedAt': now,
        'updatedBy': FirebaseAuth.instance.currentUser?.uid,
      });
      await batch.commit();
      if (changedItemKeys.isNotEmpty) {
        final availableNames = items
            .where((item) =>
                (item['quantity'] as int) > 0 &&
                changedItemKeys.contains(_stockKey(item['name'] as String)))
            .map((item) => item['name'])
            .toList();
        if (availableNames.isNotEmpty) {
          await NotificationService().notifySelectedShopMembers(
            shopId: shopRef.id,
            title: 'Ration items available again',
            message:
                '${availableNames.join(', ')} is now available at this ration shop.',
            type: 'stock_available',
          );
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stock availability updated')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('shops')
          .where('ownerUid', isEqualTo: user.uid)
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Shop management')),
            body: Center(
              child: Text(snapshot.error.toString()),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.data!.docs.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Shop management')),
            body: const Center(child: Text('No registered shop found')),
          );
        }

        final shopDoc = snapshot.data!.docs.first;
        final shop = shopDoc.data();
        final stock = shop['stock'] as Map<String, dynamic>? ?? {};
        if (!_loaded) {
          _riceController.text = (stock['riceKg'] ?? 0).toString();
          _wheatController.text = (stock['wheatKg'] ?? 0).toString();
          _sugarController.text = (stock['sugarKg'] ?? 0).toString();
          _toorDalController.text = (stock['toorDalKg'] ?? 0).toString();
          _moongDalController.text = (stock['moongDalKg'] ?? 0).toString();
          _oilController.text = (stock['oilL'] ?? 0).toString();
          _saltController.text = (stock['saltKg'] ?? 0).toString();
          _loaded = true;
        }
        final verified = shop['verificationStatus'] == 'verified';
        final isOpen = shop['isOpen'] == true;

        return Scaffold(
          appBar: AppBar(title: const Text('Shop management')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shop['shopName'] ?? 'Ration shop',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Shop code: ${shop['shopCode'] ?? ''}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: verified
                            ? const Color(0xFFDCEFE3)
                            : const Color(0xFFFFEDC7),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        verified
                            ? 'Verified shop'
                            : 'Verification pending',
                        style: TextStyle(
                          color: verified
                              ? const Color(0xFF176B45)
                              : const Color(0xFFA15C00),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: _StockMetric(
                        label: 'In stock',
                        value: [
                          quantityValue(_riceController),
                          quantityValue(_wheatController),
                          quantityValue(_sugarController),
                          quantityValue(_toorDalController),
                          quantityValue(_moongDalController),
                          quantityValue(_oilController),
                          quantityValue(_saltController),
                        ].where((value) => value > 5).length.toString(),
                        color: const Color(0xFF176B45),
                      ),
                    ),
                    Expanded(
                      child: _StockMetric(
                        label: 'Low stock',
                        value: [
                          quantityValue(_riceController),
                          quantityValue(_wheatController),
                          quantityValue(_sugarController),
                          quantityValue(_toorDalController),
                          quantityValue(_moongDalController),
                          quantityValue(_oilController),
                          quantityValue(_saltController),
                        ].where((value) => value > 0 && value <= 5).length.toString(),
                        color: const Color(0xFFA15C00),
                      ),
                    ),
                    Expanded(
                      child: _StockMetric(
                        label: 'Out of stock',
                        value: [
                          quantityValue(_riceController),
                          quantityValue(_wheatController),
                          quantityValue(_sugarController),
                          quantityValue(_toorDalController),
                          quantityValue(_moongDalController),
                          quantityValue(_oilController),
                          quantityValue(_saltController),
                        ].where((value) => value == 0).length.toString(),
                        color: const Color(0xFFB42318),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Shop status',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          Text(isOpen ? 'Open for distribution' : 'Closed'),
                        ],
                      ),
                    ),
                    Switch(
                      value: isOpen,
                      onChanged: verified
                          ? (value) async {
                              await shopDoc.reference.set(
                                {
                                  'isOpen': value,
                                  'updatedAt':
                                      FieldValue.serverTimestamp(),
                                },
                                SetOptions(merge: true),
                              );
                              await shopDoc.reference
                                  .collection('distributionHistory')
                                  .add({
                                'type': value ? 'opened' : 'closed',
                                'isOpen': value,
                                'changedAt': FieldValue.serverTimestamp(),
                                'changedBy':
                                    FirebaseAuth.instance.currentUser?.uid,
                              });
                              if (value) {
                                await NotificationService()
                                    .notifySelectedShopMembers(
                                  shopId: shopDoc.id,
                                  title: 'Distribution update',
                                  message:
                                      '${shop['shopName'] ?? 'The ration shop'} is now open for distribution.',
                                  type: 'distribution',
                                );
                              }
                            }
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Stock availability',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _riceController,
                enabled: verified,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Rice available (kg)',
                  prefixIcon: Icon(Icons.grain),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _wheatController,
                enabled: verified,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Wheat available (kg)',
                  prefixIcon: Icon(Icons.breakfast_dining_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _sugarController,
                enabled: verified,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Sugar available (kg)',
                  prefixIcon: Icon(Icons.icecream_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _toorDalController,
                enabled: verified,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Toor dal available (kg)',
                  prefixIcon: Icon(Icons.circle_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _moongDalController,
                enabled: verified,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Moong dal available (kg)',
                  prefixIcon: Icon(Icons.circle_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _oilController,
                enabled: verified,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Cooking oil available (L)',
                  prefixIcon: Icon(Icons.opacity_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _saltController,
                enabled: verified,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Salt available (kg)',
                  prefixIcon: Icon(Icons.dining_outlined),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: verified && !_saving
                      ? () => _saveStock(shopDoc.reference)
                      : null,
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Save stock information',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                ),
                const SizedBox(height: 26),
                const Text(
                        'Recent stock updates',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: shopDoc.reference
                            .collection('stockHistory')
                            .orderBy('updatedAt', descending: true)
                            .limit(5)
                            .snapshots(),
                        builder: (context, historySnapshot) {
                          if (!historySnapshot.hasData ||
                              historySnapshot.data!.docs.isEmpty) {
                            return const AppCard(
                              child: Text('No stock updates recorded yet'),
                            );
                          }
                          return Column(
                            children: historySnapshot.data!.docs.map((updateDoc) {
                              final update = updateDoc.data();
                              final timestamp =
                                  update['updatedAt'] as Timestamp?;
                              final items =
                                  (update['items'] as List<dynamic>? ?? []);
                              final summary = items
                                  .map((item) =>
                                      '${item['name']} ${item['quantity']} ${item['unit']}')
                                  .join(' | ');
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: AppCard(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        timestamp == null
                                            ? 'Updating...'
                                            : _formatUpdateTime(timestamp),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF176B45),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        summary,
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          );
                        },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StockMetric extends StatelessWidget {
 const _StockMetric({
   required this.label,
   required this.value,
   required this.color,
 });

 final String label;
 final String value;
 final Color color;

 @override
 Widget build(BuildContext context) {
   return Column(
     children: [
       Text(
         value,
         style: TextStyle(
           fontSize: 22,
           fontWeight: FontWeight.w900,
           color: color,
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

String _formatUpdateTime(Timestamp timestamp) {
 final date = timestamp.toDate();
 final dateText =
     '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
 final timeText =
     '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
 return 'Updated $dateText at $timeText';
}

class ShopOwnerProfileScreen extends StatefulWidget {
  const ShopOwnerProfileScreen({super.key});

  @override
  State<ShopOwnerProfileScreen> createState() =>
      _ShopOwnerProfileScreenState();
}

class _ShopOwnerProfileScreenState
    extends State<ShopOwnerProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _timingController = TextEditingController();
  final _authService = AuthService();
  bool _editing = false;
  bool _saving = false;
  bool _loaded = false;
  DateTime? _distributionDate;

  @override
  void dispose() {
    _addressController.dispose();
    _phoneController.dispose();
    _timingController.dispose();
    super.dispose();
  }

  Future<void> _saveContact(
    DocumentReference<Map<String, dynamic>> shopRef,
  ) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final existing = await shopRef.get();
      final previousDate =
          (existing.data()?['distributionDate'] as Timestamp?)
              ?.toDate();
      await shopRef.set({
        'address': _addressController.text.trim(),
        'contactNumber': _phoneController.text.trim(),
        'timing': _timingController.text.trim(),
        if (_distributionDate != null)
          'distributionDate':
              Timestamp.fromDate(_distributionDate!),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      if (_distributionDate != null &&
          (previousDate == null ||
              previousDate.year != _distributionDate!.year ||
              previousDate.month != _distributionDate!.month ||
              previousDate.day != _distributionDate!.day)) {
        await shopRef.collection('distributionHistory').add({
          'type': 'schedule_changed',
          'previousDate': previousDate == null
              ? null
              : Timestamp.fromDate(previousDate),
          'nextDate': Timestamp.fromDate(_distributionDate!),
          'changedAt': FieldValue.serverTimestamp(),
          'changedBy': FirebaseAuth.instance.currentUser?.uid,
        });
      }
      if (!mounted) return;
      setState(() => _editing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Shop contact details updated')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Owner profile'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _editing = !_editing),
            child: Text(_editing ? 'Cancel' : 'Edit'),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('shops')
            .where('ownerUid', isEqualTo: user.uid)
            .limit(1)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No registered shop found'));
          }
          final shopDoc = snapshot.data!.docs.first;
          final shop = shopDoc.data();
          if (!_loaded) {
            _addressController.text = shop['address'] as String? ?? '';
            _phoneController.text =
                shop['contactNumber'] as String? ?? '';
            _timingController.text = shop['timing'] as String? ?? '';
            final distributionTimestamp =
                shop['distributionDate'] as Timestamp?;
            _distributionDate =
                distributionTimestamp?.toDate();
            _loaded = true;
          }
          final verified = shop['verificationStatus'] == 'verified';
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppCard(
                    child: Row(
                      children: [
                        CircleAvatar(
                          child: Text(
                            (user.displayName?.isNotEmpty == true
                                    ? user.displayName![0]
                                    : 'S')
                                .toUpperCase(),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.displayName ?? 'Shop owner',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                user.email ?? '',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    shop['shopName'] as String? ?? 'Ration shop',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _addressController,
                    enabled: _editing && verified,
                    minLines: 2,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Shop address',
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                    validator: (value) =>
                        value == null || value.trim().length < 10
                            ? 'Enter a complete shop address'
                            : null,
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _phoneController,
                    enabled: _editing && verified,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Contact number',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (value) {
                      final phone =
                          value?.replaceAll(RegExp(r'\D'), '') ?? '';
                      if (phone.length != 10) {
                        return 'Enter a valid 10-digit contact number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _timingController,
                    enabled: _editing && verified,
                    decoration: const InputDecoration(
                      labelText: 'Working hours',
                      hintText: '9:00 AM - 5:00 PM',
                      prefixIcon: Icon(Icons.schedule_outlined),
                    ),
                    validator: (value) =>
                        value == null || value.trim().isEmpty
                            ? 'Working hours are required'
                            : null,
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton.icon(
                    onPressed: !_editing || !verified
                        ? null
                        : () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate:
                                  _distributionDate ?? DateTime.now(),
                              firstDate: DateTime.now()
                                  .subtract(const Duration(days: 365)),
                              lastDate: DateTime.now()
                                  .add(const Duration(days: 365)),
                            );
                            if (date != null) {
                              setState(() => _distributionDate = date);
                            }
                          },
                    icon: const Icon(Icons.event_available_outlined),
                    label: Text(
                      _distributionDate == null
                          ? 'Set next distribution date'
                          : 'Distribution: ${_distributionDate!.day}/${_distributionDate!.month}/${_distributionDate!.year}',
                    ),
                  ),
                  if (!verified) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Contact details become editable after shop verification.',
                      style: TextStyle(color: Color(0xFFA15C00)),
                    ),
                  ],
                  if (_editing && verified) ...[
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed:
                            _saving ? null : () => _saveContact(shopDoc.reference),
                        child: _saving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Save contact details'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await _authService.logout();
                      },
                      icon: const Icon(Icons.logout),
                      label: const Text('Log out'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
