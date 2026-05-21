import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/connectivity/connectivity_provider.dart';
import '../../core/db/sync_queue.dart';


final minesProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final orgId = ref.watch(authProvider).orgId;
  if (orgId == null) return [];
  final dio = ref.watch(dioProvider);
  final resp = await dio.get('/organizations/$orgId/mines');
  return List<Map<String, dynamic>>.from(resp.data as List);
});

class MineListScreen extends ConsumerWidget {
  const MineListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mines = ref.watch(minesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mines'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () async {
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
          ),
        ],
      ),
      body: Column(
        children: [
          _OfflineBanner(),
          Expanded(child: mines.when(
        data: (list) => RefreshIndicator(
          onRefresh: () => ref.refresh(minesProvider.future),
          child: list.isEmpty
              ? const Center(child: Text('No mines found'))
              : ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (ctx, i) {
                    final mine = list[i];
                    return ListTile(
                      title: Text(mine['name'] as String),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.go('/mines/${mine['id']}'),
                    );
                  },
                ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      )),
        ],
      ),
    );
  }
}

class _OfflineBanner extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(connectivityProvider).asData?.value ?? true;
    if (isOnline) return const SizedBox.shrink();
    final pending = ref.watch(pendingCountProvider);
    return Container(
      width: double.infinity,
      color: Colors.orange.shade100,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 16, color: Colors.orange.shade800),
          const SizedBox(width: 8),
          Text(
            pending > 0
                ? 'Offline — $pending action(s) queued'
                : 'Offline — changes will sync when connected',
            style: TextStyle(fontSize: 13, color: Colors.orange.shade900),
          ),
        ],
      ),
    );
  }
}
