import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/db/local_db.dart';
import '../../core/db/sync_queue.dart';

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
        error: (e, _) => Center(child: Text('Error: $e')),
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
  }
}

class _EventBody extends StatelessWidget {
  final String eventId;
  final Map<String, dynamic> event;
  const _EventBody({required this.eventId, required this.event});

  @override
  Widget build(BuildContext context) {
    final status = event['status'] as String? ?? 'DRAFT';
    final blastDate = event['blast_date'] as String?;

    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  _StatusChip(status: status),
                  const SizedBox(width: 12),
                  if (blastDate != null)
                    Text(
                      blastDate.substring(0, 10),
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                ],
              ),
            ),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.description),
          title: const Text('Blast Passport'),
          subtitle: const Text('Upload PDF or enter fields manually'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.go('/blast-events/$eventId/passport'),
        ),
        ListTile(
          leading: const Icon(Icons.camera_alt),
          title: const Text('Upload Media'),
          subtitle: const Text('Stereo images for segmentation'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.go('/blast-events/$eventId/upload'),
        ),
        ListTile(
          leading: const Icon(Icons.work_outline),
          title: const Text('Processing Jobs'),
          subtitle: const Text('OCR and segmentation status'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.go('/blast-events/$eventId/jobs'),
        ),
        ListTile(
          leading: const Icon(Icons.analytics_outlined),
          title: const Text('Fragment Metrics'),
          subtitle: const Text('P20 / P50 / P80 distribution'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.go('/blast-events/$eventId/metrics'),
        ),
        ListTile(
          leading: const Icon(Icons.picture_as_pdf_outlined),
          title: const Text('Reports'),
          subtitle: const Text('Download PDF or CSV'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.go('/blast-events/$eventId/reports'),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (status) {
      'COMPLETED' => (Colors.green, Icons.check_circle_outline),
      'ACTIVE' => (Colors.blue, Icons.play_circle_outline),
      _ => (Colors.grey, Icons.edit_outlined),
    };
    return Chip(
      avatar: Icon(icon, size: 16, color: color),
      label: Text(status,
          style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
      backgroundColor: color.withValues(alpha: 0.1),
      side: BorderSide(color: color.withValues(alpha: 0.3)),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
    );
  }
}
