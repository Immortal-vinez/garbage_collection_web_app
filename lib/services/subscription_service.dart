import 'dart:developer' as developer;

import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/models/subscription_schedule_model.dart';

class SubscriptionService {
  SubscriptionService({LocalDatabase? database, LocalAuth? auth})
    : _database = database ?? LocalDatabase.instance,
      _auth = auth ?? LocalAuth.instance;

  final LocalDatabase _database;
  final LocalAuth _auth;

  static const supportedFrequencies = {'weekly', 'bi_weekly', 'monthly'};
  static const _legacyPlanFrequencies = {
    'weekly': 'weekly',
    'bi_weekly': 'bi_weekly',
    'monthly': 'monthly',
  };
  static const _subscriptionDuration = '365 days';
  static const _pickupGenerationDays = 90;

  Stream<QuerySnapshot<Map<String, dynamic>>> watchRequests() => _database
      .collection('subscription_requests')
      .orderBy('submittedAt', descending: true)
      .snapshots();

  Future<String> requestSubscription({
    required String subscriptionType,
    required String address,
    required String pickupArea,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const LocalAuthException('User not logged in.');
    }
    final planSnapshot = await _database
        .collection('subscription_plans')
        .doc(subscriptionType)
        .get();
    final plan = planSnapshot.data();
    if (plan == null || plan['isActive'] != true) {
      throw StateError('This subscription plan is no longer available.');
    }

    final name = plan['name'];
    final price = plan['price'];
    final frequency = plan['frequency'];
    if (name is! String ||
        name.trim().isEmpty ||
        price is! num ||
        !price.isFinite ||
        price < 0 ||
        frequency is! String ||
        !supportedFrequencies.contains(frequency)) {
      throw StateError('The selected subscription plan is not configured.');
    }
    final normalizedAddress = address.trim();
    if (normalizedAddress.isEmpty) {
      throw ArgumentError('Pickup address is required.');
    }
    final normalizedPickupArea = pickupArea.trim();
    if (normalizedPickupArea.isEmpty) {
      throw ArgumentError('Pickup area is required.');
    }

    final pending = await _database
        .collection('subscription_requests')
        .where('userId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'pending')
        .limit(1)
        .get();
    if (pending.docs.isNotEmpty) {
      throw StateError('A subscription request is already awaiting review.');
    }

    final activeSchedules = await _database
        .collection('subscription_schedules')
        .where('userId', isEqualTo: user.uid)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .get();
    if (activeSchedules.docs.isNotEmpty) {
      throw StateError('An active subscription already exists.');
    }

    final userSnapshot = await _database
        .collection('users')
        .doc(user.uid)
        .get();
    final userData = userSnapshot.data();
    if (userData == null) {
      throw StateError('User profile not found.');
    }
    await _database.collection('users').doc(user.uid).update({
      'address': normalizedAddress,
      'pickupArea': normalizedPickupArea,
    });

    final request = _database.collection('subscription_requests').doc();
    await request.set({
      'userId': user.uid,
      'userName': [
        userData['fname'],
        userData['lname'],
      ].whereType<String>().where((part) => part.isNotEmpty).join(' '),
      'email': userData['email'] ?? user.email ?? '',
      'phoneNumber': userData['phone_number'] ?? '',
      'address': normalizedAddress,
      'pickupArea': normalizedPickupArea,
      'subscriptionType': subscriptionType,
      'name': name.trim(),
      'price': price.toDouble(),
      'frequency': frequency,
      'duration': _subscriptionDuration,
      'status': 'pending',
      'submittedAt': FieldValue.serverTimestamp(),
    });
    return request.id;
  }

  Future<void> approveRequest({
    required String requestId,
    required String serviceAreaId,
  }) async {
    try {
      final requestReference = _database
          .collection('subscription_requests')
          .doc(requestId);
      final requestSnapshot = await requestReference.get();
      final request = requestSnapshot.data();
      if (request == null || request['status'] != 'pending') {
        throw StateError('This subscription request is no longer pending.');
      }

      final areaSnapshot = await _database
          .collection('service_areas')
          .doc(serviceAreaId)
          .get();
      final area = areaSnapshot.data();
      if (area == null) {
        throw StateError('The selected service area no longer exists.');
      }

      final dayOfWeek = area['collectionDayOfWeek'];
      final dayOfMonth = area['collectionDayOfMonth'];
      final timeFrame = area['collectionTimeFrame'];
      if (dayOfWeek is! int ||
          dayOfWeek < 0 ||
          dayOfWeek > 6 ||
          dayOfMonth is! int ||
          dayOfMonth < 1 ||
          dayOfMonth > 28 ||
          timeFrame is! String ||
          timeFrame.trim().isEmpty) {
        throw StateError(
          'Configure a collection day and time for this service area first.',
        );
      }

      final userId = request['userId'];
      if (userId is! String || userId.isEmpty) {
        throw StateError('The request does not have a valid customer.');
      }
      final userReference = _database.collection('users').doc(userId);
      final userSnapshot = await userReference.get();
      final userData = userSnapshot.data();
      if (userData == null) {
        throw StateError('The customer account no longer exists.');
      }

      final subscriptionType = request['subscriptionType'];
      if (subscriptionType is! String || subscriptionType.isEmpty) {
        throw StateError('The request has an invalid subscription plan.');
      }
      final frequency =
          request['frequency'] as String? ??
          _legacyPlanFrequencies[subscriptionType];
      if (frequency == null || !supportedFrequencies.contains(frequency)) {
        throw StateError('The request has an invalid collection frequency.');
      }
      final now = DateTime.now();
      final scheduleId = 'subscription_$requestId';
      final schedule = SubscriptionSchedule(
        id: scheduleId,
        userId: userId,
        subscriptionType: subscriptionType,
        subscriptionName: request['name'] as String?,
        frequency: frequency,
        serviceAreaId: serviceAreaId,
        serviceAreaName: area['name'] as String? ?? 'Service area',
        timeFrame: timeFrame,
        startDate: now,
        endDate: now.add(const Duration(days: _pickupGenerationDays)),
        dayOfWeek: dayOfWeek,
        dayOfMonth: dayOfMonth,
        autoGeneratePickups: true,
        isActive: true,
        generatedCount: 0,
        createdAt: now,
      );

      final pickupDates = schedule.generatePickupDates();
      final scheduleReference = _database
          .collection('subscription_schedules')
          .doc(scheduleId);
      await scheduleReference.set({
        ...schedule.toMap(),
        'isActive': false,
        'generatedCount': pickupDates.length,
        'requestId': requestId,
      });

      for (var index = 0; index < pickupDates.length; index++) {
        final date = pickupDates[index];
        await _database.collection('pickups').doc('${scheduleId}_$index').set({
          'userId': userId,
          'scheduleId': scheduleId,
          'serviceAreaId': serviceAreaId,
          'serviceAreaName': schedule.serviceAreaName,
          'date': Timestamp.fromDate(date),
          'timeFrame': timeFrame,
          'address': userData['address'] ?? '',
          'wasteType': 'General waste',
          'quantity': 1,
          'price': 0.0,
          'notes': 'Auto-generated from an approved subscription.',
          'status': 'scheduled',
          'isAutoGenerated': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      await scheduleReference.update({'isActive': true});
      final subscriptionStartDate = Timestamp.fromDate(now);
      await userReference.update({
        'selectedSubscription': {
          'id': subscriptionType,
          'name': request['name'],
          'price': request['price'],
          'frequency': frequency,
          'duration': request['duration'],
          'subscriptionStartDate': subscriptionStartDate,
        },
        'subscriptionStartDate': subscriptionStartDate,
        'subscriptionScheduleId': scheduleId,
        'serviceAreaId': serviceAreaId,
        'serviceAreaName': schedule.serviceAreaName,
      });
      await requestReference.update({
        'status': 'approved',
        'serviceAreaId': serviceAreaId,
        'serviceAreaName': schedule.serviceAreaName,
        'scheduleId': scheduleId,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': _auth.currentUser?.uid,
      });
    } catch (error, stackTrace) {
      developer.log(
        'Error approving subscription request',
        name: 'SubscriptionService',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> rejectRequest(String requestId) async {
    try {
      final request = _database
          .collection('subscription_requests')
          .doc(requestId);
      final snapshot = await request.get();
      if (snapshot.data()?['status'] != 'pending') {
        throw StateError('This subscription request is no longer pending.');
      }
      await request.update({
        'status': 'rejected',
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': _auth.currentUser?.uid,
      });
    } catch (error, stackTrace) {
      developer.log(
        'Error rejecting subscription request',
        name: 'SubscriptionService',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
}
