import 'package:flutter/material.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:garbage_collection_app/constants/app_colors.dart';
import 'package:garbage_collection_app/widgets/pick_up_widgets/stat_card.dart';

class ImpactStatsGrid extends StatefulWidget {
  const ImpactStatsGrid({super.key});

  @override
  State<ImpactStatsGrid> createState() => _ImpactStatsGridState();
}

class _ImpactStatsGridState extends State<ImpactStatsGrid> {
  final LocalAuth _auth = LocalAuth.instance;
  final LocalDatabase _firestore = LocalDatabase.instance;

  int totalPoints = 0;
  double totalCarbonSaved = 0.0;

  @override
  void initState() {
    super.initState();
    _fetchImpactStats();
  }

  Future<void> _fetchImpactStats() async {
    final user = _auth.currentUser;
    if (user == null) return;

    try {
      final snapshot = await _firestore
          .collection('pickups')
          .where('userId', isEqualTo: user.uid)
          .where('status', isEqualTo: 'completed')
          .get();

      int points = 0;
      double carbon = 0.0;

      for (var doc in snapshot.docs) {
        final data = doc.data();
        final quantity = (data['quantity'] as num?)?.toInt() ?? 0;
        final wasteType = data['wasteType'] as String? ?? 'General';

        // Calculate points (example: 10 points per bag)
        points += quantity * 10;

        // Calculate carbon saved (example: based on waste type)
        switch (wasteType) {
          case 'General':
            carbon += quantity * 2.0; // 2 kg per bag
            break;
          case 'Recyclable':
            carbon += quantity * 1.0; // 1 kg per bag
            break;
          case 'Organic':
            carbon += quantity * 3.0; // 3 kg per bag
            break;
          default:
            carbon += quantity * 1.5;
        }
      }

      if (mounted) {
        setState(() {
          totalPoints = points;
          totalCarbonSaved = carbon;
        });
      }
    } catch (e) {
      debugPrint('Error fetching impact stats: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 2,
      mainAxisSpacing: 2,
      childAspectRatio: 1.5,
      children: [
        StatCard(
          
          icon: Icons.star_border,
          title: 'Points Earned',
          value: totalPoints.toString(),
          color: Colors.orange,
        ),
        StatCard(
          icon: Icons.eco,
          title: 'Carbon Saved',
          value: '${totalCarbonSaved.toStringAsFixed(1)} kg',
          color: AppColors.green,
        ),
      ],
    );
  }
}
