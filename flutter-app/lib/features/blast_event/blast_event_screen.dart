import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/db/local_db.dart';
import '../../core/db/sync_queue.dart';
import '../../core/theme/app_theme.dart';

final blastEventProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>, String>(
  (ref, eventId) async {
    final dio = ref.watch(dioProvider);
    final resp = await dio.get('/blast-events/$eventId');
    return Map<String, dynamic>.from(resp.data as Map);
  },
);

class BlastEventScreen extends ConsumerWidget {
  final String eventId;
  const BlastEventScreen({super.key, required this.eventId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventAsync = ref.watch(blastEventProvider(eventId));

    return Scaffold(
      appBar: AppBar(
        title: eventAsync.when(
          data: (e) => Text(_formatDate(e['blast_date'] as String?)),
          loading: () => const Text('Blast Event'),
          error: (_, __) => const Text('Blast Event'),
        ),
      ),
      body: eventAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) =>
            ErrorState(error: e, onRetry: () => ref.invalidate(blastEventProvider(eventId))),
        data: (event) {
          _cacheEvent(ref, event);
          return _EventBody(eventId: eventId, event: event);
        },
      ),
    );
  }

  String _formatDate(String? iso) {
    if (iso == null) return 'Blast Event';
    try {
      final dt = DateTime.parse(iso);
      return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';
    } catch (_) {
      return iso;
    }
  }

  void _cacheEvent(WidgetRef ref, Map<String, dynamic> event) {
    try {
      final db = ref.read(localDbProvider);
      db.into(db.recentBlastEventsCache).insertOnConflictUpdate(
            RecentBlastEventsCacheCompanion(
              id: Value(event['id'] as String),
              siteId: Value(event['blast_site_id'] as String? ?? ''),
              blastDate: Value(event['blast_date'] as String? ?? ''),
              status: Value(event['status'] as String? ?? ''),
              lastVisited: Value(DateTime.now()),
            ),
          );
    } catch (_) {
      // Offline cache failure is non-fatal
    }
  }
}

class _EventBody extends StatelessWidget {
  final String eventId;
  final Map<String, dynamic> event;
  const _EventBody({required this.eventId, required this.event});

  @override
  Widget build(BuildContext context) {
    final status  = event['status'] as String? ?? 'DRAFT';
    final blastDate = event['blast_date'] as String?;
    final siteId  = event['blast_site_id'] as String?;

    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        // ── Info card ───────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.outline),
            ),
            child: Row(
              children: [
                StatusBadge(status: status),
                const SizedBox(width: 12),
                if (blastDate != null)
                  Text(
                    blastDate.length >= 10 ? blastDate.substring(0, 10) : blastDate,
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 13),
                  ),
                const Spacer(),
                if (siteId != null)
                  TextButton(
                    onPressed: () => context.go('/blast-sites/$siteId'),
                    child: const Text('Site ›'),
                  ),
              ],
            ),
          ),
        ),

        const SectionHeader(title: 'Workflow'),

        // ── Action tiles ─────────────────────────────────────────────────
        _ActionTile(
          icon: Icons.description_outlined,
          iconColor: AppColors.secondary,
          title: 'Blast Passport',
          subtitle: 'Upload PDF or enter fields manually',
          onTap: () => context.go('/blast-events/$eventId/passport'),
        ),
        const Divider(height: 1, indent: 72),
        _ActionTile(
          icon: Icons.camera_alt_outlined,
          iconColor: AppColors.primary,
          title: 'Upload Media',
          subtitle: 'Stereo images for segmentation',
          onTap: () => context.go('/blast-events/$eventId/upload'),
        ),
        const Divider(height: 1, indent: 72),
        _ActionTile(
          icon: Icons.settings_outlined,
          iconColor: AppColors.warning,
          title: 'Processing Jobs',
          subtitle: 'OCR and segmentation pipeline status',
          onTap: () => context.go('/blast-events/$eventId/jobs'),
        ),

        const SectionHeader(title: 'Results'),

        _ActionTile(
          icon: Icons.analytics_outlined,
          iconColor: AppColors.success,
          title: 'Fragment Metrics',
          subtitle: 'P20 / P50 / P80 size distribution',
          onTap: () => context.go('/blast-events/$eventId/metrics'),
        ),
        const Divider(height: 1, indent: 72),
        _ActionTile(
          icon: Icons.picture_as_pdf_outlined,
          iconColor: AppColors.error,
          title: 'Reports',
          subtitle: 'Download PDF or CSV report',
          onTap: () => context.go('/blast-events/$eventId/reports'),
        ),
      ],
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 20, color: iconColor),
      ),
      title: Text(title,
          style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
      subtitle: Text(subtitle,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
      trailing: const Icon(Icons.chevron_right,
          size: 18, color: AppColors.textDisabled),
    );
  }
}
