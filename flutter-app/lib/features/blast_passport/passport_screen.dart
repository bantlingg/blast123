import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/theme/app_theme.dart';
import '../jobs/job_status_provider.dart';

class PassportScreen extends ConsumerStatefulWidget {
  final String eventId;
  const PassportScreen({super.key, required this.eventId});

  @override
  ConsumerState<PassportScreen> createState() => _PassportScreenState();
}

class _PassportScreenState extends ConsumerState<PassportScreen> {
  bool _uploading = false;
  _Phase _phase = _Phase.idle;
  String? _errorMessage;

  Future<void> _uploadPassport() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
      withData: true,
    );
    if (result == null) return;

    final bytes = result.files.single.bytes;
    if (bytes == null) return;

    final dio = ref.read(dioProvider);

    setState(() {
      _uploading = true;
      _phase = _Phase.initializing;
      _errorMessage = null;
    });

    try {
      // 1. Init upload — get presigned URL + passport ID
      final initResp = await dio.post(
        '/blast-events/${widget.eventId}/blast-passport',
        data: {
          'mime_type': 'application/pdf',
          'file_size_bytes': bytes.length,
        },
      );
      final uploadUrl  = initResp.data['upload_url'] as String;
      final passportId = initResp.data['passport_id'] as String;

      setState(() => _phase = _Phase.uploading);

      // 2. Upload directly to MinIO via presigned URL
      await Dio().put(
        uploadUrl,
        data: Stream.fromIterable([bytes]),
        options: Options(headers: {
          'content-length': bytes.length,
          'content-type': 'application/pdf',
        }),
      );

      setState(() => _phase = _Phase.starting);

      // 3. Confirm — triggers OCR job using the returned passport ID
      await dio.post(
        '/blast-events/${widget.eventId}/blast-passport/$passportId/confirm',
      );

      ref.invalidate(jobsProvider(widget.eventId));

      setState(() {
        _phase = _Phase.done;
        _uploading = false;
      });
    } catch (e) {
      setState(() {
        _phase = _Phase.error;
        _errorMessage = e.toString();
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
            // ── Upload card ─────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.outline),
              ),
              child: Column(
                children: [
                  const Icon(Icons.picture_as_pdf_outlined,
                      size: 40, color: AppColors.secondary),
                  const SizedBox(height: 12),
                  const Text(
                    'Upload blast passport PDF',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'The OCR pipeline will extract blast parameters automatically',
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  if (_uploading) ...[
                    _PhaseIndicator(phase: _phase),
                    const SizedBox(height: 12),
                  ],
                  if (_phase == _Phase.error && _errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF2A0A0A),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.4)),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.error),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_phase == _Phase.done) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A2A12),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: AppColors.success.withValues(alpha: 0.4)),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle_outline,
                              size: 14, color: AppColors.success),
                          SizedBox(width: 6),
                          Text(
                            'OCR job queued — check Processing Jobs',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.success),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: _uploading ? null : _uploadPassport,
                      icon: const Icon(Icons.upload_file_outlined, size: 18),
                      label: Text(_uploading ? 'Processing…' : 'Select PDF'),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // ── Manual entry CTA (shown when OCR needs review) ──────────
            if (hasReview)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF2A1E00),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.warning_amber_outlined,
                            size: 16, color: AppColors.warning),
                        SizedBox(width: 8),
                        Text(
                          'OCR requires manual review',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Confidence below threshold — please verify and complete the extracted fields.',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => context.go(
                          '/blast-events/${widget.eventId}/passport/manual'),
                      icon: const Icon(Icons.edit_note, size: 18),
                      label: const Text('Review & Complete'),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum _Phase { idle, initializing, uploading, starting, done, error }

class _PhaseIndicator extends StatelessWidget {
  final _Phase phase;
  const _PhaseIndicator({required this.phase});

  @override
  Widget build(BuildContext context) {
    final label = switch (phase) {
      _Phase.initializing => 'Initializing upload…',
      _Phase.uploading    => 'Uploading PDF to storage…',
      _Phase.starting     => 'Starting OCR pipeline…',
      _Phase.done         => 'Done',
      _Phase.error        => 'Error',
      _Phase.idle         => '',
    };

    return Row(
      children: [
        const SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
              fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
