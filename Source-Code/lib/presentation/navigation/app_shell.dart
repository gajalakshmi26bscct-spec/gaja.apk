import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../screens/alerts_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/family_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/rations_screen.dart';
import '../screens/login_screen.dart';
import '../../data/services/auth_service.dart';
import '../screens/distribution_schedule_screen.dart';
import '../screens/shop_details_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  Stream<User?>? _authStateChanges;

  @override
  void initState() {
    super.initState();
    _authStateChanges = FirebaseAuth.instance.authStateChanges();
    AuthService().registerPushNotifications().then(
      (_) {},
      onError: (_) {},
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _authStateChanges,
      builder: (context, snapshot) {
        if (snapshot.data == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
              (_) => false,
            );
          });
        }
        final screens = [
          DashboardScreen(
            onCheckStock: () => setState(() => _selectedIndex = 1),
            onDistributionSchedule: () => setState(() => _selectedIndex = 5),
            onShopDetails: () => setState(() => _selectedIndex = 6),
            onNotifications: () => setState(() => _selectedIndex = 3),
            onProfile: () => setState(() => _selectedIndex = 4),
          ),
          const RationsScreen(),
          const FamilyScreen(),
          const AlertsScreen(),
          const ProfileScreen(),
          DistributionScheduleScreen(onBack: () => setState(() => _selectedIndex = 0)),
          ShopDetailsScreen(onBack: () => setState(() => _selectedIndex = 0)),
        ];
        final navigationIndex = _selectedIndex < 5 ? _selectedIndex : 0;
        return Scaffold(
          body: IndexedStack(index: _selectedIndex, children: screens),
          bottomNavigationBar: NavigationBar(
            selectedIndex: navigationIndex,
            onDestinationSelected: (index) =>
                setState(() => _selectedIndex = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: 'Overview',
              ),
              NavigationDestination(
                icon: Icon(Icons.inventory_2_outlined),
                selectedIcon: Icon(Icons.inventory_2),
                label: 'Rations',
              ),
              NavigationDestination(
                icon: Icon(Icons.family_restroom_outlined),
                selectedIcon: Icon(Icons.family_restroom),
                label: 'Family',
              ),
              NavigationDestination(
                icon: Icon(Icons.notifications_outlined),
                selectedIcon: Icon(Icons.notifications),
                label: 'Alerts',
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
