import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/db/local_db.dart';
import '../../core/db/sync_queue.dart';

final recentEventsForSiteProvider =
    StreamProvider.autoDispose.family<List<RecentBlastEventsCacheData>, String>(
  (ref, siteId) {
    final db = ref.watch(localDbProvider);
    return (db.select(db.recentBlastEventsCache)
          ..where((t) => t.siteId.equals(siteId))
          ..orderBy([(t) => OrderingTerm.desc(t.lastVisited)])
          ..limit(10))
        .watch();
  },
);

final blastSiteProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>, String>(
  (ref, siteId) async {
    final dio = ref.watch(dioProvider);
    final resp = await dio.get('/blast-sites/$siteId');
    return Map<String, dynamic>.from(resp.data as Map);
  },
);

final calibrationProfilesProvider =
    FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>(
  (ref, siteId) async {
    final dio = ref.watch(dioProvider);
    // calibration profiles are nested under blast-sites
    final resp = await dio.get('/blast-sites/$siteId/calibration-profiles');
    if (resp.data == null) return [];
    return List<Map<String, dynamic>>.from(resp.data as List);
  },
);

class BlastSiteScreen extends ConsumerWidget {
  final String siteId;
  const BlastSiteScreen({super.key, required this.siteId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final site = ref.watch(blastSiteProvider(siteId));
    return Scaffold(
      appBar: AppBar(title: const Text('Blast Site')),
      body: site.when(
        data: (data) => _BlastSiteBody(siteId: siteId, site: data),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _BlastSiteBody extends ConsumerWidget {
  final String siteId;
  final Map<String, dynamic> site;
  const _BlastSiteBody({required this.siteId, required this.site});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profiles = ref.watch(calibrationProfilesProvider(siteId));
    final recentEvents = ref.watch(recentEventsForSiteProvider(siteId));
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(site['name'] as String? ?? '-',
                            style: Theme.of(context).textTheme.headlineSmall),
                        if (site['created_at'] != null)
                          Text('Added: ${(site['created_at'] as String).substring(0, 10)}',
                              style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => context.go(
                      '/mines/${site['mine_id']}/blast-events/create'
                      '?siteId=${site['id']}',
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('New Event'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('Recent Blast Events',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          recentEvents.when(
            data: (list) {
              if (list.isEmpty) {
                return const Card(
                  child: ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text('No recent events'),
                    subtitle: Text('Create a new event to get started'),
                  ),
                );
              }
              return Column(
                children: list
                    .map((e) => _RecentEventTile(event: e))
                    .toList(),
              );
            },
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          const SizedBox(height: 20),
          Text('Calibration Profiles',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          profiles.when(
            data: (list) {
              if (list.isEmpty) {
                return const Card(
                  child: ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text('No calibration profiles yet'),
                    subtitle: Text('Add one via the admin panel'),
                  ),
                );
              }
              return Column(
                children: list
                    .map((p) => _CalibrationProfileTile(profile: p))
                    .toList(),
              );
            },
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Failed to load profiles: $e'),
          ),
        ],
      ),
    );
  }
}

class _RecentEventTile extends StatelessWidget {
  final RecentBlastEventsCacheData event;
  const _RecentEventTile({required this.event});

  @override
  Widget build(BuildContext context) {
    final dateLabel = event.blastDate.isNotEmpty
        ? event.blastDate.substring(0, 10)
        : 'Unknown date';
    final (statusColor, statusIcon) = switch (event.status) {
      'COMPLETED' => (Colors.green, Icons.check_circle_outline),
      'ACTIVE' => (Colors.blue, Icons.play_circle_outline),
      _ => (Colors.grey, Icons.edit_outlined),
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(statusIcon, color: statusColor),
        title: Text(dateLabel),
        subtitle: Text(event.status),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.go('/blast-events/${event.id}'),
      ),
    );
  }
}

class _CalibrationProfileTile extends StatelessWidget {
  final Map<String, dynamic> profile;
  const _CalibrationProfileTile({required this.profile});

  @override
  Widget build(BuildContext context) {
    final method = profile['calibration_method'] as String? ?? '-';
    final baseline = profile['stereo_baseline_mm'];
    final uncertainty = profile['uncertainty_percent'];
    final date = profile['calibration_date'] as String? ?? '-';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.tune, size: 28, color: Colors.blue),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(method,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Text('Baseline: ${baseline ?? '-'} mm  '
                      'Uncertainty: ±${uncertainty ?? '-'}%',
                      style: Theme.of(context).textTheme.bodySmall),
                  Text('Date: $date',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
