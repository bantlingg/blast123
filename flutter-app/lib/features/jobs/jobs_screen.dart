import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import 'job_status_provider.dart';

class JobsScreen extends ConsumerWidget {
  final String eventId;
  const JobsScreen({super.key, required this.eventId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobsAsync = ref.watch(jobsProvider(eventId));

    // Auto-navigate to metrics when all segmentation jobs are done
    ref.listen(jobsProvider(eventId), (_, next) {
      next.whenData((jobs) {
        final segJobs =
            jobs.where((j) => j['job_type'] == 'SEGMENTATION').toList();
        if (segJobs.isNotEmpty &&
            segJobs.every((j) => j['status'] == 'COMPLETED') &&
            context.mounted) {
          context.go('/blast-events/$eventId/metrics');
        }
      });
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Processing Jobs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_outlined),
            onPressed: () => ref.invalidate(jobsProvider(eventId)),
            tooltip: 'Refresh',
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: jobsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(jobsProvider(eventId)),
        ),
        data: (jobs) {
          if (jobs.isEmpty) {
            return EmptyState(
              icon: Icons.pending_outlined,
              title: 'No jobs yet',
              subtitle: 'Upload a blast passport or media\nto start processing',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: jobs.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (ctx, i) => _JobTile(
              job: jobs[i],
              eventId: eventId,
            ),
          );
        },
      ),
    );
  }
}

class _JobTile extends StatelessWidget {
  final Map<String, dynamic> job;
  final String eventId;
  const _JobTile({required this.job, required this.eventId});

  @override
  Widget build(BuildContext context) {
    final status    = job['status'] as String? ?? 'PENDING';
    final type      = job['job_type'] as String? ?? '';
    final createdAt = job['created_at'] as String?;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: _StatusIcon(status: status),
      title: Text(
        _typeLabel(type),
        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      ),
      subtitle: createdAt != null
          ? Text(
              createdAt.length >= 16
                  ? createdAt.substring(0, 16).replaceFirst('T', ' ')
                  : createdAt,
              style: const TextStyle(
                  fontSize: 11, color: AppColors.textSecondary),
            )
          : StatusBadge(status: status),
      trailing: _trailingAction(context, status, type),
    );
  }

  Widget? _trailingAction(BuildContext context, String status, String type) {
    if (status == 'COMPLETED' && type == 'SEGMENTATION') {
      return TextButton(
        onPressed: () => context.go('/blast-events/$eventId/metrics'),
        child: const Text('Metrics →'),
      );
    }
    if (status == 'COMPLETED') {
      return TextButton(
        onPressed: () => context.go('/blast-events/$eventId/reports'),
        child: const Text('Reports →'),
      );
    }
    if (status == 'NEEDS_REVIEW') {
      return TextButton(
        onPressed: () =>
            context.go('/blast-events/$eventId/passport/manual'),
        child: const Text('Review →'),
      );
    }
    if (status == 'FAILED') {
      return TextButton(
        onPressed: () => context.go('/blast-events/$eventId/upload'),
        child: const Text('Retry'),
      );
    }
    if (status == 'RUNNING') {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }
    return null;
  }

  String _typeLabel(String type) => switch (type) {
        'OCR'          => 'Passport OCR',
        'SEGMENTATION' => 'Fragment Segmentation',
        _              => type,
      };
}

class _StatusIcon extends StatelessWidget {
  final String status;
  const _StatusIcon({required this.status});

  @override
  Widget build(BuildContext context) {
    final (icon, color, bg) = switch (status) {
      'COMPLETED'    => (Icons.check_circle_outline, AppColors.success,
          const Color(0xFF0A2A12)),
      'FAILED'       => (Icons.cancel_outlined, AppColors.error,
          const Color(0xFF2A0A0A)),
      'NEEDS_REVIEW' => (Icons.warning_amber_outlined, AppColors.warning,
          const Color(0xFF2A1E00)),
      'RUNNING'      => (Icons.hourglass_top_outlined, AppColors.secondary,
          AppColors.secondaryDim),
      _              => (Icons.schedule_outlined, AppColors.textDisabled,
          AppColors.surfaceAlt),
    };
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Icon(icon, size: 18, color: color),
    );
  }
}
