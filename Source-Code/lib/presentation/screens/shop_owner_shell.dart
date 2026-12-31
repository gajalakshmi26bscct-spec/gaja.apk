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
                icon: Icon(Icons.history_outlined),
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

class _ShopManagementScreenState extends State<ShopManagementScreen> {
  final _controllers = <String, TextEditingController>{
    'rice': TextEditingController(text: '0'),
    'wheat': TextEditingController(text: '0'),
    'sugar': TextEditingController(text: '0'),
    'toorDal': TextEditingController(text: '0'),
    'moongDal': TextEditingController(text: '0'),
    'oil': TextEditingController(text: '0'),
    'salt': TextEditingController(text: '0'),
  };
  bool _saving = false;
  bool _loaded = false;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  int _quantity(String key) =>
      (int.tryParse(_controllers[key]!.text.trim()) ?? 0)
          .clamp(0, 999999)
          .toInt();

  Future<void> _saveStock(
    DocumentReference<Map<String, dynamic>> shopRef,
  ) async {
    setState(() => _saving = true);
    try {
      final existing = await shopRef.get();
      final existingStock =
          existing.data()?['stock'] as Map<String, dynamic>? ?? {};
      final existingTimestamps =
          Map<String, dynamic>.from(
        existingStock['itemUpdatedAt'] as Map<String, dynamic>? ?? {},
      );

      final values = {
        'rice': _quantity('rice'),
        'wheat': _quantity('wheat'),
        'sugar': _quantity('sugar'),
        'toorDal': _quantity('toorDal'),
        'moongDal': _quantity('moongDal'),
        'oil': _quantity('oil'),
        'salt': _quantity('salt'),
      };
      final items = [
        {'name': 'Rice', 'quantity': values['rice'], 'unit': 'kg'},
        {'name': 'Wheat', 'quantity': values['wheat'], 'unit': 'kg'},
        {'name': 'Sugar', 'quantity': values['sugar'], 'unit': 'kg'},
        {'name': 'Toor Dal', 'quantity': values['toorDal'], 'unit': 'kg'},
        {'name': 'Moong Dal', 'quantity': values['moongDal'], 'unit': 'kg'},
        {'name': 'Cooking Oil', 'quantity': values['oil'], 'unit': 'L'},
        {'name': 'Salt', 'quantity': values['salt'], 'unit': 'kg'},
      ];
      final now = FieldValue.serverTimestamp();
      final oldKeys = {
        'rice': existingStock['riceKg'] as num?,
        'wheat': existingStock['wheatKg'] as num?,
        'sugar': existingStock['sugarKg'] as num?,
        'toorDal': existingStock['toorDalKg'] as num?,
        'moongDal': existingStock['moongDalKg'] as num?,
        'oil': existingStock['oilL'] as num?,
        'salt': existingStock['saltKg'] as num?,
      };
      final changedKeys = <String>[];
      for (final entry in values.entries) {
        if (oldKeys[entry.key]?.toInt() != entry.value) {
          changedKeys.add(entry.key);
          existingTimestamps[entry.key] = now;
        }
      }

      final batch = FirebaseFirestore.instance.batch();
      batch.set(shopRef, {
        'stock': {
          'riceKg': values['rice'],
          'wheatKg': values['wheat'],
          'sugarKg': values['sugar'],
          'toorDalKg': values['toorDal'],
          'moongDalKg': values['moongDal'],
          'oilL': values['oil'],
          'saltKg': values['salt'],
          'items': items,
          'itemUpdatedAt': existingTimestamps,
          'updatedAt': now,
        },
        'updatedAt': now,
      }, SetOptions(merge: true));
      batch.set(shopRef.collection('stockHistory').doc(), {
        'items': items,
        'previousItems': existingStock['items'] as List<dynamic>? ?? [],
        'changedItemKeys': changedKeys,
        'updatedAt': now,
        'updatedBy': FirebaseAuth.instance.currentUser?.uid,
      });
      await batch.commit();

      if (changedKeys.isNotEmpty) {
        final availableNames = items
            .where((item) =>
                (item['quantity'] as int) > 0 &&
                changedKeys.contains(_stockKey(item['name'] as String)))
            .map((item) => item['name'] as String)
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

  String _stockKey(String name) {
    final value = name.toLowerCase();
    if (value.contains('rice')) return 'rice';
    if (value.contains('wheat')) return 'wheat';
    if (value.contains('sugar')) return 'sugar';
    if (value.contains('toor')) return 'toorDal';
    if (value.contains('moong')) return 'moongDal';
    if (value.contains('oil')) return 'oil';
    if (value.contains('salt')) return 'salt';
    return value;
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
        final stock =
            shop['stock'] as Map<String, dynamic>? ?? {};
        if (!_loaded) {
          _controllers['rice']!.text =
              (stock['riceKg'] ?? 0).toString();
          _controllers['wheat']!.text =
              (stock['wheatKg'] ?? 0).toString();
          _controllers['sugar']!.text =
              (stock['sugarKg'] ?? 0).toString();
          _controllers['toorDal']!.text =
              (stock['toorDalKg'] ?? 0).toString();
          _controllers['moongDal']!.text =
              (stock['moongDalKg'] ?? 0).toString();
          _controllers['oil']!.text =
              (stock['oilL'] ?? 0).toString();
          _controllers['salt']!.text =
              (stock['saltKg'] ?? 0).toString();
          _loaded = true;
        }
        final verified =
            shop['verificationStatus'] == 'verified';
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
                      shop['shopName'] as String? ?? 'Ration shop',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Shop code: ${shop['shopCode'] ?? shopDoc.id}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Text(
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
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        isOpen
                            ? 'Open for distribution'
                            : 'Closed',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Switch(
                      value: isOpen,
                      onChanged: verified
                          ? (value) async {
                              await shopDoc.reference.set({
                                'isOpen': value,
                                'updatedAt':
                                    FieldValue.serverTimestamp(),
                              }, SetOptions(merge: true));
                              await shopDoc.reference
                                  .collection('distributionHistory')
                                  .add({
                                'type': value ? 'opened' : 'closed',
                                'isOpen': value,
                                'changedAt':
                                    FieldValue.serverTimestamp(),
                                'changedBy':
                                    FirebaseAuth.instance.currentUser?.uid,
                              });
                              if (value) {
                                await NotificationService()
                                    .notifySelectedShopMembers(
                                  shopId: shopDoc.id,
                                  title: 'Distribution update',
                                  message:
                                      '${shop['shopName'] ?? 'The ration shop'} is now open.',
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
              ...[
                ('rice', 'Rice available (kg)', Icons.grain),
                ('wheat', 'Wheat available (kg)',
                    Icons.breakfast_dining_outlined),
                ('sugar', 'Sugar available (kg)',
                    Icons.icecream_outlined),
                ('toorDal', 'Toor dal available (kg)',
                    Icons.circle_outlined),
                ('moongDal', 'Moong dal available (kg)',
                    Icons.circle_outlined),
                ('oil', 'Cooking oil available (L)',
                    Icons.opacity_outlined),
                ('salt', 'Salt available (kg)',
                    Icons.dining_outlined),
              ].map(
                (field) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    controller: _controllers[field.$1],
                    enabled: verified,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: field.$2,
                      prefixIcon: Icon(field.$3),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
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
              ),
            ],
          ),
        );
      },
    );
  }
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
  DateTime? _distributionDate;
  bool _editing = false;
  bool _saving = false;
  bool _loaded = false;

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
    final user = FirebaseAuth.instance.currentUser;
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
            _addressController.text =
                shop['address'] as String? ?? '';
            _phoneController.text =
                shop['contactNumber'] as String? ?? '';
            _timingController.text =
                shop['timing'] as String? ?? '';
            final timestamp =
                shop['distributionDate'] as Timestamp?;
            _distributionDate = timestamp?.toDate();
            _loaded = true;
          }
          final verified =
              shop['verificationStatus'] == 'verified';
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
                        const CircleAvatar(
                          child: Icon(Icons.storefront),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.displayName ?? 'Shop owner',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                user.email ?? '',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall,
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
                    ),
                    validator: (value) {
                      final phone =
                          value?.replaceAll(RegExp(r'\D'), '') ?? '';
                      return phone.length == 10
                          ? null
                          : 'Enter a valid 10-digit contact number';
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _timingController,
                    enabled: _editing && verified,
                    decoration: const InputDecoration(
                      labelText: 'Working hours',
                      hintText: '9:00 AM - 5:00 PM',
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
                          ? 'Set distribution date'
                          : 'Distribution: ${_distributionDate!.day}/${_distributionDate!.month}/${_distributionDate!.year}',
                    ),
                  ),
                  if (!verified) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Contact details become editable after verification.',
                      style: TextStyle(color: Color(0xFFA15C00)),
                    ),
                  ],
                  if (_editing && verified) ...[
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: _saving
                            ? null
                            : () => _saveContact(shopDoc.reference),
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
                        await AuthService().logout();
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
