import 'package:flutter/material.dart';
import '../../domain/visit.dart';

class SyncBadge extends StatelessWidget {
  const SyncBadge({super.key, required this.visit, this.syncing = false});
  final Visit visit;
  final bool syncing;
  @override
  Widget build(BuildContext context) {
    final color = visit.isSynced
        ? const Color(0xFF256444)
        : const Color(0xFF83551C);
    final label = visit.isSynced
        ? 'Synced'
        : syncing
        ? 'Syncing'
        : visit.error != null
        ? 'Retry pending'
        : 'Saved locally';
    return Semantics(
      liveRegion: syncing,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .09),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              visit.isSynced
                  ? Icons.cloud_done_outlined
                  : syncing
                  ? Icons.sync
                  : Icons.schedule,
              size: 15,
              color: color,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
