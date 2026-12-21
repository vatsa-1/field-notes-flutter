import 'dart:io';
import 'package:field_notes/app/app.dart';
import 'package:field_notes/features/visits/application/sync_service.dart';
import 'package:field_notes/features/visits/application/visits_controller.dart';
import 'package:field_notes/features/visits/data/demo_visit_endpoint.dart';
import 'package:field_notes/features/visits/data/sembast_visit_repository.dart';
import 'package:field_notes/features/visits/domain/visit.dart';
import 'package:field_notes/features/visits/presentation/visits_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sembast/sembast_io.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('native offline save survives database reopen and then syncs', (
    tester,
  ) async {
    final support = await getApplicationSupportDirectory();
    final testRoot = await Directory(
      p.join(support.path, 'integration_checks'),
    ).create(recursive: true);
    final directory = await testRoot.createTemp('visit_');
    final path = p.join(directory.path, 'visits.db');
    var database = await databaseFactoryIo.openDatabase(path);
    var repository = SembastVisitRepository(database);
    var endpoint = DemoEndpoint(database, latency: Duration.zero)
      ..offline = true;
    var sync = SyncService(repository, endpoint);
    var controller = VisitsController(repository, sync, simulation: endpoint)
      ..start(automaticSync: false);
    try {
      await tester.pumpWidget(
        FieldNotesApp(home: VisitsScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log a visit'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('shop-field')),
        'Integration Market',
      );
      await tester.tap(find.byType(DropdownButtonFormField<Outcome>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Order taken').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('note-field')),
        'Saved without a connection',
      );
      await tester.ensureVisible(find.text('Save visit'));
      await tester.tap(find.text('Save visit'));
      await tester.pumpAndSettle();
      await sync.sync();
      final before = (await repository.all()).single;
      expect(before.isSynced, false);

      // Recreate both the storage connection and application state, rather than
      // reusing an in-memory repository. This does not simulate an OS kill.
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
      await sync.close();
      await database.close();
      database = await databaseFactoryIo.openDatabase(path);
      repository = SembastVisitRepository(database);
      endpoint = DemoEndpoint(database, latency: Duration.zero);
      sync = SyncService(repository, endpoint);
      controller = VisitsController(repository, sync, simulation: endpoint)
        ..start(automaticSync: false);
      await tester.pumpWidget(
        FieldNotesApp(home: VisitsScreen(controller: controller)),
      );
      await tester.pumpAndSettle();
      expect((await repository.all()).single.id, before.id);
      expect(
        (await repository.all()).single.note,
        'Saved without a connection',
      );
      await controller.retry();
      await tester.pumpAndSettle();
      expect((await repository.all()).single.isSynced, true);
      await tester.scrollUntilVisible(
        find.text('Integration Market'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Integration Market'), findsOneWidget);
      expect(find.text('Synced'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
      await sync.close();
      await database.close();
      await directory.delete(recursive: true);
    }
  });
}
