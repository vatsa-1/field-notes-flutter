import 'dart:async';
import 'package:field_notes/app/app.dart';
import 'package:field_notes/features/visits/application/sync_service.dart';
import 'package:field_notes/features/visits/application/visits_controller.dart';
import 'package:field_notes/features/visits/domain/visit.dart';
import 'package:field_notes/features/visits/presentation/visit_form_screen.dart';
import 'package:field_notes/features/visits/presentation/visits_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/fakes.dart';

Future<void> fillForm(WidgetTester tester) async {
  await tester.enterText(find.byKey(const Key('shop-field')), 'Corner Store');
  await tester.ensureVisible(find.byType(DropdownButtonFormField<Outcome>));
  await tester.tap(find.byType(DropdownButtonFormField<Outcome>));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Order taken').last);
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('note-field')), 'Return Friday');
  await tester.ensureVisible(find.text('Save visit'));
}

void main() {
  testWidgets('failed device save keeps form content and allows retry', (
    tester,
  ) async {
    var fail = true;
    var calls = 0;
    await tester.pumpWidget(
      FieldNotesApp(
        home: VisitForm(
          onSave: (shop, outcome, note) async {
            calls++;
            if (fail) throw StateError('Storage full');
          },
        ),
      ),
    );
    await fillForm(tester);
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Could not save to this device'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('shop-field')))
          .controller!
          .text,
      'Corner Store',
    );
    fail = false;
    await tester.ensureVisible(find.text('Save visit'));
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'repeated taps cannot create duplicate visits during a slow save',
    (tester) async {
      final gate = Completer<void>();
      var calls = 0;
      await tester.pumpWidget(
        FieldNotesApp(
          home: VisitForm(
            onSave: (_, outcome, note) async {
              calls++;
              await gate.future;
            },
          ),
        ),
      );
      await fillForm(tester);
      await tester.tap(find.text('Save visit'));
      await tester.tap(find.text('Save visit'));
      await tester.pump();
      expect(calls, 1);
      expect(find.text('Saving to device…'), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('back navigation protects unsaved input', (tester) async {
    await tester.pumpWidget(
      FieldNotesApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      VisitForm(onSave: (_, outcome, note) async {}),
                ),
              ),
              child: const Text('Open form'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('shop-field')), 'Unsaved shop');
    await tester.pump();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Discard this visit?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Unsaved shop'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Open form'), findsOneWidget);
  });

  testWidgets('history search and details show older visits', (tester) async {
    final repository = FakeVisitRepository();
    final now = DateTime(2026, 12, 21);
    await repository.add(
      Visit.create(
        'Yesterday Market',
        Outcome.followUp,
        'Call on Friday',
        now.subtract(const Duration(days: 1)),
      ),
    );
    final sync = SyncService(repository, FakeEndpoint());
    final controller = VisitsController(repository, sync, clock: () => now)
      ..start(automaticSync: false);
    await tester.pumpWidget(
      FieldNotesApp(home: VisitsScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'friday');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Yesterday Market'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Yesterday Market'));
    await tester.pumpAndSettle();
    expect(find.text('VISIT DETAILS'), findsOneWidget);
    expect(find.text('Call on Friday'), findsWidgets);
    expect(find.text('Failed attempts'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
    await sync.close();
    await repository.close();
  });

  testWidgets('narrow screen with enlarged text has no layout overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = FakeVisitRepository();
    final sync = SyncService(repository, FakeEndpoint());
    final controller = VisitsController(repository, sync)
      ..start(automaticSync: false);
    await tester.pumpWidget(
      FieldNotesApp(home: VisitsScreen(controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Log a visit'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
    await sync.close();
    await repository.close();
  });
}
