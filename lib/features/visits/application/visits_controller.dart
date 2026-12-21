import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/visit.dart';
import '../domain/visit_endpoint.dart';
import '../domain/visit_query.dart';
import '../domain/visit_repository.dart';
import 'sync_service.dart';
import 'visit_report.dart';

/// Owns presentation state and application actions; widgets never open storage.
class VisitsController extends ChangeNotifier {
  VisitsController(
    this.repository,
    this.sync, {
    this.simulation,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;
  final VisitRepository repository;
  final SyncService sync;
  final SyncSimulationControls? simulation;
  final DateTime Function() clock;
  StreamSubscription<List<Visit>>? _subscription;
  Timer? _clockTimer;
  bool _disposed = false;
  bool loading = true;
  String? loadError;
  List<Visit> _visits = const [];
  VisitScope scope = VisitScope.today;
  String search = '';
  Outcome? outcome;

  List<Visit> get visits => _visits;
  List<Visit> get visible => VisitQuery(
    scope: scope,
    text: search,
    outcome: outcome,
  ).apply(_visits, clock());
  List<Visit> get today => VisitQuery().apply(_visits, clock());
  int get pendingCount => _visits.where((v) => !v.isSynced).length;
  bool get hasFilters => search.isNotEmpty || outcome != null;
  bool get offlineDemo => simulation?.offline ?? false;
  DateTime? get lastSyncedAt {
    final times = _visits.map((v) => v.syncedAt).whereType<DateTime>().toList()
      ..sort();
    return times.isEmpty ? null : times.last;
  }

  void start({bool automaticSync = true}) {
    if (_disposed || _subscription != null) return;
    sync.addListener(_notify);
    _subscribe();
    if (automaticSync) resume();
  }

  void _subscribe() {
    _subscription = repository.watch().listen(
      (visits) {
        _visits = List.unmodifiable(visits);
        loading = false;
        loadError = null;
        _notify();
      },
      onError: (Object error, StackTrace stack) {
        loading = false;
        loadError =
            'Could not read local visits. Your data has not been reset.';
        _notify();
      },
    );
  }

  Future<void> reload() async {
    loading = true;
    loadError = null;
    _notify();
    await _subscription?.cancel();
    if (!_disposed) _subscribe();
  }

  void resume() {
    if (_disposed) return;
    sync.start();
    _clockTimer ??= Timer.periodic(
      const Duration(seconds: 30),
      (_) => _notify(),
    );
    _notify();
  }

  void pause() {
    sync.stop();
    _clockTimer?.cancel();
    _clockTimer = null;
  }

  Future<void> createVisit(String shop, Outcome outcome, String note) async {
    await repository.add(Visit.create(shop, outcome, note, clock()));
    if (!_disposed) unawaited(sync.sync());
  }

  void setScope(VisitScope value) {
    scope = value;
    _notify();
  }

  void setSearch(String value) {
    search = value;
    _notify();
  }

  void setOutcome(Outcome? value) {
    outcome = value;
    _notify();
  }

  void clearFilters() {
    search = '';
    outcome = null;
    _notify();
  }

  void setOffline(bool value) {
    simulation?.offline = value;
    _notify();
    if (!value) unawaited(sync.sync(force: true));
  }

  void failNextRequest() {
    simulation?.failNext = true;
    _notify();
  }

  Future<void> retry() => sync.sync(force: true);
  String report() => visitReport(visible, clock());
  Visit? byId(String id) {
    for (final visit in _visits) {
      if (visit.id == id) return visit;
    }
    return null;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    pause();
    sync.removeListener(_notify);
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
