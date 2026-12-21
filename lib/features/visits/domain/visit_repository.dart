import 'visit.dart';

/// Storage contract used by application logic; no database or UI dependencies.
abstract interface class VisitRepository {
  Future<void> add(Visit visit);
  Stream<List<Visit>> watch();
  Future<List<Visit>> all();
  Future<void> markSynced(String id, DateTime now);
  Future<void> markFailed(Visit visit, DateTime retryAt, String error);
}
