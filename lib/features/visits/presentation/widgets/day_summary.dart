import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

class DaySummary extends StatelessWidget {
  const DaySummary({
    super.key,
    required this.visits,
    required this.synced,
    required this.pending,
    required this.offline,
  });
  final int visits, synced, pending;
  final bool offline;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: ink,
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              offline
                  ? Icons.cloud_off_outlined
                  : Icons.phonelink_lock_outlined,
              color: lime,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                offline
                    ? 'OFFLINE DEMO · SAVING LOCALLY'
                    : 'DEVICE FIRST. SIGNAL SECOND.',
                style: const TextStyle(
                  color: lime,
                  fontSize: 10,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Metric('$visits', 'Visits today'),
            _Metric('$synced', 'Synced today'),
            _Metric('$pending', 'Pending total'),
          ],
        ),
      ],
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric(this.value, this.label);
  final String value, label;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 32,
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Color(0xFFC0CFC6), fontSize: 12),
        ),
      ],
    ),
  );
}
