import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garbage_collection_app/services/pick_up_service.dart';
import 'package:garbage_collection_app/widgets/pick_up_widgets/components/pickup_schedule_dialog.dart';

void main() {
  testWidgets('pickup request dialog scrolls on a small screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => PickUpScheduleDialog(
                    pickupService: PickUpService(),
                    onSuccess: () {},
                  ),
                ),
                child: const Text('Open pickup form'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open pickup form'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Confirm Pickup'), findsOneWidget);

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
