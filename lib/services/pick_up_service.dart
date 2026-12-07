import 'dart:developer' as developer;

import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/data/local_auth.dart';

class PickUpService {
  final LocalDatabase _firestore = LocalDatabase.instance;
  final LocalAuth _auth = LocalAuth.instance;

  /// Schedule a new pickup for the logged-in user
  Future<void> schedulePickup({
    required DateTime date,
    required String timeFrame,
    String? address,
    required String wasteType,
    required int quantity,
    required double price,
    String? notes,
    String? landmark,
    double? latitude,
    double? longitude,
  }) async {
    final user = LocalAuth.instance.currentUser;

    if (user == null) {
      throw Exception("User not logged in");
    }

    // If address not provided, fetch from user's profile
    if (address == null || address.isEmpty) {
      final userDoc = await _firestore.collection('users').doc(user.uid).get();
      address = userDoc.data()?['address'] ?? '';
    }

    // Check if there's an active pickup
    final activePickup = await LocalDatabase.instance
        .collection('pickups')
        .where('userId', isEqualTo: user.uid)
        .where('status', whereIn: ['scheduled', 'in_progress'])
        .limit(1)
        .get();

    if (activePickup.docs.isNotEmpty) {
      throw Exception(
        "Please cancel your current pickup before scheduling a new one",
      );
    }

    await LocalDatabase.instance.collection('pickups').add({
      'userId': user.uid,
      'date': Timestamp.fromDate(date),
      'timeFrame': timeFrame,
      'address': address,
      'landmark': landmark ?? '',
      'latitude': latitude,
      'longitude': longitude,
      'wasteType': wasteType,
      'quantity': quantity,
      'price': price,
      'notes': notes ?? '',
      'status': 'scheduled',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Get the current active pickup for the logged-in user
  Stream<Map<String, dynamic>?> getCurrentPickup() {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream.value(null);
    }

    return _firestore
        .collection('pickups')
        .where('userId', isEqualTo: user.uid)
        .where('status', whereIn: ['scheduled', 'in_progress'])
        .limit(1)
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.isNotEmpty ? snapshot.docs.first.data() : null,
        );
  }

  /// Cancel a pickup
  Future<void> cancelPickup(String pickupId) async {
    await _firestore.collection('pickups').doc(pickupId).update({
      'status': 'cancelled',
    });
  }

  /// Update the status of a pickup
  Future<void> updatePickupStatus(String pickupId, String newStatus) async {
    await _firestore.collection('pickups').doc(pickupId).update({
      'status': newStatus,
    });
  }

  /// Get pickup history as Future (existing method)
  Future<List<Map<String, dynamic>>> getPickupHistory() async {
    final user = _auth.currentUser;

    if (user == null) {
      developer.log(
        'Cannot fetch pickup history because no user is logged in.',
        name: 'PickUpService',
        level: 900,
      );
      return [];
    }

    try {
      final snapshot = await _firestore
          .collection('pickups')
          .where('userId', isEqualTo: user.uid)
          .where(
            'status',
            whereIn: [
              'completed',
              'cancelled',
              'scheduled',
              'in_progress',
              'missed',
            ],
          )
          .orderBy('createdAt', descending: true)
          .get();

      final List<Map<String, dynamic>> results = snapshot.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
      return results;
    } catch (error, stackTrace) {
      developer.log(
        'Error fetching pickup history',
        name: 'PickUpService',
        error: error,
        stackTrace: stackTrace,
      );
      return [];
    }
  }

  /// NEW: Get pickup history as Stream (real-time updates)
  Stream<List<Map<String, dynamic>>> getPickupHistoryStream() {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('pickups')
        .where('userId', isEqualTo: user.uid)
        .where(
          'status',
          whereIn: [
            'completed',
            'cancelled',
            'scheduled',
            'in_progress',
            'missed',
          ],
        )
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          final List<Map<String, dynamic>> results = snapshot.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return data;
          }).toList();
          return results;
        });
  }
}
