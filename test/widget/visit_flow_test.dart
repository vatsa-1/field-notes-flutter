import 'package:field_notes/app/app.dart';
import 'package:field_notes/features/visits/application/sync_service.dart';
import 'package:field_notes/features/visits/application/visits_controller.dart';
import 'package:field_notes/features/visits/data/demo_visit_endpoint.dart';
import 'package:field_notes/features/visits/data/sembast_visit_repository.dart';
import 'package:field_notes/features/visits/domain/visit.dart';
import 'package:field_notes/features/visits/presentation/visits_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart';

void main() {
  testWidgets(
    'validate, save offline, and show a persisted visit on a narrow phone',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = await newDatabaseFactoryMemory().openDatabase('widget');
      final repo = SembastVisitRepository(db);
      final endpoint = DemoEndpoint(db, latency: Duration.zero)..offline = true;
      final sync = SyncService(repo, endpoint);
      final controller = VisitsController(repo, sync, simulation: endpoint)
        ..start(automaticSync: false);
      await tester.pumpWidget(
        FieldNotesApp(home: VisitsScreen(controller: controller)),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Every visit counts.'), findsOneWidget);
      await tester.tap(find.text('Log a visit'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save visit'));
      await tester.tap(find.text('Save visit'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Enter the shop name'), findsOneWidget);
      expect(find.text('Choose an outcome'), findsOneWidget);
      await tester.enterText(
        find.byType(TextFormField).first,
        '  Corner Shop  ',
      );
      await tester.ensureVisible(find.byType(DropdownButtonFormField<Outcome>));
      await tester.tap(find.byType(DropdownButtonFormField<Outcome>));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Order taken').last);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).last,
        'Return on Friday',
      );
      await tester.ensureVisible(find.text('Save visit'));
      await tester.tap(find.text('Save visit'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pumpAndSettle();
      final saved = await tester.runAsync(repo.all);
      expect(saved!.single.shop, 'Corner Shop');
      expect(saved.single.isSynced, false);
      await tester.scrollUntilVisible(
        find.text('Corner Shop'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Corner Shop'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
      await tester.runAsync(sync.close);
      await tester.runAsync(db.close);
    },
  );
}
