import 'package:sembast/sembast.dart';
import '../domain/visit.dart';
import '../domain/visit_repository.dart';
import 'visit_codec.dart';

class SembastVisitRepository implements VisitRepository {
  SembastVisitRepository(this.database);
  final Database database;
  final store = stringMapStoreFactory.store('visits');

  @override
  Future<void> add(Visit visit) async {
    // The visit itself is the outbox entry: there is no second write to lose.
    await store.record(visit.id).add(database, VisitCodec.encode(visit));
  }

  @override
  Stream<List<Visit>> watch() => store
      .query(finder: Finder(sortOrders: [SortOrder('createdAt', false)]))
      .onSnapshots(database)
      .map((rows) => rows.map((r) => VisitCodec.decode(r.value)).toList());

  @override
  Future<List<Visit>> all() async => (await store.find(
    database,
    finder: Finder(sortOrders: [SortOrder('createdAt')]),
  )).map((r) => VisitCodec.decode(r.value)).toList();

  @override
  Future<void> markSynced(String id, DateTime now) async {
    await store.record(id).update(database, {
      'syncedAt': now.toUtc().toIso8601String(),
      'nextAttemptAt': null,
      'error': null,
    });
  }

  @override
  Future<void> markFailed(Visit visit, DateTime retryAt, String error) async {
    await store.record(visit.id).update(database, {
      'attempts': visit.attempts + 1,
      'nextAttemptAt': retryAt.toUtc().toIso8601String(),
      'error': error,
    });
  }
}
