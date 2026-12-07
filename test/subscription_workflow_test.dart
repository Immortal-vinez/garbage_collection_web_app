import 'package:flutter_test/flutter_test.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/models/subscription_schedule_model.dart';
import 'package:garbage_collection_app/services/account_service.dart';
import 'package:garbage_collection_app/services/schedule_service.dart';
import 'package:garbage_collection_app/services/subscription_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  test('monthly collection dates follow the service area day', () {
    final schedule = SubscriptionSchedule(
      id: 'monthly',
      userId: 'customer',
      subscriptionType: 'monthly',
      startDate: DateTime(2026, 1, 16),
      endDate: DateTime(2026, 4, 1),
      dayOfMonth: 15,
      autoGeneratePickups: true,
      isActive: true,
      generatedCount: 0,
      createdAt: DateTime(2026, 1, 16),
    );

    expect(schedule.generatePickupDates(), [
      DateTime(2026, 2, 15),
      DateTime(2026, 3, 15),
    ]);
  });

  test(
    'subscription requests need approval and use the assigned area schedule',
    () async {
      SharedPreferences.setMockInitialValues({});
      sqfliteFfiInit();

      final database = LocalDatabase.instance;
      database.configureForTesting(
        factory: databaseFactoryFfiNoIsolate,
        path: inMemoryDatabasePath,
      );
      await database.init();

      final auth = LocalAuth.instance;
      await auth.register(
        email: 'admin@example.com',
        password: 'password',
        profile: {'fname': 'Admin'},
      );
      await auth.signOut();
      await database.collection('service_areas').doc('east').set({
        'name': 'East Area',
        'collectionDayOfWeek': 0,
        'collectionDayOfMonth': 15,
        'collectionTimeFrame': '10:00 - 12:00',
      });
      await database.collection('service_areas').doc('west').set({
        'name': 'West Area',
        'collectionDayOfWeek': 3,
        'collectionDayOfMonth': 20,
        'collectionTimeFrame': '14:00 - 16:00',
      });
      await database.collection('service_areas').doc('unconfigured').set({
        'name': 'Unconfigured Area',
      });
      await database.collection('subscription_plans').doc('weekly-plan').set({
        'name': 'Weekly Collection',
        'price': 175.0,
        'frequency': 'weekly',
        'isActive': true,
      });
      await database.collection('subscription_plans').doc('monthly-plan').set({
        'name': 'Monthly Collection',
        'price': 425.0,
        'frequency': 'monthly',
        'isActive': true,
      });

      await AccountService().signUp(
        firstName: 'Jane',
        lastName: 'Doe',
        email: 'customer@example.com',
        password: 'password',
        phone: '123',
        address: '21 Main Street',
        pickupArea: 'West End',
      );
      final user = auth.currentUser!;
      final registrationProfile = await database
          .collection('users')
          .doc(user.uid)
          .get();
      expect(registrationProfile.get('address'), '21 Main Street');
      expect(registrationProfile.get('pickupArea'), 'West End');
      expect(registrationProfile.get('serviceAreaId'), isNull);

      final subscriptions = SubscriptionService();
      final requestId = await subscriptions.requestSubscription(
        subscriptionType: 'weekly-plan',
        address: '21 Main Street',
        pickupArea: 'West End',
      );
      final pendingRequest = await database
          .collection('subscription_requests')
          .doc(requestId)
          .get();
      expect(pendingRequest.get('status'), 'pending');
      expect(pendingRequest.get('pickupArea'), 'West End');
      expect(pendingRequest.get('name'), 'Weekly Collection');
      expect(pendingRequest.get('price'), 175.0);
      expect(pendingRequest.get('frequency'), 'weekly');
      expect(
        (await database
                .collection('subscription_schedules')
                .where('userId', isEqualTo: user.uid)
                .get())
            .docs,
        isEmpty,
      );
      expect(
        (await database
                .collection('pickups')
                .where('userId', isEqualTo: user.uid)
                .get())
            .docs,
        isEmpty,
      );
      await expectLater(
        subscriptions.requestSubscription(
          subscriptionType: 'monthly-plan',
          address: '21 Main Street',
          pickupArea: 'West End',
        ),
        throwsA(isA<StateError>()),
      );

      await auth.signOut();
      await auth.signIn('admin@example.com', 'password');
      await expectLater(
        subscriptions.approveRequest(
          requestId: requestId,
          serviceAreaId: 'unconfigured',
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        (await database
                .collection('subscription_requests')
                .doc(requestId)
                .get())
            .get('status'),
        'pending',
      );
      expect(
        (await database.collection('subscription_schedules').get()).docs,
        isEmpty,
      );

      await auth.signOut();
      await auth.signIn('customer@example.com', 'password');
      await database.collection('users').doc(user.uid).update({
        'address': '22 Updated Main Street',
      });
      await auth.signOut();
      await auth.signIn('admin@example.com', 'password');
      await subscriptions.approveRequest(
        requestId: requestId,
        serviceAreaId: 'east',
      );

      final approvedRequest = await database
          .collection('subscription_requests')
          .doc(requestId)
          .get();
      expect(approvedRequest.get('status'), 'approved');
      expect(approvedRequest.get('serviceAreaId'), 'east');
      expect(approvedRequest.get('pickupArea'), 'West End');

      final scheduleId = approvedRequest.get('scheduleId') as String;
      final schedule = await database
          .collection('subscription_schedules')
          .doc(scheduleId)
          .get();
      expect(schedule.get('serviceAreaName'), 'East Area');
      expect(schedule.get('subscriptionName'), 'Weekly Collection');
      expect(schedule.get('frequency'), 'weekly');
      expect(schedule.get('timeFrame'), '10:00 - 12:00');
      expect(schedule.get('isActive'), isTrue);

      final pickups = await database
          .collection('pickups')
          .where('scheduleId', isEqualTo: scheduleId)
          .get();
      expect(pickups.docs, isNotEmpty);
      expect(
        pickups.docs.every(
          (pickup) =>
              (pickup.get('date') as Timestamp).toDate().weekday ==
                  DateTime.sunday &&
              pickup.get('timeFrame') == '10:00 - 12:00' &&
              pickup.get('address') == '22 Updated Main Street',
        ),
        isTrue,
      );
      final userProfile = await database
          .collection('users')
          .doc(user.uid)
          .get();
      expect(userProfile.get('serviceAreaId'), 'east');
      expect(
        (userProfile.get('selectedSubscription')
            as Map<String, dynamic>)['name'],
        'Weekly Collection',
      );
      await expectLater(
        subscriptions.approveRequest(
          requestId: requestId,
          serviceAreaId: 'west',
        ),
        throwsA(isA<StateError>()),
      );

      await ScheduleService().pauseSchedule(scheduleId);
      await auth.signOut();
      await auth.signIn('customer@example.com', 'password');
      final rejectedRequestId = await subscriptions.requestSubscription(
        subscriptionType: 'monthly-plan',
        address: '22 Updated Main Street',
        pickupArea: 'West End',
      );
      await auth.signOut();
      await auth.signIn('admin@example.com', 'password');
      await subscriptions.rejectRequest(rejectedRequestId);
      final rejectedRequest = await database
          .collection('subscription_requests')
          .doc(rejectedRequestId)
          .get();
      expect(rejectedRequest.get('status'), 'rejected');
      expect(
        (await database
                .collection('subscription_schedules')
                .where('requestId', isEqualTo: rejectedRequestId)
                .get())
            .docs,
        isEmpty,
      );
    },
  );
}
