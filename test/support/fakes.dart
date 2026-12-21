import 'dart:async';

import 'package:field_notes/features/visits/data/visit_codec.dart';
import 'package:field_notes/features/visits/domain/visit.dart';
import 'package:field_notes/features/visits/domain/visit_endpoint.dart';
import 'package:field_notes/features/visits/domain/visit_repository.dart';

class FakeVisitRepository implements VisitRepository {
  final changes = StreamController<List<Visit>>.broadcast(sync: true);
  final records = <String, Visit>{};
  bool failRead = false;
  bool failSave = false;
  bool failStatus = false;
  int saveCalls = 0;
  Completer<void>? saveGate;

  @override
  Future<void> add(Visit visit) async {
    saveCalls++;
    await saveGate?.future;
    if (failSave) throw StateError('Storage full');
    records[visit.id] = visit;
    changes.add(records.values.toList());
  }

  @override
  Future<List<Visit>> all() async {
    if (failRead) throw StateError('Read failure');
    return records.values.toList();
  }

  @override
  Stream<List<Visit>> watch() async* {
    if (failRead) throw StateError('Read failure');
    yield records.values.toList();
    yield* changes.stream;
  }

  @override
  Future<void> markSynced(String id, DateTime now) async {
    if (failStatus) throw StateError('Write failure');
    records[id] = VisitCodec.decode({
      ...VisitCodec.encode(records[id]!),
      'syncedAt': now.toUtc().toIso8601String(),
      'error': null,
      'nextAttemptAt': null,
    });
    changes.add(records.values.toList());
  }

  @override
  Future<void> markFailed(Visit visit, DateTime retryAt, String error) async {
    if (failStatus) throw StateError('Write failure');
    records[visit.id] = VisitCodec.decode({
      ...VisitCodec.encode(visit),
      'attempts': visit.attempts + 1,
      'nextAttemptAt': retryAt.toUtc().toIso8601String(),
      'error': error,
    });
    changes.add(records.values.toList());
  }

  Future<void> close() => changes.close();
}

class FakeEndpoint implements VisitEndpoint {
  int calls = 0;
  bool fail = false;
  Completer<void>? gate;
  final started = Completer<void>();
  final receivedIds = <String>{};
  @override
  Future<void> send(Visit visit) async {
    calls++;
    if (!started.isCompleted) started.complete();
    await gate?.future;
    if (fail) throw const SyncFailure('Simulated failure');
    receivedIds.add(visit.id);
  }
}
