import 'package:flutter/material.dart';
import '../../../../core/formatting/date_labels.dart';
import '../../../../core/theme/app_theme.dart';
import '../../application/visits_controller.dart';
import 'sync_badge.dart';

Future<void> showVisitDetails(
  BuildContext context,
  VisitsController controller,
  String id,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => SafeArea(
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .85,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final visit = controller.byId(id);
            if (visit == null) {
              return const Text('Visit is no longer available.');
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'VISIT DETAILS',
                  style: TextStyle(
                    color: muted,
                    fontSize: 11,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                SelectableText(
                  visit.shop,
                  style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  timestampLabel(visit.createdAt),
                  style: const TextStyle(color: muted),
                ),
                const SizedBox(height: 18),
                SyncBadge(
                  visit: visit,
                  syncing: controller.sync.syncingId == id,
                ),
                const SizedBox(height: 24),
                _Detail('Outcome', visit.outcome.label),
                _Detail(
                  'Field note',
                  visit.note.isEmpty ? 'No note added.' : visit.note,
                ),
                const Divider(),
                const SizedBox(height: 12),
                _Detail('Saved locally', timestampLabel(visit.createdAt)),
                _Detail(
                  'Synced to demo stub',
                  visit.syncedAt == null
                      ? 'Not acknowledged yet'
                      : timestampLabel(visit.syncedAt!),
                ),
                _Detail('Failed attempts', '${visit.attempts}'),
                if (visit.nextAttemptAt != null && !visit.isSynced)
                  _Detail(
                    'Next automatic attempt',
                    timestampLabel(visit.nextAttemptAt!),
                  ),
                if (visit.error != null && !visit.isSynced)
                  _Detail('Last sync error', visit.error!),
                _Detail('Visit ID', visit.id),
                const Text(
                  'Synced means acknowledged by the local demo stub. This is not a remote backup.',
                  style: TextStyle(fontSize: 12, color: muted, height: 1.5),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Close'),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  ),
);

class _Detail extends StatelessWidget {
  const _Detail(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 6),
        SelectableText(value, style: const TextStyle(color: ink, height: 1.5)),
      ],
    ),
  );
}
