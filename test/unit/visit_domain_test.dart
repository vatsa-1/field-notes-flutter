import 'package:field_notes/features/visits/application/visit_report.dart';
import 'package:field_notes/features/visits/data/visit_codec.dart';
import 'package:field_notes/features/visits/domain/retry_policy.dart';
import 'package:field_notes/features/visits/domain/visit.dart';
import 'package:field_notes/features/visits/domain/visit_query.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 21, 10);
  final current = Visit.create(
    '  Corner Shop  ',
    Outcome.orderTaken,
    '  Return Friday  ',
    now,
  );
  final old = Visit.create(
    'Old Market',
    Outcome.shopClosed,
    '',
    now.subtract(const Duration(days: 1)),
  );

  test('creation normalizes input and rejects invalid domain values', () {
    expect(current.shop, 'Corner Shop');
    expect(current.note, 'Return Friday');
    expect(
      () => Visit.create('  ', Outcome.noOrder, '', now),
      throwsArgumentError,
    );
    expect(
      () => Visit.create('a' * 101, Outcome.noOrder, '', now),
      throwsArgumentError,
    );
    expect(
      () => Visit.create('Shop', Outcome.noOrder, 'a' * 1001, now),
      throwsArgumentError,
    );
    expect(
      Visit.create('Shop', Outcome.noOrder, '', now).id,
      isNot(current.id),
    );
  });

  test(
    'version-one storage roundtrip preserves timestamps and retry metadata',
    () {
      final visit = Visit(
        id: 'id',
        shop: 'Shop',
        note: 'Note',
        outcome: Outcome.followUp,
        createdAt: now,
        attempts: 3,
        nextAttemptAt: now.add(const Duration(minutes: 1)),
        error: 'Offline',
      );
      final map = VisitCodec.encode(visit);
      expect(map['createdAt'], now.toUtc().toIso8601String());
      final restored = VisitCodec.decode(map);
      expect(VisitCodec.encode(restored), map);
      expect(restored.attempts, 3);
    },
  );

  test('legacy records without retry count remain readable', () {
    final map = VisitCodec.encode(current)..remove('attempts');
    expect(VisitCodec.decode(map).attempts, 0);
  });

  test(
    'unknown stored outcomes fail visibly instead of silently changing data',
    () {
      expect(
        () => VisitCodec.decode({
          ...VisitCodec.encode(current),
          'outcome': 'unknown',
        }),
        throwsArgumentError,
      );
    },
  );

  test('today, pending, and history scopes preserve older queued visits', () {
    expect(const VisitQuery().apply([old, current], now), [current]);
    expect(
      const VisitQuery(scope: VisitScope.pending).apply([old, current], now),
      [current, old],
    );
    expect(
      const VisitQuery(scope: VisitScope.history).apply([old, current], now),
      [current, old],
    );
    final synced = VisitCodec.decode({
      ...VisitCodec.encode(old),
      'syncedAt': now.toUtc().toIso8601String(),
    });
    expect(
      const VisitQuery(scope: VisitScope.pending).apply([synced, current], now),
      [current],
    );
  });

  test('search is case-insensitive and composes with scope and outcome', () {
    expect(
      const VisitQuery(
        text: ' FRIDAY ',
        outcome: Outcome.orderTaken,
      ).apply([old, current], now),
      [current],
    );
    expect(
      const VisitQuery(
        text: 'corner',
        outcome: Outcome.shopClosed,
      ).apply([current], now),
      isEmpty,
    );
    expect(
      const VisitQuery(
        scope: VisitScope.history,
        text: 'market',
      ).apply([old, current], now),
      [old],
    );
  });

  test(
    'retry policy doubles and caps at five minutes including large counts',
    () {
      const policy = RetryPolicy();
      expect(List.generate(8, (n) => policy.delayAfter(n).inSeconds), [
        5,
        10,
        20,
        40,
        80,
        160,
        300,
        300,
      ]);
      expect(policy.delayAfter(100000), const Duration(minutes: 5));
    },
  );

  test('report includes only supplied visits and identifies the stub', () {
    final report = visitReport([current], now);
    expect(report, contains('Corner Shop'));
    expect(report, contains('Return Friday'));
    expect(report, isNot(contains('Old Market')));
    expect(report, contains('not evidence of a remote backup'));
  });
}
