import 'package:flutter/material.dart';

import '../widgets/app_card.dart';

class ShopDetailsScreen extends StatelessWidget {
  const ShopDetailsScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: onBack == null
            ? null
            : IconButton(
                onPressed: onBack,
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back),
              ),
        title: const Text('Nearby ration shops'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const _ShopCard(
            name: 'Green Valley Ration Shop',
            address: 'Main Road, Ward 12',
            distance: '1.2 km',
            phone: '+91 98765 43210',
            timing: '9:00 AM - 5:00 PM',
          ),
          const SizedBox(height: 12),
          const _ShopCard(
            name: 'Community Fair Price Shop',
            address: 'Market Street, Ward 8',
            distance: '2.4 km',
            phone: '+91 91234 56780',
            timing: '8:30 AM - 4:30 PM',
          ),
        ],
      ),
    );
  }
}

class _ShopCard extends StatelessWidget {
  const _ShopCard({
    required this.name,
    required this.address,
    required this.distance,
    required this.phone,
    required this.timing,
  });

  final String name;
  final String address;
  final String distance;
  final String phone;
  final String timing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.storefront, color: colors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(address, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Text(
                distance,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF176B45),
                ),
              ),
            ],
          ),
          const Divider(height: 28),
          _InfoRow(icon: Icons.phone_outlined, text: phone),
          const SizedBox(height: 10),
          _InfoRow(icon: Icons.schedule_outlined, text: timing),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.directions_outlined),
              label: const Text('Get directions'),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF176B45)),
        const SizedBox(width: 10),
        Text(text),
      ],
    );
  }
}
