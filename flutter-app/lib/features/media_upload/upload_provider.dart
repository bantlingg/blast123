import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/connectivity/connectivity_provider.dart';
import '../../core/db/local_db.dart';
import '../../core/db/sync_queue.dart';

enum UploadPhase { idle, init, uploading, confirming, done, error }

class UploadState {
  final UploadPhase phase;
  final double progress;
  final String? errorMessage;

  const UploadState({
    this.phase = UploadPhase.idle,
    this.progress = 0,
    this.errorMessage,
  });
}

class UploadNotifier extends AsyncNotifier<UploadState> {
  @override
  FutureOr<UploadState> build() => const UploadState();

  Future<void> upload(
    String eventId,
    Uint8List bytes, {
    String mimeType = 'image/jpeg',
  }) async {
    final isOnline = ref.read(connectivityProvider).asData?.value ?? false;
    if (!isOnline && !kIsWeb) {
      await _queueOffline(eventId);
      state = const AsyncData(UploadState(phase: UploadPhase.done));
      return;
    }

    final dio = ref.read(dioProvider);

    state = const AsyncData(UploadState(phase: UploadPhase.init));

    try {
      final initResp = await dio.post(
        '/blast-events/$eventId/media-assets',
        data: {
          'asset_type': 'stereo_image',
          'mime_type': mimeType,
          'file_size_bytes': bytes.length,
        },
      );
      final assetId = initResp.data['asset_id'] as String;
      final uploadUrl = initResp.data['upload_url'] as String;

      state = const AsyncData(UploadState(phase: UploadPhase.uploading));

      await Dio().put(
        uploadUrl,
        data: Stream.fromIterable([bytes]),
        options: Options(headers: {
          'content-length': bytes.length,
          'content-type': mimeType,
        }),
        onSendProgress: (sent, total) {
          if (total > 0) {
            state = AsyncData(UploadState(
              phase: UploadPhase.uploading,
              progress: sent / total,
            ));
          }
        },
      );

      state = const AsyncData(UploadState(phase: UploadPhase.confirming));

      await dio.post('/blast-events/$eventId/media-assets/$assetId/confirm');

      state = const AsyncData(UploadState(phase: UploadPhase.done));
    } catch (e) {
      state = AsyncData(UploadState(
        phase: UploadPhase.error,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _queueOffline(String eventId) async {
    final db = ref.read(localDbProvider);
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    await db.into(db.localMediaAssetQueue).insert(
          LocalMediaAssetQueueCompanion.insert(
            id: id,
            blastEventId: eventId,
            localFilePath: '',
            createdAt: DateTime.now(),
          ),
        );
  }
}

final uploadProvider =
    AsyncNotifierProvider<UploadNotifier, UploadState>(UploadNotifier.new);
