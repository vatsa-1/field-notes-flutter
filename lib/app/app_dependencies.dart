import 'package:sembast/sembast.dart';
import '../features/visits/application/sync_service.dart';
import '../features/visits/application/visits_controller.dart';
import '../features/visits/data/demo_visit_endpoint.dart';
import '../features/visits/data/sembast_visit_repository.dart';
import '../features/visits/data/visit_database.dart';

/// Composition root and sole owner of the database / worker lifetime.
class AppDependencies {
  AppDependencies._(this.database, this.controller, this.sync);
  final Database database;
  final VisitsController controller;
  final SyncService sync;

  static Future<AppDependencies> open() async {
    final database = await openVisitDatabase();
    final repository = SembastVisitRepository(database);
    final endpoint = DemoEndpoint(database);
    final sync = SyncService(repository, endpoint);
    final controller = VisitsController(repository, sync, simulation: endpoint)
      ..start();
    return AppDependencies._(database, controller, sync);
  }

  Future<void> close() async {
    controller.dispose();
    await sync.close();
    await database.close();
  }
}
