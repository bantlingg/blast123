import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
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
    ref.listen<AsyncValue<bool>>(connectivityProvider, (_, next) {
      next.whenData((isOnline) {
        if (isOnline) _processQueue();
      });
    });
    return _pendingCount();
  }

  Future<int> _pendingCount() async {
    final db = ref.read(localDbProvider);
    final rows = await (db.select(db.localSyncActions)
          ..where((t) => t.syncStatus.equals('pending')))
        .get();
    return rows.length;
  }

  Future<void> _processQueue() async {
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
            .write(const LocalSyncActionsCompanion(syncStatus: Value('synced')));
      } on DioException catch (e) {
        if (e.response?.statusCode == 409) {
          await (db.update(db.localSyncActions)
                ..where((t) => t.id.equals(action.id)))
              .write(const LocalSyncActionsCompanion(syncStatus: Value('conflict')));
        }
        // Other errors: leave as pending for next connectivity restore
      } catch (_) {
        // Leave as pending
      }
    }

    ref.invalidateSelf();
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
