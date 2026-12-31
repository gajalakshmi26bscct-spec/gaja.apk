import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../data/services/auth_service.dart';
import '../widgets/app_card.dart';
import 'login_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;
  bool _authorized = false;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _checkAdminAccess();
  }

  Future<void> _checkAdminAccess() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _redirectToLogin();
      return;
    }
    try {
      final token = await user.getIdTokenResult(true);
      if (token.claims?['admin'] == true) {
        if (mounted) {
          setState(() {
            _authorized = true;
            _checking = false;
          });
        }
      } else {
        _redirectToLogin();
      }
    } catch (_) {
      _redirectToLogin();
    }
  }

  void _redirectToLogin() {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    });
  }

  Future<void> _logout() async {
    await AuthService().logout();
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (!_authorized) {
      return const Scaffold(
        body: SizedBox.shrink(),
      );
    }
    const screens = [
      AdminOverviewScreen(),
      AdminShopsScreen(),
      AdminUsersScreen(),
      AdminReportsScreen(),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('RATIONWISE Admin'),
        actions: [
          IconButton(
            tooltip: 'Secure logout',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Shops',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Users',
          ),
          NavigationDestination(
            icon: Icon(Icons.report_gmailerrorred_outlined),
            selectedIcon: Icon(Icons.report),
            label: 'Reports',
          ),
        ],
      ),
    );
  }
}

class AdminOverviewScreen extends StatelessWidget {
  const AdminOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firestore = FirebaseFirestore.instance;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Text(
          'Application overview',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
              ),
        ),
        const SizedBox(height: 18),
        FutureBuilder<int>(
          future: firestore.collection('users').count().get().then(
                (value) => value.count ?? 0,
              ),
          builder: (context, snapshot) {
            return _OverviewCard(
              icon: Icons.people,
              title: 'Registered users',
              value: snapshot.data?.toString() ?? '--',
            );
          },
        ),
        const SizedBox(height: 12),
        FutureBuilder<int>(
          future: firestore
              .collection('shops')
              .where('verificationStatus', isEqualTo: 'pending')
              .count()
              .get()
              .then((value) => value.count ?? 0),
          builder: (context, snapshot) {
            return _OverviewCard(
              icon: Icons.pending_actions,
              title: 'Pending shop verification',
              value: snapshot.data?.toString() ?? '--',
            );
          },
        ),
        const SizedBox(height: 12),
        FutureBuilder<int>(
          future: firestore
              .collection('reports')
              .where('status', isEqualTo: 'open')
              .count()
              .get()
              .then((value) => value.count ?? 0),
          builder: (context, snapshot) {
            return _OverviewCard(
              icon: Icons.report,
              title: 'Open reports',
              value: snapshot.data?.toString() ?? '--',
            );
          },
        ),
      ],
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: colors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: colors.primary,
                ),
          ),
        ],
      ),
    );
  }
}

class AdminShopsScreen extends StatelessWidget {
  const AdminShopsScreen({super.key});

  Future<void> _setStatus(
    BuildContext context,
    DocumentReference<Map<String, dynamic>> reference,
    String status,
  ) async {
    await reference.set({
      'verificationStatus': status,
      'verifiedAt':
          status == 'verified' ? FieldValue.serverTimestamp() : null,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Shop marked $status')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('shops')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final shops = snapshot.data!.docs;
        if (shops.isEmpty) {
          return const Center(child: Text('No shop registrations'));
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Text(
              'Shop management',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 14),
            ...shops.map((shopDoc) {
              final shop = shopDoc.data();
              final status =
                  shop['verificationStatus'] as String? ?? 'pending';
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shop['shopName'] as String? ?? 'Ration shop',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Code: ${shop['shopCode'] ?? shopDoc.id}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        shop['address'] as String? ?? '',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        '${shop['contactNumber'] ?? ''} | ${shop['timing'] ?? ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: status == 'rejected'
                                  ? null
                                  : () => _setStatus(
                                        context,
                                        shopDoc.reference,
                                        'rejected',
                                      ),
                              child: const Text('Reject'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              onPressed: status == 'verified'
                                  ? null
                                  : () => _setStatus(
                                        context,
                                        shopDoc.reference,
                                        'verified',
                                      ),
                              child: const Text('Verify'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class AdminUsersScreen extends StatelessWidget {
  const AdminUsersScreen({super.key});

  Future<void> _setAccountStatus(
    DocumentReference<Map<String, dynamic>> reference,
    String status,
  ) {
    return reference.set({
      'accountStatus': status,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final users = snapshot.data!.docs;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Text(
              'User management',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 14),
            ...users.map((userDoc) {
              final user = userDoc.data();
              final status =
                  user['accountStatus'] as String? ?? 'active';
              final suspended = status == 'suspended';
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user['name'] as String? ??
                                  user['email'] as String? ??
                                  'User',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              user['email'] as String? ?? '',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            Text(
                              'Role: ${user['role'] ?? 'member'}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => _setAccountStatus(
                          userDoc.reference,
                          suspended ? 'active' : 'suspended',
                        ),
                        child: Text(suspended ? 'Activate' : 'Suspend'),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class AdminReportsScreen extends StatelessWidget {
  const AdminReportsScreen({super.key});

  Future<void> _setReportStatus(
    DocumentReference<Map<String, dynamic>> reference,
    String status,
  ) {
    return reference.set({
      'status': status,
      'resolvedAt':
          status == 'resolved' ? FieldValue.serverTimestamp() : null,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('reports')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final reports = snapshot.data!.docs;
        if (reports.isEmpty) {
          return const Center(child: Text('No reported information'));
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Text(
              'Incorrect information reports',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 14),
            ...reports.map((reportDoc) {
              final report = reportDoc.data();
              final status = report['status'] as String? ?? 'open';
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        report['subject'] as String? ?? 'Incorrect information',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        report['details'] as String? ?? '',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Shop: ${report['shopName'] ?? report['shopId'] ?? 'Unknown'}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: status == 'dismissed'
                                  ? null
                                  : () => _setReportStatus(
                                        reportDoc.reference,
                                        'dismissed',
                                      ),
                              child: const Text('Dismiss'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              onPressed: status == 'resolved'
                                  ? null
                                  : () => _setReportStatus(
                                        reportDoc.reference,
                                        'resolved',
                                      ),
                              child: const Text('Resolve'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
