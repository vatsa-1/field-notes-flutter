import '../../../core/formatting/date_labels.dart';
import '../domain/visit.dart';

/// Plain text, deliberately not executable spreadsheet content.
String visitReport(List<Visit> visits, DateTime generatedAt) {
  final buffer = StringBuffer('FIELD NOTES — VISIT REPORT\n')
    ..writeln('Generated: ${timestampLabel(generatedAt)}')
    ..writeln(
      '${visits.length} visits · ${visits.where((v) => v.isSynced).length} synced to local demo stub',
    )
    ..writeln('Local demo only; not evidence of a remote backup.');
  for (final visit in visits) {
    buffer
      ..writeln('\n${visit.shop}')
      ..writeln('${timestampLabel(visit.createdAt)} | ${visit.outcome.label}')
      ..writeln('Status: ${visit.isSynced ? 'Synced to demo stub' : 'Pending'}')
      ..writeln('Note: ${visit.note.isEmpty ? '—' : visit.note}')
      ..writeln('Visit ID: ${visit.id}');
  }
  return buffer.toString();
}
