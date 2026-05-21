import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/auth/auth_provider.dart';

final reportsProvider =
    FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>(
  (ref, eventId) async {
    final dio = ref.watch(dioProvider);
    final resp = await dio.get('/blast-events/$eventId/reports');
    if (resp.data == null) return [];
    return List<Map<String, dynamic>>.from(resp.data as List);
  },
);

class ReportsScreen extends ConsumerWidget {
  final String eventId;
  const ReportsScreen({super.key, required this.eventId});

  Future<void> _download(
      BuildContext context, WidgetRef ref, String format) async {
    try {
      final dio = ref.read(dioProvider);
      final resp =
          await dio.get('/blast-events/$eventId/reports/$format/download');
      final url = resp.data['download_url'] as String;

      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/report_$eventId.$format';
      await Dio().download(url, path);
      await OpenFilex.open(path);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reports = ref.watch(reportsProvider(eventId));
    return Scaffold(
      appBar: AppBar(title: const Text('Reports')),
      body: reports.when(
        data: (list) {
          if (list.isEmpty) {
            return const Center(child: Text('No reports available yet'));
          }
          return ListView.builder(
            itemCount: list.length,
            itemBuilder: (ctx, i) {
              final r = list[i];
              final format = r['format'] as String;
              return ListTile(
                leading: Icon(
                  format == 'pdf' ? Icons.picture_as_pdf : Icons.table_chart,
                  color: format == 'pdf' ? Colors.red : Colors.green,
                ),
                title: Text('${format.toUpperCase()} Report'),
                subtitle: Text(r['generated_at'] as String),
                trailing: IconButton(
                  icon: const Icon(Icons.download),
                  onPressed: () => _download(context, ref, format),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
