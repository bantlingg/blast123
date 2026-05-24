import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/theme/app_theme.dart';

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

      if (kIsWeb) {
        await launchUrl(Uri.parse(url), webOnlyWindowName: '_blank');
      } else {
        final dir  = await getTemporaryDirectory();
        final path = '${dir.path}/report_$eventId.$format';
        await Dio().download(url, path);
        await OpenFilex.open(path);
      }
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
      appBar: AppBar(
        title: const Text('Reports'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_outlined),
            onPressed: () => ref.invalidate(reportsProvider(eventId)),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: reports.when(
        data: (list) => list.isEmpty
            ? EmptyState(
                icon: Icons.article_outlined,
                title: 'No reports yet',
                subtitle: 'Reports are generated after\nsegmentation completes',
              )
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: list.length,
                separatorBuilder: (_, __) =>
                    const Divider(height: 1, indent: 72),
                itemBuilder: (ctx, i) => _ReportTile(
                  report: list[i],
                  onDownload: () =>
                      _download(ctx, ref, list[i]['format'] as String),
                ),
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(reportsProvider(eventId)),
        ),
      ),
    );
  }
}

class _ReportTile extends StatefulWidget {
  final Map<String, dynamic> report;
  final VoidCallback onDownload;
  const _ReportTile({required this.report, required this.onDownload});

  @override
  State<_ReportTile> createState() => _ReportTileState();
}

class _ReportTileState extends State<_ReportTile> {
  bool _downloading = false;

  Future<void> _handleDownload() async {
    setState(() => _downloading = true);
    try {
      widget.onDownload();
    } finally {
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final format     = widget.report['format'] as String? ?? 'pdf';
    final generatedAt = widget.report['generated_at'] as String?;
    final isPdf      = format == 'pdf';

    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isPdf
              ? const Color(0xFF2A0A0A)
              : const Color(0xFF0A2A12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          isPdf ? Icons.picture_as_pdf_outlined : Icons.table_chart_outlined,
          size: 20,
          color: isPdf ? AppColors.error : AppColors.success,
        ),
      ),
      title: Text(
        '${format.toUpperCase()} Report',
        style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
      ),
      subtitle: generatedAt != null
          ? Text(
              _formatDate(generatedAt),
              style: const TextStyle(
                  fontSize: 12, color: AppColors.textSecondary),
            )
          : null,
      trailing: _downloading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : IconButton(
              icon: const Icon(Icons.download_outlined),
              color: AppColors.secondary,
              onPressed: _handleDownload,
              tooltip: 'Download',
            ),
    );
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}'
          '  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return iso;
    }
  }
}
