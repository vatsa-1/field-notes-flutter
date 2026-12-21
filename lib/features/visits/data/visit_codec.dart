import '../domain/visit.dart';

/// Version-one wire/storage representation. Timestamps are always UTC.
abstract final class VisitCodec {
  static Map<String, Object?> encode(Visit visit) => {
    'id': visit.id,
    'shop': visit.shop,
    'outcome': visit.outcome.name,
    'note': visit.note,
    'createdAt': visit.createdAt.toUtc().toIso8601String(),
    'syncedAt': visit.syncedAt?.toUtc().toIso8601String(),
    'attempts': visit.attempts,
    'nextAttemptAt': visit.nextAttemptAt?.toUtc().toIso8601String(),
    'error': visit.error,
  };

  static Visit decode(Map<String, Object?> map) => Visit(
    id: map['id'] as String,
    shop: map['shop'] as String,
    outcome: Outcome.values.byName(map['outcome'] as String),
    note: map['note'] as String,
    createdAt: DateTime.parse(map['createdAt'] as String).toLocal(),
    syncedAt: map['syncedAt'] == null
        ? null
        : DateTime.parse(map['syncedAt'] as String).toLocal(),
    attempts: map['attempts'] as int? ?? 0,
    nextAttemptAt: map['nextAttemptAt'] == null
        ? null
        : DateTime.parse(map['nextAttemptAt'] as String).toLocal(),
    error: map['error'] as String?,
  );
}
