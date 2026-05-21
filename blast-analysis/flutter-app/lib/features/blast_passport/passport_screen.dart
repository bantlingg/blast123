import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../jobs/job_status_provider.dart';

class PassportScreen extends ConsumerStatefulWidget {
  final String eventId;
  const PassportScreen({super.key, required this.eventId});

  @override
  ConsumerState<PassportScreen> createState() => _PassportScreenState();
}

class _PassportScreenState extends ConsumerState<PassportScreen> {
  bool _uploading = false;
  String? _status;

  Future<void> _uploadPassport() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (result == null) return;

    final filePath = result.files.single.path!;
    final file = File(filePath);
    final dio = ref.read(dioProvider);

    setState(() {
      _uploading = true;
      _status = 'Initializing upload…';
    });

    try {
      final initResp = await dio.post(
        '/blast-events/${widget.eventId}/blast-passport',
        data: {
          'mime_type': 'application/pdf',
          'file_size_bytes': await file.length(),
        },
      );
      final uploadUrl = initResp.data['upload_url'] as String;

      setState(() => _status = 'Uploading PDF…');

      final bytes = await file.readAsBytes();
      await Dio().put(
        uploadUrl,
        data: Stream.fromIterable([bytes]),
        options: Options(headers: {
          HttpHeaders.contentLengthHeader: bytes.length,
          HttpHeaders.contentTypeHeader: 'application/pdf',
        }),
      );

      setState(() => _status = 'Starting OCR…');

      await dio.post('/blast-events/${widget.eventId}/blast-passport/confirm');

      // Invalidate the jobs provider so polling restarts with the new job
      ref.invalidate(jobsProvider(widget.eventId));

      setState(() {
        _status = 'OCR in progress — monitoring jobs…';
        _uploading = false;
      });
    } catch (e) {
      setState(() {
        _status = 'Error: $e';
        _uploading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final jobs = ref.watch(jobsProvider(widget.eventId));
    final hasReview =
        jobs.asData?.value.any((j) => j['status'] == 'NEEDS_REVIEW') ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('Blast Passport')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: _uploading ? null : _uploadPassport,
              icon: const Icon(Icons.upload_file),
              label: const Text('Upload PDF'),
            ),
            if (_status != null) ...[
              const SizedBox(height: 8),
              Text(_status!, style: Theme.of(context).textTheme.bodySmall),
            ],
            if (hasReview) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => context.go(
                    '/blast-events/${widget.eventId}/passport/manual'),
                icon: const Icon(Icons.edit_note),
                label: const Text('Review & Complete'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
