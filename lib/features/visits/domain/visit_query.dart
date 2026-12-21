import 'visit.dart';

enum VisitScope { today, pending, history }

/// All filters compose; pending always includes previous days.
class VisitQuery {
  const VisitQuery({
    this.scope = VisitScope.today,
    this.text = '',
    this.outcome,
  });
  final VisitScope scope;
  final String text;
  final Outcome? outcome;

  List<Visit> apply(Iterable<Visit> visits, DateTime now) {
    final term = text.trim().toLowerCase();
    final result = visits.where((visit) {
      final inScope = switch (scope) {
        VisitScope.today => isSameDay(visit.createdAt.toLocal(), now.toLocal()),
        VisitScope.pending => !visit.isSynced,
        VisitScope.history => true,
      };
      return inScope &&
          (outcome == null || visit.outcome == outcome) &&
          (term.isEmpty ||
              visit.shop.toLowerCase().contains(term) ||
              visit.note.toLowerCase().contains(term));
    }).toList();
    result.sort((a, b) {
      final time = b.createdAt.compareTo(a.createdAt);
      return time == 0 ? a.id.compareTo(b.id) : time;
    });
    return List.unmodifiable(result);
  }
}
