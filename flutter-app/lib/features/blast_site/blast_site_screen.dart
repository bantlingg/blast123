import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/db/local_db.dart';
import '../../core/db/sync_queue.dart';
import '../../core/theme/app_theme.dart';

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
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(blastSiteProvider(siteId)),
        ),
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
    final profiles    = ref.watch(calibrationProfilesProvider(siteId));
    final recentEvents = ref.watch(recentEventsForSiteProvider(siteId));

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Site info card ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.outline),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.secondaryDim,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.place_outlined,
                        size: 22, color: AppColors.secondary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          site['name'] as String? ?? '—',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (site['created_at'] != null)
                          Text(
                            'Added ${(site['created_at'] as String).substring(0, 10)}',
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textSecondary),
                          ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => context.go(
                      '/mines/${site['mine_id']}/blast-events/create'
                      '?siteId=${site['id']}',
                    ),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('New Event'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      textStyle: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Recent blast events ─────────────────────────────────────────
          const SectionHeader(title: 'Recent Blast Events'),
          recentEvents.when(
            data: (list) {
              if (list.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.outline),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline,
                            size: 16, color: AppColors.textSecondary),
                        SizedBox(width: 10),
                        Text('No recent events',
                            style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.outline),
                  ),
                  child: Column(
                    children: [
                      for (int i = 0; i < list.length; i++) ...[
                        _RecentEventTile(event: list[i]),
                        if (i < list.length - 1)
                          const Divider(height: 1, indent: 56),
                      ],
                    ],
                  ),
                ),
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: LinearProgressIndicator(),
            ),
            error: (_, __) => const SizedBox.shrink(),
          ),

          // ── Calibration profiles ────────────────────────────────────────
          const SectionHeader(title: 'Calibration Profiles'),
          profiles.when(
            data: (list) {
              if (list.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.outline),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.tune_outlined,
                            size: 16, color: AppColors.textSecondary),
                        SizedBox(width: 10),
                        Text('No calibration profiles yet',
                            style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.outline),
                  ),
                  child: Column(
                    children: [
                      for (int i = 0; i < list.length; i++) ...[
                        _CalibrationProfileTile(profile: list[i]),
                        if (i < list.length - 1)
                          const Divider(height: 1, indent: 56),
                      ],
                    ],
                  ),
                ),
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: LinearProgressIndicator(),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ErrorState(
                error: e,
                onRetry: () =>
                    ref.invalidate(calibrationProfilesProvider(siteId)),
              ),
            ),
          ),

          const SizedBox(height: 24),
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
      'COMPLETED' => (AppColors.success, Icons.check_circle_outline),
      'ACTIVE' => (AppColors.secondary, Icons.play_circle_outline),
      _ => (AppColors.textSecondary, Icons.edit_outlined),
    };
    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: statusColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(statusIcon, size: 18, color: statusColor),
      ),
      title: Text(
        dateLabel,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        event.status,
        style: const TextStyle(
            fontSize: 11, color: AppColors.textSecondary),
      ),
      trailing: const Icon(Icons.chevron_right,
          size: 16, color: AppColors.textDisabled),
      onTap: () => context.go('/blast-events/${event.id}'),
    );
  }
}

class _CalibrationProfileTile extends StatelessWidget {
  final Map<String, dynamic> profile;
  const _CalibrationProfileTile({required this.profile});

  @override
  Widget build(BuildContext context) {
    final method = profile['calibration_method'] as String? ?? '—';
    final baseline = profile['stereo_baseline_mm'];
    final uncertainty = profile['uncertainty_percent'];
    final date = profile['calibration_date'] as String? ?? '—';

    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppColors.primaryDim,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.tune_outlined,
            size: 18, color: AppColors.primary),
      ),
      title: Text(
        method,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        'Baseline ${baseline ?? '—'} mm  ·  ±${uncertainty ?? '—'}%  ·  $date',
        style:
            const TextStyle(fontSize: 11, color: AppColors.textSecondary),
      ),
    );
  }
}
