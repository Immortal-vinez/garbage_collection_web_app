import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/services/subscription_service.dart';

class SubscriptionSetupScreen extends StatefulWidget {
  const SubscriptionSetupScreen({super.key});
  @override
  State<SubscriptionSetupScreen> createState() =>
      _SubscriptionSetupScreenState();
}

class _SubscriptionSetupScreenState extends State<SubscriptionSetupScreen> {
  String? _selectedType;
  bool _isLoading = false;
  bool _isLoadingProfile = true;
  String? _profileLoadError;
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _pickupAreaController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadSavedDetails();
  }

  @override
  void dispose() {
    _addressController.dispose();
    _pickupAreaController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedDetails() async {
    final user = LocalAuth.instance.currentUser;
    if (user == null) {
      setState(() => _isLoadingProfile = false);
      return;
    }

    try {
      final profile = await LocalDatabase.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = profile.data();
      if (!mounted) return;
      setState(() {
        _addressController.text = data?['address'] as String? ?? '';
        _pickupAreaController.text = data?['pickupArea'] as String? ?? '';
        _isLoadingProfile = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _profileLoadError =
            'Saved pickup details could not be loaded. Please enter them below.';
        _isLoadingProfile = false;
      });
    }
  }

  Future<void> _confirmSubscription() async {
    if (_selectedType == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Select subscription type')));
      return;
    }
    if (_addressController.text.trim().isEmpty ||
        _pickupAreaController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter your pickup address and pickup area.'),
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      await SubscriptionService().requestSubscription(
        subscriptionType: _selectedType!,
        address: _addressController.text,
        pickupArea: _pickupAreaController.text,
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Choose a Subscription Plan',
          style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Choose a subscription plan',
              style: GoogleFonts.nunito(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Enter your address and pickup area. The administrator will assign your collection route and schedule.',
              style: GoogleFonts.nunito(fontSize: 14, color: Colors.grey[700]),
            ),
            const SizedBox(height: 20),
            if (_profileLoadError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _profileLoadError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            TextField(
              controller: _addressController,
              enabled: !_isLoadingProfile && !_isLoading,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Pickup address',
                hintText: 'Street, house number, or landmark',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _pickupAreaController,
              enabled: !_isLoadingProfile && !_isLoading,
              decoration: const InputDecoration(
                labelText: 'Pickup area',
                hintText: 'Type your neighborhood or community',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Available subscription plans',
              style: GoogleFonts.nunito(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: LocalDatabase.instance
                  .collection('subscription_plans')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text(
                    'Could not load subscription plans. Please try again later.',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final plans = snapshot.data!.docs
                    .where((plan) => plan.get('isActive') == true)
                    .toList();
                if (plans.isEmpty) {
                  return const Text(
                    'No subscription plans are available yet. Please check back later.',
                  );
                }
                return Column(
                  children: [
                    for (final plan in plans)
                      _buildPlanCard(plan.id, plan.data()),
                  ],
                );
              },
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _confirmSubscription,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : Text(
                        'Request Subscription',
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanCard(String id, Map<String, dynamic> plan) {
    final isSelected = _selectedType == id;
    final name = plan['name'] as String? ?? 'Subscription plan';
    final price = plan['price'] is num
        ? (plan['price'] as num).toStringAsFixed(2)
        : '—';
    final frequency = switch (plan['frequency']) {
      'weekly' => 'Every week',
      'bi_weekly' => 'Every 2 weeks',
      'monthly' => 'Once per month',
      _ => 'Collection schedule assigned by admin',
    };
    return GestureDetector(
      onTap: () => setState(() => _selectedType = id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryGreen.withAlpha(25)
              : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primaryGreen : Colors.grey[300]!,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.recycling_outlined, size: 28),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: GoogleFonts.nunito(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'ZMW $price',
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      color: AppColors.primaryGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    frequency,
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
            ),
          ],
        ),
      ),
    );
  }
}
