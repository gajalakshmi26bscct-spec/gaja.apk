import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../widgets/app_card.dart';

class DistributionScheduleScreen extends StatelessWidget {
  const DistributionScheduleScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(
        leading: onBack == null
            ? null
            : IconButton(
                onPressed: onBack,
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back),
              ),
        title: const Text('Distribution schedule'),
      ),
      body: user == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .snapshots(),
              builder: (context, profileSnapshot) {
                if (!profileSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final profile = profileSnapshot.data?.data();
                final selectedShop =
                    profile?['selectedShop'] as Map<String, dynamic>?;
                final shopId = selectedShop?['id'] as String?;
                if (shopId == null) {
                  return const Center(
                    child: Text('Select a ration shop to view its schedule'),
                  );
                }
                return StreamBuilder<
                    DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('shops')
                      .doc(shopId)
                      .snapshots(),
                  builder: (context, shopSnapshot) {
                    if (!shopSnapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }
                    final shop = shopSnapshot.data?.data();
                    if (shop == null) {
                      return const Center(
                        child: Text('Shop schedule unavailable'),
                      );
                    }
                    final timestamp =
                        shop['distributionDate'] as Timestamp?;
                    final distributionDate = timestamp?.toDate();
                    final timing =
                        shop['timing'] as String? ?? 'Contact shop';
                    final isOpen = shop['isOpen'] == true;
                    return ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                      children: [
                        AppCard(
                          padding: const EdgeInsets.all(20),
                          child: Row(
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCEFE3),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(
                                  Icons.calendar_month,
                                  color: Color(0xFF176B45),
                                  size: 30,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Next distribution',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      distributionDate == null
                                          ? 'Date not published'
                                          : _formatDate(distributionDate),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      timing,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: isOpen
                                      ? const Color(0xFFDCEFE3)
                                      : const Color(0xFFFFEDC7),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  isOpen ? 'Open' : 'Closed',
                                  style: TextStyle(
                                    color: isOpen
                                        ? const Color(0xFF176B45)
                                        : const Color(0xFFA15C00),
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'Shop information',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                shop['shopName'] as String? ??
                                    'Ration shop',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                shop['address'] as String? ??
                                    'Address unavailable',
                              ),
                              const SizedBox(height: 6),
                              Text(
                                shop['contactNumber'] as String? ??
                                    'Contact unavailable',
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/'
      '${date.year}';
}
