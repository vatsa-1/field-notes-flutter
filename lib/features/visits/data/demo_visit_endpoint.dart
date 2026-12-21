import 'package:sembast/sembast.dart';
import '../domain/visit.dart';
import '../domain/visit_endpoint.dart';
import 'visit_codec.dart';

/// Local server stand-in, intentionally separate from the client outbox store.
/// A receipt keyed by visit ID makes replay after a lost acknowledgement safe.
class DemoEndpoint implements VisitEndpoint, SyncSimulationControls {
  DemoEndpoint(
    this.database, {
    this.latency = const Duration(milliseconds: 800),
  });
  final Database database;
  final Duration latency;
  final receipts = stringMapStoreFactory.store('demo_server_receipts');
  @override
  bool offline = false;
  @override
  bool failNext = false;

  @override
  Future<void> send(Visit visit) async {
    await Future<void>.delayed(latency);
    if (offline) throw const SyncFailure('Demo connection is offline');
    if (failNext) {
      failNext = false;
      throw const SyncFailure('Demo server unavailable');
    }
    await receipts.record(visit.id).put(database, VisitCodec.encode(visit));
  }
}
