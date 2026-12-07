import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garbage_collection_app/data/local_db.dart';
import 'package:garbage_collection_app/screens/admin/admin_subscription_plans_tab.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('admin creates a priced subscription plan', (tester) async {
    SharedPreferences.setMockInitialValues({});
    sqfliteFfiInit();
    final database = LocalDatabase.instance;
    database.configureForTesting(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
    await database.init();

    await tester.pumpWidget(
      const MaterialApp(home: AdminSubscriptionPlansTab()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add plan'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Family Plan');
    await tester.enterText(find.byType(TextFormField).at(1), '325.50');
    await tester.tap(find.text('Every week'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Once per month').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final plans = await database.collection('subscription_plans').get();
    expect(plans.docs, hasLength(1));
    expect(plans.docs.single.get('name'), 'Family Plan');
    expect(plans.docs.single.get('price'), 325.5);
    expect(plans.docs.single.get('frequency'), 'monthly');
    expect(plans.docs.single.get('isActive'), isTrue);
    expect(find.text('Family Plan'), findsOneWidget);
    expect(find.textContaining('ZMW 325.5'), findsOneWidget);
  });
}
