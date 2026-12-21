import 'package:field_notes/features/visits/application/sync_service.dart';
import 'package:field_notes/features/visits/application/visits_controller.dart';
import 'package:field_notes/features/visits/domain/visit.dart';
import 'package:field_notes/features/visits/domain/visit_query.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  late FakeVisitRepository repository;
  late FakeEndpoint endpoint;
  late SyncService sync;
  late VisitsController controller;
  final now = DateTime(2026, 12, 21);
  setUp(() {
    repository = FakeVisitRepository();
    endpoint = FakeEndpoint();
    sync = SyncService(repository, endpoint);
    controller = VisitsController(repository, sync, clock: () => now);
  });
  tearDown(() async {
    controller.dispose();
    await sync.close();
    await repository.close();
  });

  test('load errors can be retried without resetting records', () async {
    repository.failRead = true;
    controller.start(automaticSync: false);
    await Future<void>.delayed(Duration.zero);
    expect(controller.loadError, isNotNull);
    repository.failRead = false;
    await repository.add(Visit.create('Recovered', Outcome.followUp, '', now));
    await controller.reload();
    await Future<void>.delayed(Duration.zero);
    expect(controller.loadError, isNull);
    expect(controller.visits.single.shop, 'Recovered');
  });

  test(
    'save is awaited before sync; failed storage cannot upload a visit',
    () async {
      controller.start(automaticSync: false);
      repository.failSave = true;
      await expectLater(
        controller.createVisit('Shop', Outcome.noOrder, ''),
        throwsStateError,
      );
      expect(endpoint.calls, 0);
      expect(repository.records, isEmpty);
    },
  );

  test(
    'controller combines filters and clears them without changing scope',
    () async {
      await repository.add(
        Visit.create(
          'Old shop',
          Outcome.shopClosed,
          '',
          now.subtract(const Duration(days: 1)),
        ),
      );
      await repository.add(
        Visit.create('New shop', Outcome.orderTaken, 'Friday', now),
      );
      controller.start(automaticSync: false);
      await Future<void>.delayed(Duration.zero);
      expect(controller.today, hasLength(1));
      controller.setScope(VisitScope.history);
      controller.setSearch('old');
      controller.setOutcome(Outcome.shopClosed);
      expect(controller.visible.single.shop, 'Old shop');
      expect(controller.report(), isNot(contains('New shop')));
      controller.clearFilters();
      expect(controller.scope, VisitScope.history);
      expect(controller.visible, hasLength(2));
      expect(() => controller.visits.clear(), throwsUnsupportedError);
    },
  );
}
