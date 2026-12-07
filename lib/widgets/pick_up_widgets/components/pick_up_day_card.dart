import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:flutter/material.dart';
import 'package:garbage_collection_app/services/pick_up_service.dart';
import 'package:garbage_collection_app/widgets/pick_up_widgets/components/pick_helpers.dart';
import 'package:garbage_collection_app/widgets/pick_up_widgets/components/pickup_card.dart';
import 'package:garbage_collection_app/widgets/pick_up_widgets/components/pickup_schedule_dialog.dart';

class PickUpDayCard extends StatefulWidget {
  const PickUpDayCard({super.key});

  @override
  State<PickUpDayCard> createState() => _PickUpDayCardState();
}

class _PickUpDayCardState extends State<PickUpDayCard> {
  final LocalAuth _auth = LocalAuth.instance;
  final LocalDatabase _firestore = LocalDatabase.instance;
  final pickupService = PickUpService();

  bool _isLoading = false;

  void _showSnack(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _cancelPickup(String id) async {
    setState(() => _isLoading = true);
    try {
      await _firestore.collection('pickups').doc(id).update({
        'status': 'cancelled',
      });
      if (!mounted) return;
      _showSnack(context, 'Pickup cancelled successfully.');
    } catch (e) {
      if (!mounted) return;
      _showSnack(context, 'Error cancelling pickup: $e');
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _openScheduleDialog() async {
    await showDialog(
      context: context,
      builder: (ctx) => PickUpScheduleDialog(
        onSuccess: () => _showSnack(context, 'Pickup scheduled successfully!'),
        pickupService: pickupService,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    if (user == null) {
      return const Center(
        child: Text(
          'Please log in to view pickups.',
          style: TextStyle(fontSize: 16, color: Colors.black87),
        ),
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore
          .collection('pickups')
          .where('userId', isEqualTo: user.uid)
          .where('status', isEqualTo: 'scheduled')
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return buildErrorCard();
        if (snapshot.connectionState == ConnectionState.waiting) {
          return buildShimmerCard();
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return buildEmptyCard(
            context: context,
            isLoading: _isLoading,
            onSchedule: _openScheduleDialog,
          );
        }

        final document = snapshot.data!.docs.first;
        final data = document.data() as Map<String, dynamic>;
        final id = document.id;
        final rawDate = data['date'];
        final pickupDate = rawDate is Timestamp ? rawDate.toDate() : null;

        if (pickupDate == null) return buildInvalidCard();

        return PickupCard(
          id: id,
          date: pickupDate,
          address: data['address'] is String
              ? data['address'] as String
              : 'No address',
          timeFrame: data['timeFrame'] is String
              ? data['timeFrame'] as String
              : 'N/A',
          wasteType: data['wasteType'] is String
              ? data['wasteType'] as String
              : 'N/A',
          quantity: (data['quantity'] as num?)?.toInt() ?? 0,
          notes: data['notes'] is String ? data['notes'] as String : 'No notes',
          price: (data['price'] as num?)?.toDouble() ?? 0.0,
          isLoading: _isLoading,
          onCancel: _cancelPickup,
        );
      },
    );
  }
}
