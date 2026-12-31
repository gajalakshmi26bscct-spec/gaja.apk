import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../data/services/auth_service.dart';
import '../widgets/app_card.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _rationCardController = TextEditingController();
  final _addressController = TextEditingController();
  final _emailController = TextEditingController();
  final _authService = AuthService();
  bool _editing = false;
  bool _loading = true;
  bool _saving = false;
  String _selectedShopId = 'green-valley';

  static const _shops = [
    {
      'id': 'green-valley',
      'name': 'Green Valley Ration Shop',
      'address': 'Main Road, Ward 12',
      'phone': '+91 98765 43210',
      'timing': '9:00 AM - 5:00 PM',
    },
    {
      'id': 'community-market',
      'name': 'Community Fair Price Shop',
      'address': 'Market Street, Ward 8',
      'phone': '+91 91234 56780',
      'timing': '8:30 AM - 4:30 PM',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _rationCardController.dispose();
    _addressController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final user = _authService.currentUser;
    final profile = await _authService.getProfile();
    if (!mounted) return;
    _nameController.text =
        (profile?['name'] as String?) ?? user?.displayName ?? '';
    _phoneController.text = profile?['phone'] as String? ?? '';
    _rationCardController.text =
        profile?['rationCardNumber'] as String? ?? '';
    _addressController.text = profile?['address'] as String? ?? '';
    _emailController.text =
        (profile?['email'] as String?) ?? user?.email ?? '';
    final selectedShop = profile?['selectedShop'] as Map?;
    _selectedShopId =
        (selectedShop?['id'] as String?) ?? _selectedShopId;
    setState(() => _loading = false);
  }

  Future<void> _saveProfile() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final shop = _shops.firstWhere(
        (shop) => shop['id'] == _selectedShopId,
      );
      await _authService.updateProfile(
        name: _nameController.text.trim(),
        email: _emailController.text.trim(),
        phone: _phoneController.text.trim(),
        rationCardNumber: _rationCardController.text.trim(),
        address: _addressController.text.trim(),
        selectedShopId: shop['id']!,
        selectedShopName: shop['name']!,
        selectedShopAddress: shop['address']!,
        selectedShopPhone: shop['phone']!,
        selectedShopTiming: shop['timing']!,
      );
      if (!mounted) return;
      setState(() => _editing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated')),
      );
    } on FirebaseAuthException catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Unable to update profile')),
      );
    } on FirebaseException catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Unable to save profile securely')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out'),
        content: const Text('Do you want to end this session?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _authService.logout();
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('My profile'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _editing = !_editing),
            child: Text(_editing ? 'Cancel' : 'Edit'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              AppCard(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor:
                          Theme.of(context).colorScheme.primaryContainer,
                      child: Text(
                        (_nameController.text.trim().isEmpty
                                ? 'R'
                                : _nameController.text.trim()[0])
                            .toUpperCase(),
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _nameController.text.trim().isEmpty
                                ? 'RATIONWISE member'
                                : _nameController.text.trim(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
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
              const SizedBox(height: 18),
              TextFormField(
                controller: _nameController,
                enabled: _editing,
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Name is required' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _emailController,
                enabled: false,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email address',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phoneController,
                enabled: _editing,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone number',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (value) {
                  final phone =
                      value?.replaceAll(RegExp(r'\D'), '') ?? '';
                  if (phone.isEmpty) return 'Phone number is required';
                  if (phone.length != 10) {
                    return 'Enter a valid 10-digit phone number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _rationCardController,
                enabled: _editing,
                decoration: const InputDecoration(
                  labelText: 'Ration card number',
                  prefixIcon: Icon(Icons.credit_card_outlined),
                ),
                validator: (value) {
                  final card =
                      value?.replaceAll(RegExp(r'\s'), '') ?? '';
                  if (card.isEmpty) return 'Ration card number is required';
                  if (card.length < 6) {
                    return 'Enter a valid ration card number';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _addressController,
                enabled: _editing,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Residential address',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (value) {
                  final address = value?.trim() ?? '';
                  if (address.isEmpty) return 'Residential address is required';
                  if (address.length < 10) {
                    return 'Enter a complete residential address';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: _selectedShopId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Selected ration shop',
                  prefixIcon: Icon(Icons.storefront_outlined),
                ),
                items: _shops
                    .map(
                      (shop) => DropdownMenuItem(
                        value: shop['id'],
                        child: Text(
                          shop['name']!,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: _editing
                    ? (value) {
                        if (value != null) {
                          setState(() => _selectedShopId = value);
                        }
                      }
                    : null,
                validator: (value) =>
                    value == null ? 'Select a ration shop' : null,
              ),
              const SizedBox(height: 12),
              Builder(
                builder: (context) {
                  final shop = _shops.firstWhere(
                    (shop) => shop['id'] == _selectedShopId,
                  );
                  return AppCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.storefront,
                              color: Color(0xFF176B45),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                shop['name']!,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          shop['address']!,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${shop['phone']}  |  ${shop['timing']}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),
              if (_editing)
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _saving ? null : _saveProfile,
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
                            'Save changes',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout),
                  label: const Text(
                    'Log out',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
