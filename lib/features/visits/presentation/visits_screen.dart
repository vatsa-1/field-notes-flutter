import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/formatting/date_labels.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/message_panel.dart';
import '../application/visits_controller.dart';
import '../domain/visit.dart';
import '../domain/visit_query.dart';
import 'visit_form_screen.dart';
import 'widgets/day_summary.dart';
import 'widgets/sync_panel.dart';
import 'widgets/visit_card.dart';
import 'widgets/visit_details.dart';

class VisitsScreen extends StatefulWidget {
  const VisitsScreen({super.key, required this.controller});
  final VisitsController controller;
  @override
  State<VisitsScreen> createState() => _VisitsScreenState();
}

class _VisitsScreenState extends State<VisitsScreen> {
  final _search = TextEditingController();
  VisitsController get controller => widget.controller;
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => VisitForm(onSave: controller.createVisit),
      ),
    );
    if (saved == true && mounted) {
      _clearFilters();
      controller.setScope(VisitScope.today);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Visit saved on this device'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _copyReport() async {
    try {
      await Clipboard.setData(ClipboardData(text: controller.report()));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Report for the filtered visits copied'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not copy the report. Please try again.'),
          ),
        );
      }
    }
  }

  void _clearFilters() {
    _search.clear();
    controller.clearFilters();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final shown = controller.visible;
      final today = controller.today;
      return Scaffold(
        appBar: AppBar(
          title: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.route_outlined, size: 24),
              SizedBox(width: 10),
              Flexible(
                child: Text(
                  'FIELD NOTES',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              onPressed: () => showSyncPanel(context, controller),
              tooltip: 'Sync center',
              icon: const Icon(Icons.tune_rounded),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: controller.loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: 'Loading visits',
                      ),
                    )
                  : controller.loadError != null
                  ? Center(
                      child: MessagePanel(
                        icon: Icons.storage_outlined,
                        title: 'Could not load visits',
                        message: controller.loadError!,
                        action: FilledButton(
                          onPressed: controller.reload,
                          child: const Text('Try again'),
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: controller.retry,
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                            sliver: SliverToBoxAdapter(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    dateLabel(controller.clock()).toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      letterSpacing: 1.4,
                                      fontWeight: FontWeight.w600,
                                      color: muted,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Every visit counts.',
                                    style: TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -1.2,
                                      color: ink,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'A clear record. With or without signal.',
                                    style: TextStyle(color: muted),
                                  ),
                                  const SizedBox(height: 22),
                                  DaySummary(
                                    visits: today.length,
                                    synced: today
                                        .where((v) => v.isSynced)
                                        .length,
                                    pending: controller.pendingCount,
                                    offline: controller.offlineDemo,
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Icon(
                                        controller.sync.isRunning
                                            ? Icons.sync
                                            : Icons.check_circle_outline,
                                        size: 17,
                                        color: muted,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          controller.sync.isRunning
                                              ? 'Syncing to demo stub…'
                                              : controller.pendingCount == 0
                                              ? 'All caught up · local demo'
                                              : '${controller.pendingCount} pending · retry is on',
                                          style: const TextStyle(
                                            color: muted,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed:
                                            controller.sync.isRunning ||
                                                controller.pendingCount == 0
                                            ? null
                                            : controller.retry,
                                        child: const Text('Retry now'),
                                      ),
                                    ],
                                  ),
                                  if (controller.sync.storageError != null)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      child: Text(
                                        controller.sync.storageError!,
                                        style: TextStyle(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.error,
                                        ),
                                      ),
                                    ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      for (final scope in VisitScope.values)
                                        ChoiceChip(
                                          label: Text(switch (scope) {
                                            VisitScope.today => 'Today',
                                            VisitScope.pending =>
                                              'Pending (${controller.pendingCount})',
                                            VisitScope.history => 'History',
                                          }),
                                          selected: controller.scope == scope,
                                          onSelected: (_) =>
                                              controller.setScope(scope),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _search,
                                          onChanged: controller.setSearch,
                                          textInputAction:
                                              TextInputAction.search,
                                          decoration: InputDecoration(
                                            labelText: 'Search shops or notes',
                                            prefixIcon: const Icon(
                                              Icons.search,
                                              size: 20,
                                            ),
                                            suffixIcon:
                                                controller.search.isEmpty
                                                ? null
                                                : IconButton(
                                                    onPressed: () {
                                                      _search.clear();
                                                      controller.setSearch('');
                                                    },
                                                    tooltip: 'Clear search',
                                                    icon: const Icon(
                                                      Icons.close,
                                                      size: 18,
                                                    ),
                                                  ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      PopupMenuButton<String>(
                                        tooltip: 'Filter by outcome',
                                        initialValue:
                                            controller.outcome?.name ?? 'all',
                                        onSelected: (value) =>
                                            controller.setOutcome(
                                              value == 'all'
                                                  ? null
                                                  : Outcome.values.byName(
                                                      value,
                                                    ),
                                            ),
                                        itemBuilder: (_) => [
                                          const PopupMenuItem(
                                            value: 'all',
                                            child: Text('All outcomes'),
                                          ),
                                          for (final outcome in Outcome.values)
                                            PopupMenuItem(
                                              value: outcome.name,
                                              child: Text(outcome.label),
                                            ),
                                        ],
                                        icon: Icon(
                                          controller.outcome == null
                                              ? Icons.filter_list
                                              : Icons.filter_list_alt,
                                          color: ink,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (controller.outcome != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: InputChip(
                                        label: Text(controller.outcome!.label),
                                        onDeleted: () =>
                                            controller.setOutcome(null),
                                      ),
                                    ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${shown.length} ${shown.length == 1 ? 'visit' : 'visits'}',
                                          style: const TextStyle(
                                            color: muted,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      TextButton.icon(
                                        onPressed: shown.isEmpty
                                            ? null
                                            : _copyReport,
                                        icon: const Icon(
                                          Icons.copy_outlined,
                                          size: 15,
                                        ),
                                        label: const Text('Copy report'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (shown.isEmpty)
                            SliverToBoxAdapter(
                              child: MessagePanel(
                                icon: controller.hasFilters
                                    ? Icons.search_off
                                    : controller.scope == VisitScope.pending
                                    ? Icons.done_all_rounded
                                    : Icons.storefront_outlined,
                                title: controller.hasFilters
                                    ? 'No matching visits'
                                    : controller.scope == VisitScope.pending
                                    ? 'Nothing left to sync'
                                    : controller.scope == VisitScope.history
                                    ? 'Your visit history starts here'
                                    : 'Your day starts with a visit',
                                message: controller.hasFilters
                                    ? 'Try a different shop name, note, or outcome.'
                                    : controller.scope == VisitScope.pending
                                    ? 'Every saved visit has reached the local demo stub.'
                                    : 'Log a shop visit. It stays on this device, even without signal.',
                                action: controller.hasFilters
                                    ? TextButton(
                                        onPressed: _clearFilters,
                                        child: const Text('Clear filters'),
                                      )
                                    : null,
                              ),
                            ),
                          SliverPadding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            sliver: SliverList.builder(
                              itemCount: shown.length,
                              itemBuilder: (context, index) => VisitCard(
                                key: ValueKey(shown[index].id),
                                visit: shown[index],
                                syncing:
                                    controller.sync.syncingId ==
                                    shown[index].id,
                                onTap: () => showVisitDetails(
                                  context,
                                  controller,
                                  shown[index].id,
                                ),
                              ),
                            ),
                          ),
                          const SliverToBoxAdapter(child: SizedBox(height: 32)),
                        ],
                      ),
                    ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 772),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _add,
                    icon: const Icon(Icons.add),
                    label: const Text(
                      'Log a visit',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
