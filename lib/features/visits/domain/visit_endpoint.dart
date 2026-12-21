import 'visit.dart';

/// Implementations must deduplicate accepted requests by [Visit.id].
abstract interface class VisitEndpoint {
  Future<void> send(Visit visit);
}

/// Optional controls for a demonstration endpoint, never a connectivity claim.
abstract interface class SyncSimulationControls {
  bool get offline;
  set offline(bool value);
  bool get failNext;
  set failNext(bool value);
}

class SyncFailure implements Exception {
  const SyncFailure(this.message);
  final String message;
}
