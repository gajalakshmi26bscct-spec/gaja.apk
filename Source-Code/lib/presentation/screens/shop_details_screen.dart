import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../widgets/app_card.dart';

class _Shop {
  const _Shop({
    required this.id,
    required this.name,
    required this.address,
    required this.phone,
    required this.timing,
    required this.distanceKm,
    required this.isOpen,
    required this.latitude,
    required this.longitude,
    this.availableItems = const [],
    this.distributionDate,
  });

  final String id;
  final String name;
  final String address;
  final String phone;
  final String timing;
  final double distanceKm;
  final bool isOpen;
  final double? latitude;
  final double? longitude;
  final List<String> availableItems;
  final DateTime? distributionDate;
}

class ShopDetailsScreen extends StatefulWidget {
  const ShopDetailsScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<ShopDetailsScreen> createState() => _ShopDetailsScreenState();
}

class _ShopDetailsScreenState extends State<ShopDetailsScreen> {
  final _searchController = TextEditingController();
  Position? _position;
  double? _distanceLimit;
  bool _locating = false;
  String _availableItem = 'All items';
  DateTime? _distributionDate;

  static const _fallbackShops = [
    _Shop(
      id: 'green-valley',
      name: 'Green Valley Ration Shop',
      address: 'Main Road, Ward 12',
      phone: '+91 98765 43210',
      timing: '9:00 AM - 5:00 PM',
      distanceKm: 1.2,
      isOpen: true,
      latitude: null,
      longitude: null,
      availableItems: const ['Rice', 'Wheat', 'Sugar'],
      distributionDate: null,
    ),
    _Shop(
      id: 'community-market',
      name: 'Community Fair Price Shop',
      address: 'Market Street, Ward 8',
      phone: '+91 91234 56780',
      timing: '8:30 AM - 4:30 PM',
      distanceKm: 2.4,
      isOpen: true,
      latitude: null,
      longitude: null,
      availableItems: const ['Rice', 'Wheat', 'Sugar'],
      distributionDate: null,
    ),
    _Shop(
      id: 'southgate',
      name: 'Southgate Ration Center',
      address: 'Southgate Road, Ward 18',
      phone: '+91 99887 66554',
      timing: '10:00 AM - 6:00 PM',
      distanceKm: 4.1,
      isOpen: false,
      latitude: null,
      longitude: null,
      availableItems: const ['Rice', 'Wheat', 'Cooking Oil'],
      distributionDate: null,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _locate();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) setState(() => _locating = false);
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) setState(() => _locating = false);
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );
      if (mounted) setState(() => _position = position);
    } catch (_) {
      // Keep the fallback distance data available when location is unavailable.
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  double _distanceFrom(Position position, Map<String, dynamic> data) {
    final latitude = (data['latitude'] as num?)?.toDouble();
    final longitude = (data['longitude'] as num?)?.toDouble();
    if (latitude == null || longitude == null) return 0;
    const earthRadiusKm = 6371.0;
    final lat1 = position.latitude * math.pi / 180;
    final lat2 = latitude * math.pi / 180;
    final latDelta = (latitude - position.latitude) * math.pi / 180;
    final lonDelta = (longitude - position.longitude) * math.pi / 180;
    final a = math.sin(latDelta / 2) * math.sin(latDelta / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(lonDelta / 2) *
            math.sin(lonDelta / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadiusKm * c;
  }

  List<_Shop> _fromDocuments(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) {
    if (documents.isEmpty) return _fallbackShops;
    return documents.map((document) {
      final data = document.data();
      final fallbackDistance =
          (_fallbackShops.where((shop) => shop.id == document.id).isNotEmpty)
              ? _fallbackShops
                  .firstWhere((shop) => shop.id == document.id)
                  .distanceKm
              : 0.0;
      final distance = _position == null
          ? fallbackDistance
          : _distanceFrom(_position!, data);
      final stockItems =
          (data['stock'] as Map<String, dynamic>?)?['items'] as List<dynamic>? ??
              [];
      final availableItems = stockItems
          .whereType<Map>()
          .where((item) => (item['quantity'] as num? ?? 0) > 0)
          .map((item) => item['name'] as String? ?? '')
          .where((name) => name.isNotEmpty)
          .toSet()
          .toList();
      final distributionTimestamp =
          data['distributionDate'] as Timestamp?;
      final distributionDate = distributionTimestamp?.toDate();
      return _Shop(
        id: document.id,
        name: data['shopName'] as String? ?? 'Ration shop',
        address: data['address'] as String? ?? 'Address unavailable',
        phone: data['contactNumber'] as String? ?? 'Not provided',
        timing: data['timing'] as String? ?? 'Contact shop for timings',
        distanceKm: distance,
        isOpen: data['isOpen'] == true,
        latitude: (data['latitude'] as num?)?.toDouble(),
        longitude: (data['longitude'] as num?)?.toDouble(),
        availableItems: availableItems,
        distributionDate: distributionDate,
      );
    }).toList()
      ..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: widget.onBack == null
            ? null
            : IconButton(
                onPressed: widget.onBack,
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back),
              ),
        title: const Text('Search ration shops'),
        actions: [
          IconButton(
            tooltip: 'Use current location',
            onPressed: _locating ? null : _locate,
            icon: _locating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('shops')
            .where('verificationStatus', isEqualTo: 'verified')
            .snapshots(),
        builder: (context, snapshot) {
          final shops = _fromDocuments(snapshot.data?.docs ?? []);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText: 'Search shop name, address or area',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _availableItem,
                            isDense: true,
                            decoration: const InputDecoration(
                              labelText: 'Available item',
                              prefixIcon: Icon(Icons.inventory_2_outlined),
                            ),
                            items: const [
                              'All items',
                              'Rice',
                              'Wheat',
                              'Sugar',
                              'Toor Dal',
                              'Moong Dal',
                              'Cooking Oil',
                              'Salt',
                            ].map(
                              (item) => DropdownMenuItem(
                                value: item,
                                child: Text(item),
                              ),
                            ).toList(),
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => _availableItem = value);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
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
                            icon: const Icon(Icons.calendar_month_outlined),
                            label: Text(
                              _distributionDate == null
                                  ? 'Distribution date'
                                  : '${_distributionDate!.day}/${_distributionDate!.month}/${_distributionDate!.year}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_distributionDate != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () =>
                              setState(() => _distributionDate = null),
                          child: const Text('Clear date'),
                        ),
                      ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChip(
                            label: 'All',
                            selected: _distanceLimit == null,
                            onSelected: () =>
                                setState(() => _distanceLimit = null),
                          ),
                          _FilterChip(
                            label: 'Within 1 km',
                            selected: _distanceLimit == 1,
                            onSelected: () =>
                                setState(() => _distanceLimit = 1),
                          ),
                          _FilterChip(
                            label: 'Within 3 km',
                            selected: _distanceLimit == 3,
                            onSelected: () =>
                                setState(() => _distanceLimit = 3),
                          ),
                          _FilterChip(
                            label: 'Within 5 km',
                            selected: _distanceLimit == 5,
                            onSelected: () =>
                                setState(() => _distanceLimit = 5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _ShopList(
                  shops: shops,
                  query: _searchController.text,
                  distanceLimit: _distanceLimit,
                  availableItem: _availableItem,
                  distributionDate: _distributionDate,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: selected,
        onSelected: (_) => onSelected(),
        label: Text(label),
      ),
    );
  }
}

class _ShopList extends StatelessWidget {
  const _ShopList({
    required this.shops,
    required this.query,
    required this.distanceLimit,
    required this.availableItem,
    required this.distributionDate,
  });

  final List<_Shop> shops;
  final String query;
  final double? distanceLimit;
  final String availableItem;
  final DateTime? distributionDate;

  @override
  Widget build(BuildContext context) {
    final normalizedQuery = query.trim().toLowerCase();
    final filtered = shops.where((shop) {
      final matchesSearch = normalizedQuery.isEmpty ||
          shop.name.toLowerCase().contains(normalizedQuery) ||
          shop.address.toLowerCase().contains(normalizedQuery);
      final matchesDistance =
          distanceLimit == null || shop.distanceKm <= distanceLimit!;
      final matchesItem = availableItem == 'All items' ||
          shop.availableItems
              .map((item) => item.toLowerCase())
              .contains(availableItem.toLowerCase());
      final matchesDate = distributionDate == null ||
          (shop.distributionDate != null &&
              shop.distributionDate!.year == distributionDate!.year &&
              shop.distributionDate!.month == distributionDate!.month &&
              shop.distributionDate!.day == distributionDate!.day);
      return matchesSearch &&
          matchesDistance &&
          matchesItem &&
          matchesDate;
    }).toList();

    if (filtered.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.storefront_outlined, size: 48),
            SizedBox(height: 12),
            Text('No ration shops match your filters'),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      itemCount: filtered.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final shop = filtered[index];
        return _ShopCard(
          shop: shop,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ShopDetailScreen(shop: shop),
            ),
          ),
        );
      },
    );
  }
}

class _ShopCard extends StatelessWidget {
  const _ShopCard({required this.shop, required this.onTap});

  final _Shop shop;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AppCard(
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
                        shop.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        shop.address,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: shop.isOpen
                            ? const Color(0xFFDCEFE3)
                            : const Color(0xFFFFEDC7),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        shop.isOpen ? 'Open' : 'Closed',
                        style: TextStyle(
                          color: shop.isOpen
                              ? const Color(0xFF176B45)
                              : const Color(0xFFA15C00),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${shop.distanceKm.toStringAsFixed(1)} km',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.phone_outlined, size: 18),
                const SizedBox(width: 8),
                Text(shop.phone),
                const Spacer(),
                const Text(
                  'View details',
                  style: TextStyle(
                    color: Color(0xFF176B45),
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: Color(0xFF176B45),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _callShop(String phone) async {
  final normalizedPhone = phone.replaceAll(RegExp(r'[^\d+]'), '');
  await launchUrl(
    Uri(scheme: 'tel', path: normalizedPhone),
  );
}

Future<void> _openMap(_Shop shop) async {
  final uri = shop.latitude != null && shop.longitude != null
      ? Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=${shop.latitude},${shop.longitude}',
        )
      : Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(shop.address)}',
        );
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

Future<void> _reportIncorrectInformation(
  BuildContext context,
  _Shop shop,
) async {
  final subjectController = TextEditingController();
  final detailsController = TextEditingController();
  final submitted = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Report incorrect information'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: subjectController,
            decoration: const InputDecoration(
              labelText: 'Issue',
              hintText: 'Wrong address, phone or schedule',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: detailsController,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Details',
              alignLabelWithHint: true,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Submit'),
        ),
      ],
    ),
  );
  final details = detailsController.text.trim();
  final subject = subjectController.text.trim();
  subjectController.dispose();
  detailsController.dispose();
  if (submitted != true ||
      subject.isEmpty ||
      details.isEmpty ||
      FirebaseAuth.instance.currentUser == null) {
    return;
  }
  await FirebaseFirestore.instance.collection('reports').add({
    'reporterUid': FirebaseAuth.instance.currentUser!.uid,
    'shopId': shop.id,
    'shopName': shop.name,
    'subject': subject,
    'details': details,
    'status': 'open',
    'createdAt': FieldValue.serverTimestamp(),
    'updatedAt': FieldValue.serverTimestamp(),
  });
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report submitted for admin review')),
    );
  }
}

class ShopDetailScreen extends StatelessWidget {
  const ShopDetailScreen({super.key, required this.shop});

  final _Shop shop;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shop details')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCEFE3),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.storefront,
                        color: Color(0xFF176B45),
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        shop.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _DetailRow(
                  icon: Icons.location_on_outlined,
                  label: 'Address',
                  value: shop.address,
                ),
                const SizedBox(height: 14),
                _DetailRow(
                  icon: Icons.near_me_outlined,
                  label: 'Distance',
                  value: '${shop.distanceKm.toStringAsFixed(1)} km away',
                ),
                const SizedBox(height: 14),
                _DetailRow(
                  icon: Icons.phone_outlined,
                  label: 'Contact',
                  value: shop.phone,
                ),
                const SizedBox(height: 14),
                _DetailRow(
                  icon: Icons.schedule_outlined,
                  label: 'Distribution hours',
                  value: shop.timing,
                ),
                if (shop.distributionDate != null) ...[
                  const SizedBox(height: 14),
                  _DetailRow(
                    icon: Icons.event_available_outlined,
                    label: 'Next distribution',
                    value:
                        '${shop.distributionDate!.day}/${shop.distributionDate!.month}/${shop.distributionDate!.year}',
                  ),
                ],
                if (shop.availableItems.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _DetailRow(
                    icon: Icons.inventory_2_outlined,
                    label: 'Available items',
                    value: shop.availableItems.join(', '),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: shop.phone == 'Not provided'
                      ? null
                      : () => _callShop(shop.phone),
                  icon: const Icon(Icons.call),
                  label: const Text('Call shop'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _openMap(shop),
                  icon: const Icon(Icons.directions_outlined),
                  label: const Text('Directions'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: () =>
                  _reportIncorrectInformation(context, shop),
              icon: const Icon(Icons.report_problem_outlined),
              label: const Text('Report incorrect information'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: const Color(0xFF176B45)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
