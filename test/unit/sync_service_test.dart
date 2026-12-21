import 'dart:async';
import 'dart:io';

import 'package:field_notes/features/visits/application/sync_service.dart';
import 'package:field_notes/features/visits/data/demo_visit_endpoint.dart';
import 'package:field_notes/features/visits/data/sembast_visit_repository.dart';
import 'package:field_notes/features/visits/domain/visit.dart';
import 'package:field_notes/features/visits/domain/visit_endpoint.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_io.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  late Database db;
  late SembastVisitRepository repo;
  late DemoEndpoint endpoint;
  late SyncService sync;
  late DateTime now;
  setUp(() async {
    db = await newDatabaseFactoryMemory().openDatabase('test');
    repo = SembastVisitRepository(db);
    endpoint = DemoEndpoint(db, latency: Duration.zero);
    now = DateTime(2026, 12, 21, 10);
    sync = SyncService(repo, endpoint, clock: () => now);
  });
  tearDown(() async {
    sync.dispose();
    await db.close();
  });
  Visit visit([String shop = 'Corner Shop']) =>
      Visit.create(shop, Outcome.orderTaken, 'Two cartons', now);

  test(
    'failed visits remain local, back off, then sync successfully',
    () async {
      final item = visit();
      await repo.add(item);
      endpoint.offline = true;
      await sync.sync();
      var saved = (await repo.all()).single;
      expect(saved.isSynced, false);
      expect(saved.attempts, 1);
      expect(saved.nextAttemptAt, now.add(const Duration(seconds: 5)));
      await sync.sync();
      expect((await repo.all()).single.attempts, 1);
      now = now.add(const Duration(seconds: 5));
      await sync.sync();
      saved = (await repo.all()).single;
      expect(saved.attempts, 2);
      expect(saved.nextAttemptAt, now.add(const Duration(seconds: 10)));
      endpoint.offline = false;
      now = now.add(const Duration(seconds: 10));
      await sync.sync();
      saved = (await repo.all()).single;
      expect(saved.isSynced, true);
      expect(saved.error, isNull);
      expect(saved.nextAttemptAt, isNull);
      expect(saved.note, 'Two cartons');
    },
  );

  test(
    'manual retry bypasses backoff and successful visits are not resent',
    () async {
      await repo.add(visit());
      endpoint.failNext = true;
      await sync.sync();
      await sync.sync(force: true);
      expect((await repo.all()).single.isSynced, true);
      endpoint.failNext = true;
      await sync.sync(force: true);
      expect(endpoint.failNext, true);
      expect(await endpoint.receipts.count(db), 1);
    },
  );

  test('concurrent triggers share a single upload', () async {
    final gate = _GatedEndpoint();
    final worker = SyncService(repo, gate);
    await repo.add(visit());
    final first = worker.sync();
    final second = worker.sync(force: true);
    expect(identical(first, second), true);
    await gate.started.future;
    expect(gate.calls, 1);
    gate.release.complete();
    await Future.wait([first, second]);
    expect((await repo.all()).single.isSynced, true);
    worker.dispose();
  });

  test('server receipt is idempotent after lost acknowledgement', () async {
    final item = visit();
    await repo.add(item);
    await endpoint.send(
      item,
    ); // Server accepted, app stopped before markSynced.
    await sync.sync();
    expect(await endpoint.receipts.count(db), 1);
    expect((await repo.all()).single.isSynced, true);
  });

  test(
    'old pending visits sync too; one failure does not block the queue',
    () async {
      final old = Visit.create(
        'Yesterday',
        Outcome.shopClosed,
        '',
        now.subtract(const Duration(days: 1)),
      );
      await repo.add(old);
      await repo.add(visit());
      endpoint.failNext = true;
      await sync.sync();
      final saved = await repo.all();
      expect(saved.first.isSynced, false);
      expect(saved.last.isSynced, true);
      await sync.sync(force: true);
      expect((await repo.all()).every((v) => v.isSynced), true);
    },
  );

  test(
    'visits and retry metadata survive closing and reopening disk database',
    () async {
      final dir = await Directory.systemTemp.createTemp('field_notes_test_');
      try {
        final path = '${dir.path}/visits.db';
        var disk = await databaseFactoryIo.openDatabase(path);
        var diskRepo = SembastVisitRepository(disk);
        final item = visit();
        await diskRepo.add(item);
        await diskRepo.markFailed(
          item,
          now.add(const Duration(seconds: 5)),
          'Offline',
        );
        await disk.close();
        disk = await databaseFactoryIo.openDatabase(path);
        diskRepo = SembastVisitRepository(disk);
        final restored = (await diskRepo.all()).single;
        expect(restored.id, item.id);
        expect(restored.note, item.note);
        expect(restored.attempts, 1);
        expect(restored.nextAttemptAt, now.add(const Duration(seconds: 5)));
        final worker = SyncService(
          diskRepo,
          DemoEndpoint(disk, latency: Duration.zero),
        );
        await worker.sync(force: true);
        worker.dispose();
        await disk.close();
        disk = await databaseFactoryIo.openDatabase(path);
        expect(
          (await SembastVisitRepository(disk).all()).single.isSynced,
          true,
        );
        await disk.close();
      } finally {
        await dir.delete(recursive: true);
      }
    },
  );

  test('today filtering respects local calendar boundaries', () {
    expect(
      isSameDay(DateTime(2026, 12, 21), DateTime(2026, 12, 21, 23, 59)),
      true,
    );
    expect(
      isSameDay(DateTime(2026, 12, 21), DateTime(2026, 12, 20, 23, 59)),
      false,
    );
  });
}

class _GatedEndpoint implements VisitEndpoint {
  final started = Completer<void>();
  final release = Completer<void>();
  int calls = 0;
  @override
  Future<void> send(Visit visit) async {
    calls++;
    started.complete();
    await release.future;
  }
}
