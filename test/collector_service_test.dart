import 'package:flutter_test/flutter_test.dart';
import 'package:garbage_collection_app/services/collector_service.dart';

void main() {
  group('collector pickup status transitions', () {
    test('allows advancing an assigned pickup', () {
      expect(
        CollectorService.isCollectorPickupTransitionAllowed(
          'scheduled',
          'in_progress',
        ),
        isTrue,
      );
      expect(
        CollectorService.isCollectorPickupTransitionAllowed(
          'in_progress',
          'completed',
        ),
        isTrue,
      );
      expect(
        CollectorService.isCollectorPickupTransitionAllowed(
          'scheduled',
          'missed',
        ),
        isTrue,
      );
    });

    test('rejects backward and terminal-state changes', () {
      expect(
        CollectorService.isCollectorPickupTransitionAllowed(
          'in_progress',
          'scheduled',
        ),
        isFalse,
      );
      expect(
        CollectorService.isCollectorPickupTransitionAllowed(
          'completed',
          'scheduled',
        ),
        isFalse,
      );
      expect(
        CollectorService.isCollectorPickupTransitionAllowed(
          'scheduled',
          'cancelled',
        ),
        isFalse,
      );
    });
  });
}
