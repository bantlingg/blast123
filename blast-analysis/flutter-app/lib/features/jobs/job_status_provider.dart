import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_provider.dart';

bool _allDone(List<Map<String, dynamic>> jobs) {
  if (jobs.isEmpty) return false;
  return jobs.every((j) =>
      j['status'] == 'COMPLETED' ||
      j['status'] == 'FAILED' ||
      j['status'] == 'NEEDS_REVIEW');
}

final jobsProvider = StreamProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, eventId) async* {
  final dio = ref.watch(dioProvider);
  while (true) {
    try {
      final resp = await dio.get('/blast-events/$eventId/jobs');
      final jobs = List<Map<String, dynamic>>.from(resp.data as List);
      yield jobs;
      if (_allDone(jobs)) return;
    } catch (_) {
      // transient network error — retry after delay
    }
    await Future<void>.delayed(const Duration(seconds: 5));
  }
});
