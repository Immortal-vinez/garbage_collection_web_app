import 'dart:developer' as developer;
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:garbage_collection_app/models/subscription_schedule_model.dart';

class ScheduleService {
  final LocalDatabase _firestore = LocalDatabase.instance;
  final LocalAuth _auth = LocalAuth.instance;

  Stream<SubscriptionSchedule?> getUserSchedule() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(null);

    return _firestore
        .collection('subscription_schedules')
        .where('userId', isEqualTo: user.uid)
        .where('isActive', isEqualTo: true)
        .limit(1)
        .snapshots()
        .map((snapshot) {
          if (snapshot.docs.isEmpty) return null;
          return SubscriptionSchedule.fromFirestore(
            snapshot.docs.first.data(),
            snapshot.docs.first.id,
          );
        });
  }

  Stream<List<SubscriptionSchedule>> getAllSchedules() {
    return _firestore
        .collection('subscription_schedules')
        .where('isActive', isEqualTo: true)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs
              .map(
                (doc) => SubscriptionSchedule.fromFirestore(doc.data(), doc.id),
              )
              .toList();
        });
  }

  Stream<List<Map<String, dynamic>>> getScheduledPickups(String scheduleId) {
    return _firestore
        .collection('pickups')
        .where('scheduleId', isEqualTo: scheduleId)
        .orderBy('date', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return data;
          }).toList();
        });
  }

  Future<void> pauseSchedule(String scheduleId) async {
    try {
      await _firestore
          .collection('subscription_schedules')
          .doc(scheduleId)
          .update({'isActive': false});
    } catch (error, stackTrace) {
      developer.log(
        'Error pausing schedule',
        name: 'ScheduleService',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> resumeSchedule(String scheduleId) async {
    try {
      await _firestore
          .collection('subscription_schedules')
          .doc(scheduleId)
          .update({'isActive': true});
    } catch (error, stackTrace) {
      developer.log(
        'Error resuming schedule',
        name: 'ScheduleService',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }

  Future<void> cancelSchedule(String scheduleId) async {
    try {
      await _firestore
          .collection('subscription_schedules')
          .doc(scheduleId)
          .delete();
    } catch (error, stackTrace) {
      developer.log(
        'Error canceling schedule',
        name: 'ScheduleService',
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }
  }
}
