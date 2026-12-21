import 'dart:async';

import 'package:field_notes/features/visits/application/sync_service.dart';
import 'package:field_notes/features/visits/domain/visit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  late FakeVisitRepository repository;
  late FakeEndpoint endpoint;
  late SyncService sync;
  final now = DateTime(2026, 12, 21);
  setUp(() {
    repository = FakeVisitRepository();
    endpoint = FakeEndpoint();
    sync = SyncService(
      repository,
      endpoint,
      clock: () => now,
      requestTimeout: const Duration(milliseconds: 20),
    );
  });
  tearDown(() async {
    await sync.close();
    await repository.close();
  });
  Future<Visit> seed() async {
    final visit = Visit.create('Market', Outcome.orderTaken, '', now);
    await repository.add(visit);
    return visit;
  }

  test('read failure is visible and never deletes a record', () async {
    await seed();
    repository.failRead = true;
    await sync.sync();
    expect(sync.storageError, isNotNull);
    expect(repository.records, hasLength(1));
    repository.failRead = false;
    await sync.sync();
    expect(sync.storageError, isNull);
    expect(repository.records.values.single.isSynced, true);
  });

  test(
    'acknowledgement write failure leaves replayable pending data',
    () async {
      final visit = await seed();
      repository.failStatus = true;
      await sync.sync();
      expect(sync.storageError, isNotNull);
      expect(repository.records[visit.id]!.isSynced, false);
      repository.failStatus = false;
      await sync.sync();
      expect(endpoint.calls, 2);
      expect(endpoint.receivedIds, {visit.id});
      expect(repository.records[visit.id]!.isSynced, true);
    },
  );

  test('request timeout persists a retry and releases the worker', () async {
    await seed();
    endpoint.gate = Completer<void>();
    await sync.sync();
    final visit = repository.records.values.single;
    expect(visit.isSynced, false);
    expect(visit.attempts, 1);
    expect(sync.isRunning, false);
    expect(visit.error, contains('timed out'));
    endpoint.gate!.complete();
    await sync.sync(force: true);
    expect(repository.records.values.single.isSynced, true);
  });

  test(
    'manual retry during a failed request is queued after that request',
    () async {
      await seed();
      endpoint.fail = true;
      endpoint.gate = Completer<void>();
      final first = sync.sync();
      await endpoint.started.future;
      final retry = sync.sync(force: true);
      endpoint.gate!.complete();
      await Future.wait([first, retry]);
      expect(endpoint.calls, 2);
      expect(repository.records.values.single.attempts, 2);
    },
  );

  test(
    'close waits for an in-flight acknowledgement before database teardown',
    () async {
      await seed();
      endpoint.gate = Completer<void>();
      final work = sync.sync();
      await endpoint.started.future;
      var finished = false;
      // Use dispose in tearDown only for the replacement, to avoid double-close.
      final old = sync;
      final closing = old.close().then((_) => finished = true);
      await Future<void>.delayed(Duration.zero);
      expect(finished, false);
      endpoint.gate!.complete();
      await work;
      await closing;
      expect(repository.records.values.single.isSynced, true);
      sync = SyncService(repository, endpoint);
    },
  );
}
