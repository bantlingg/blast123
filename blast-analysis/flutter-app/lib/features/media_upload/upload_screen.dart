import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'upload_provider.dart';

class UploadScreen extends ConsumerWidget {
  final String eventId;
  const UploadScreen({super.key, required this.eventId});

  Future<void> _pickAndUpload(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.platform.pickFiles(type: FileType.image);
    if (result == null) return;

    final filePath = result.files.single.path!;
    await ref.read(uploadProvider.notifier).upload(eventId, filePath);

    final phase = ref.read(uploadProvider).asData?.value.phase;
    if (phase == UploadPhase.done && context.mounted) {
      context.go('/blast-events/$eventId/jobs');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(uploadProvider).asData?.value ?? const UploadState();

    final label = switch (state.phase) {
      UploadPhase.init => 'Initializing upload…',
      UploadPhase.uploading =>
        'Uploading… ${(state.progress * 100).toStringAsFixed(0)}%',
      UploadPhase.confirming => 'Confirming…',
      UploadPhase.done => 'Upload complete!',
      UploadPhase.error => state.errorMessage ?? 'Upload failed',
      UploadPhase.idle => '',
    };

    final busy = state.phase == UploadPhase.init ||
        state.phase == UploadPhase.uploading ||
        state.phase == UploadPhase.confirming;

    return Scaffold(
      appBar: AppBar(title: const Text('Upload Media')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (busy)
                Column(
                  children: [
                    LinearProgressIndicator(
                      value: state.phase == UploadPhase.uploading
                          ? state.progress
                          : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              if (label.isNotEmpty) ...[
                Text(label),
                const SizedBox(height: 16),
              ],
              FilledButton.icon(
                onPressed: busy ? null : () => _pickAndUpload(context, ref),
                icon: const Icon(Icons.upload),
                label: const Text('Select & Upload Image'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
