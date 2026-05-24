import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import 'upload_provider.dart';

class UploadScreen extends ConsumerWidget {
  final String eventId;
  const UploadScreen({super.key, required this.eventId});

  Future<void> _pickAndUpload(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true,
    );
    if (result == null) return;

    final bytes = result.files.single.bytes;
    if (bytes == null) return;

    await ref.read(uploadProvider.notifier).upload(eventId, bytes);

    final phase = ref.read(uploadProvider).asData?.value.phase;
    if (phase == UploadPhase.done && context.mounted) {
      context.go('/blast-events/$eventId/jobs');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state =
        ref.watch(uploadProvider).asData?.value ?? const UploadState();

    final busy = state.phase == UploadPhase.init ||
        state.phase == UploadPhase.uploading ||
        state.phase == UploadPhase.confirming;

    final isError = state.phase == UploadPhase.error;
    final isDone = state.phase == UploadPhase.done;

    return Scaffold(
      appBar: AppBar(title: const Text('Upload Media')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ── Icon ────────────────────────────────────────────────
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.primaryDim,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.camera_alt_outlined,
                    size: 34, color: AppColors.primary),
              ),
              const SizedBox(height: 20),

              const Text(
                'Upload stereo images',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Select an image for fragment segmentation analysis',
                style:
                    TextStyle(fontSize: 13, color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),

              // ── Progress ─────────────────────────────────────────────
              if (busy) ...[
                if (state.phase == UploadPhase.uploading)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: state.progress,
                      backgroundColor: AppColors.surfaceAlt,
                      color: AppColors.primary,
                      minHeight: 6,
                    ),
                  )
                else
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: const LinearProgressIndicator(
                      backgroundColor: AppColors.surfaceAlt,
                      color: AppColors.primary,
                      minHeight: 6,
                    ),
                  ),
                const SizedBox(height: 10),
                Text(
                  _phaseLabel(state),
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 20),
              ],

              // ── Error ────────────────────────────────────────────────
              if (isError && state.errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2A0A0A),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    state.errorMessage!,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.error),
                    textAlign: TextAlign.center,
                    maxLines: 3,
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // ── Done ─────────────────────────────────────────────────
              if (isDone) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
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
                      Text('Upload complete — navigating to jobs…',
                          style: TextStyle(
                              fontSize: 12, color: AppColors.success)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // ── Button ───────────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed:
                      busy ? null : () => _pickAndUpload(context, ref),
                  icon: const Icon(Icons.upload_outlined, size: 18),
                  label:
                      Text(busy ? 'Uploading…' : 'Select & Upload Image'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _phaseLabel(UploadState state) => switch (state.phase) {
        UploadPhase.init      => 'Initializing upload…',
        UploadPhase.uploading =>
            'Uploading… ${(state.progress * 100).toStringAsFixed(0)}%',
        UploadPhase.confirming => 'Confirming upload…',
        UploadPhase.done      => 'Upload complete!',
        UploadPhase.error     => state.errorMessage ?? 'Upload failed',
        UploadPhase.idle      => '',
      };
}
