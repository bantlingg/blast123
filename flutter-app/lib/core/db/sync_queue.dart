import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import '../connectivity/connectivity_provider.dart';
import 'local_db.dart';

final localDbProvider = Provider<LocalDatabase>((ref) {
  final db = LocalDatabase();
  ref.onDispose(db.close);
  return db;
});

class SyncQueueNotifier extends AsyncNotifier<int> {
  @override
  Future<int> build() async {
    try {
      ref.listen<AsyncValue<bool>>(connectivityProvider, (_, next) {
        next.whenData((isOnline) {
          if (isOnline) _processQueue();
        });
      });
      return await _pendingCount();
    } catch (e) {
      debugPrint('SyncQueue init error: $e');
      return 0;
    }
  }

  Future<int> _pendingCount() async {
    try {
      final db = ref.read(localDbProvider);
      final rows = await (db.select(db.localSyncActions)
            ..where((t) => t.syncStatus.equals('pending')))
          .get();
      return rows.length;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _processQueue() async {
    try {
      final db = ref.read(localDbProvider);
      final dio = ref.read(dioProvider);

      final actions = await (db.select(db.localSyncActions)
            ..where((t) => t.syncStatus.equals('pending'))
            ..orderBy([(t) => OrderingTerm.asc(t.sequenceNumber)]))
          .get();

      for (final action in actions) {
        try {
          await _dispatch(dio, action);
          await (db.update(db.localSyncActions)
                ..where((t) => t.id.equals(action.id)))
              .write(const LocalSyncActionsCompanion(
                  syncStatus: Value('synced')));
        } on DioException catch (e) {
          if (e.response?.statusCode == 409) {
            await (db.update(db.localSyncActions)
                  ..where((t) => t.id.equals(action.id)))
                .write(const LocalSyncActionsCompanion(
                    syncStatus: Value('conflict')));
          }
        } catch (_) {
          // Leave as pending for next connectivity restore
        }
      }

      ref.invalidateSelf();
    } catch (e) {
      debugPrint('SyncQueue process error: $e');
    }
  }

  Future<void> _dispatch(Dio dio, LocalSyncAction action) async {
    // Dispatch by action type — add cases as offline features are added
    // e.g. action.type == 'create_blast_event' -> POST /blast-events via dio
  }
}

final syncQueueProvider =
    AsyncNotifierProvider<SyncQueueNotifier, int>(SyncQueueNotifier.new);

final pendingCountProvider = Provider<int>((ref) {
  return ref.watch(syncQueueProvider).asData?.value ?? 0;
});
