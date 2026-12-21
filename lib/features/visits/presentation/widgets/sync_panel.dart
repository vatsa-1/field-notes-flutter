import 'package:flutter/material.dart';
import '../../../../core/formatting/date_labels.dart';
import '../../../../core/theme/app_theme.dart';
import '../../application/visits_controller.dart';

Future<void> showSyncPanel(
  BuildContext context,
  VisitsController controller,
) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (context) => SafeArea(
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .8,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sync center',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your device is the source of truth.',
                style: TextStyle(color: muted),
              ),
              const SizedBox(height: 20),
              _Info('Waiting to sync', '${controller.pendingCount} visits'),
              _Info(
                'Last acknowledgement',
                controller.lastSyncedAt == null
                    ? 'No visits synced yet'
                    : timestampLabel(controller.lastSyncedAt!),
              ),
              _Info('Destination', 'Local demo stub · no remote backup'),
              _Info('Retry schedule', '5s → 10s → 20s · up to 5 minutes'),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed:
                      controller.sync.isRunning || controller.pendingCount == 0
                      ? null
                      : controller.retry,
                  icon: const Icon(Icons.sync),
                  label: Text(
                    controller.sync.isRunning
                        ? 'Syncing…'
                        : 'Retry pending visits',
                  ),
                ),
              ),
              if (controller.simulation != null) ...[
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 12),
                const Text(
                  'DEMO CONTROLS',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w700,
                    color: muted,
                  ),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Simulate offline'),
                  subtitle: const Text('Visits still save on this device'),
                  value: controller.offlineDemo,
                  onChanged: controller.setOffline,
                ),
                OutlinedButton.icon(
                  onPressed: controller.simulation!.failNext
                      ? null
                      : controller.failNextRequest,
                  icon: const Icon(Icons.science_outlined),
                  label: Text(
                    controller.simulation!.failNext
                        ? 'Next request will fail'
                        : 'Fail the next sync request',
                  ),
                ),
              ],
              const SizedBox(height: 16),
              const Text(
                'The stub simulates network conditions. Airplane mode does not affect it. Retries run while the app is active and resume when reopened.',
                style: TextStyle(color: muted, height: 1.5, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

class _Info extends StatelessWidget {
  const _Info(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(color: ink, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}
