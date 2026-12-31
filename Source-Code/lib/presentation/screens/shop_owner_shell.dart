import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/services/auth_service.dart';
import '../widgets/app_card.dart';
import 'login_screen.dart';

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
      await shopRef.set({
        'stock': {
          'riceKg': quantity(_riceController),
          'wheatKg': quantity(_wheatController),
          'sugarKg': quantity(_sugarController),
          'toorDalKg': quantity(_toorDalController),
          'moongDalKg': quantity(_moongDalController),
          'oilL': quantity(_oilController),
          'saltKg': quantity(_saltController),
          'items': [
            {'name': 'Rice', 'quantity': quantity(_riceController), 'unit': 'kg'},
            {'name': 'Wheat', 'quantity': quantity(_wheatController), 'unit': 'kg'},
            {'name': 'Sugar', 'quantity': quantity(_sugarController), 'unit': 'kg'},
            {'name': 'Toor Dal', 'quantity': quantity(_toorDalController), 'unit': 'kg'},
            {'name': 'Moong Dal', 'quantity': quantity(_moongDalController), 'unit': 'kg'},
            {'name': 'Cooking Oil', 'quantity': quantity(_oilController), 'unit': 'L'},
            {'name': 'Salt', 'quantity': quantity(_saltController), 'unit': 'kg'},
          ],
          'updatedAt': FieldValue.serverTimestamp(),
        },
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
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
                          ? (value) => shopDoc.reference.set(
                                {'isOpen': value},
                                SetOptions(merge: true),
                              )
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
              ),
            ],
          ),
        );
      },
    );
  }
}

class ShopOwnerProfileScreen extends StatelessWidget {
  const ShopOwnerProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();
    final user = authService.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Owner profile')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppCard(
              child: Row(
                children: [
                  CircleAvatar(
                    child: Text(
                      (user?.displayName?.isNotEmpty == true
                              ? user!.displayName![0]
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
                          user?.displayName ?? 'Shop owner',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          user?.email ?? '',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await authService.logout();
                },
                icon: const Icon(Icons.logout),
                label: const Text('Log out'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
