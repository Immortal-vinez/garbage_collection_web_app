import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garbage_collection_app/data/local_auth.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/providers/local_profile_provider.dart';
import 'package:garbage_collection_app/screens/admin/admin_users_tab.dart';
import 'package:garbage_collection_app/services/pick_up_service.dart';
import 'package:garbage_collection_app/services/waste_issue_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('registration, profiles and collector roles persist per user', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'local_db_v1': jsonEncode({
        'pickups': {
          'legacy-pickup': {
            'userId': 'legacy-user',
            'status': 'scheduled',
            'date': {'__ts': 1735689600000},
          },
        },
      }),
    });
    final auth = LocalAuth.instance;
    final db = LocalDatabase.instance;
    sqfliteFfiInit();
    db.configureForTesting(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    await db.init();

    expect(
      (await db.collection('pickups').doc('legacy-pickup').get()).get('status'),
      'scheduled',
    );
    expect(
      (await db.collection('pickups').doc('legacy-pickup').get())
          .get('date')
          .toDate(),
      DateTime.fromMillisecondsSinceEpoch(1735689600000),
    );

    final admin = await auth.register(
      email: 'admin@example.com',
      password: 'password',
      profile: {'fname': 'Admin'},
    );
    await auth.signOut();
    final user = await auth.register(
      email: 'USER@example.com',
      password: 'password',
      profile: {'fname': 'Jane', 'lname': 'Doe', 'phone_number': '123'},
    );

    await PickUpService().schedulePickup(
      date: DateTime(2026, 12, 10),
      timeFrame: 'morning',
      address: 'Main Street',
      wasteType: 'plastic',
      quantity: 1,
      price: 0,
    );
    await WasteIssueService().reportIssue(
      type: 'overflowing_bin',
      title: 'Overflowing bin',
      description: 'The bin is full.',
      location: {'address': 'Main Street'},
      photoUrls: const [],
    );
    expect(
      (await db
              .collection('pickups')
              .where('userId', isEqualTo: user.uid)
              .get())
          .docs
          .single
          .get('status'),
      'scheduled',
    );
    expect(
      (await db
              .collection('waste_issues')
              .where('userId', isEqualTo: user.uid)
              .get())
          .docs
          .single
          .get('title'),
      'Overflowing bin',
    );

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('local_auth_uid'), user.uid);
    expect(prefs.containsKey('local_db_v1'), isFalse);
    expect(
      (await db.collection('users').doc(user.uid).get()).get('fname'),
      'Jane',
    );

    final profile = LocalProfileProvider(profileId: user.uid);
    await profile.load();
    expect(profile.firstName, 'Jane');
    expect(profile.phoneNumber, '123');
    await profile.save(
      firstName: 'Janet',
      lastName: 'Doe',
      phoneNumber: '456',
      address: 'Main Street',
    );
    final reloaded = LocalProfileProvider(profileId: user.uid);
    await reloaded.load();
    expect(reloaded.firstName, 'Janet');
    expect(reloaded.address, 'Main Street');
    expect(
      (await db.collection('users').doc(user.uid).get()).get('fname'),
      'Janet',
    );
    final adminProfile = LocalProfileProvider(profileId: admin.uid);
    await adminProfile.load();
    expect(adminProfile.firstName, 'Admin');
    await prefs.setString('profile_${admin.uid}_first_name', 'Updated Admin');
    await adminProfile.load();
    expect(adminProfile.firstName, 'Updated Admin');
    expect(prefs.containsKey('profile_${admin.uid}_first_name'), isFalse);
    expect(
      (await db.collection('users').doc(admin.uid).get()).get('fname'),
      'Updated Admin',
    );

    await auth.signOut();
    await auth.signIn('admin@example.com', 'password');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AdminUsersTab(firestore: db)),
      ),
    );
    await tester.pumpAndSettle();
    final userCard = find.ancestor(
      of: find.text('Janet Doe'),
      matching: find.byType(Card),
    );
    await tester.tap(
      find.descendant(of: userCard, matching: find.byTooltip('User actions')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Make collector'));
    await tester.pumpAndSettle();
    expect(
      (await db.collection('users').doc(user.uid).get()).get('role'),
      'collector',
    );
    final collectors = await db
        .collection('users')
        .where('role', isEqualTo: 'collector')
        .get();
    expect(collectors.docs.single.id, user.uid);
    expect(
      (await db.collection('users').doc(user.uid).get()).get('role'),
      'collector',
    );
    await tester.tap(
      find.descendant(of: userCard, matching: find.byTooltip('User actions')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Make customer'));
    await tester.pumpAndSettle();
    expect(
      (await db.collection('users').doc(user.uid).get()).get('role'),
      'customer',
    );

    await auth.signOut();
    await auth.signIn('user@example.com', 'password');
    expect(auth.currentUser?.uid, user.uid);
    profile.dispose();
    reloaded.dispose();
    adminProfile.dispose();
  });
}
