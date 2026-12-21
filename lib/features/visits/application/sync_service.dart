import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/retry_policy.dart';
import '../domain/visit_endpoint.dart';
import '../domain/visit_repository.dart';

class SyncService extends ChangeNotifier {
  SyncService(
    this.repository,
    this.endpoint, {
    DateTime Function()? clock,
    this.retryPolicy = const RetryPolicy(),
    this.requestTimeout = const Duration(seconds: 10),
  }) : clock = clock ?? DateTime.now;
  final VisitRepository repository;
  final VisitEndpoint endpoint;
  final RetryPolicy retryPolicy;
  final Duration requestTimeout;
  final DateTime Function() clock;
  Timer? _timer;
  Future<void>? _running;
  bool _disposed = false;
  bool _forceRequested = false;
  String? syncingId;
  String? storageError;
  bool get isRunning => _running != null;

  void start() {
    if (_disposed) return;
    _timer ??= Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(sync()),
    );
    unawaited(sync());
  }

  // Serialize all triggers (timer, save, resume, manual retry).
  Future<void> sync({bool force = false}) {
    if (_disposed) return Future.value();
    if (_running != null) {
      _forceRequested |= force;
      return _running!;
    }
    final completer = Completer<void>();
    _running = completer.future;
    unawaited(
      _run(force).whenComplete(() {
        _running = null;
        syncingId = null;
        _notify();
        completer.complete();
      }),
    );
    return completer.future;
  }

  /// Let an in-flight upload finish before its database owner closes storage.
  Future<void> close() async {
    stop();
    _disposed = true;
    await _running;
    super.dispose();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _run(bool force) async {
    await _drain(force);
    while (_forceRequested && !_disposed) {
      _forceRequested = false;
      await _drain(true);
    }
  }

  Future<void> _drain(bool force) async {
    try {
      storageError = null;
      final visits = await repository.all();
      for (final visit in visits) {
        if (_disposed) break;
        if (visit.isSynced) continue;
        if (!force &&
            visit.nextAttemptAt != null &&
            visit.nextAttemptAt!.isAfter(clock())) {
          continue;
        }
        syncingId = visit.id;
        _notify();
        try {
          await endpoint.send(visit).timeout(requestTimeout);
        } catch (error) {
          final delay = retryPolicy.delayAfter(visit.attempts);
          final message = error is SyncFailure
              ? error.message
              : 'Connection failed or timed out';
          await repository.markFailed(visit, clock().add(delay), message);
          continue;
        }
        await repository.markSynced(visit.id, clock());
      }
    } catch (_) {
      // Retain every pending record if reading or updating the local store fails.
      storageError =
          'Could not update local sync status. Your pending visits will be retried.';
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    stop();
    super.dispose();
  }
}
