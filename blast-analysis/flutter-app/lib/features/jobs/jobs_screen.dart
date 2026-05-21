import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
      appBar: AppBar(title: const Text('Processing Jobs')),
      body: jobsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (jobs) {
          if (jobs.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.hourglass_empty, size: 48, color: Colors.grey),
                  SizedBox(height: 12),
                  Text('No jobs yet',
                      style: TextStyle(color: Colors.grey)),
                  SizedBox(height: 4),
                  Text('Upload a passport or media to start processing',
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            );
          }
          return ListView.builder(
            itemCount: jobs.length,
            itemBuilder: (ctx, i) {
              final job = jobs[i];
              final status = job['status'] as String;
              final type = job['job_type'] as String;
              final createdAt = job['created_at'] as String?;
              return ListTile(
                leading: _statusIcon(status),
                title: Text(_typeLabel(type)),
                subtitle: Text(
                  createdAt != null
                      ? 'Started: ${createdAt.substring(0, 16).replaceFirst('T', ' ')}'
                      : status,
                ),
                trailing: switch (status) {
                  'COMPLETED' when type == 'SEGMENTATION' => TextButton(
                      onPressed: () =>
                          context.go('/blast-events/$eventId/metrics'),
                      child: const Text('View Metrics'),
                    ),
                  'COMPLETED' => TextButton(
                      onPressed: () =>
                          context.go('/blast-events/$eventId/reports'),
                      child: const Text('View Report'),
                    ),
                  'NEEDS_REVIEW' => TextButton(
                      onPressed: () =>
                          context.go('/blast-events/$eventId/passport/manual'),
                      child: const Text('Review'),
                    ),
                  'FAILED' => TextButton(
                      onPressed: () =>
                          context.go('/blast-events/$eventId/upload'),
                      child: const Text('Retry Upload'),
                    ),
                  _ => null,
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _statusIcon(String status) {
    return switch (status) {
      'COMPLETED' =>
        const Icon(Icons.check_circle, color: Colors.green),
      'FAILED' => const Icon(Icons.error, color: Colors.red),
      'RUNNING' => const SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2)),
      'NEEDS_REVIEW' =>
        const Icon(Icons.warning, color: Colors.orange),
      _ => const Icon(Icons.hourglass_empty, color: Colors.grey),
    };
  }

  String _typeLabel(String type) => switch (type) {
        'OCR' => 'Passport OCR',
        'SEGMENTATION' => 'Fragment Segmentation',
        _ => type,
      };
}
