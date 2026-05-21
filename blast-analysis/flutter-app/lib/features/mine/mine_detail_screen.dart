import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';

final blastSitesByMineProvider =
    FutureProvider.autoDispose.family<List<Map<String, dynamic>>, String>(
  (ref, mineId) async {
    final dio = ref.watch(dioProvider);
    final resp = await dio.get('/mines/$mineId/blast-sites');
    return List<Map<String, dynamic>>.from(resp.data as List);
  },
);

class MineDetailScreen extends ConsumerWidget {
  final String mineId;
  const MineDetailScreen({super.key, required this.mineId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sites = ref.watch(blastSitesByMineProvider(mineId));
    return Scaffold(
      appBar: AppBar(title: const Text('Blast Sites')),
      body: sites.when(
        data: (list) => RefreshIndicator(
          onRefresh: () => ref.refresh(blastSitesByMineProvider(mineId).future),
          child: list.isEmpty
              ? const Center(child: Text('No blast sites'))
              : ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (ctx, i) {
                    final site = list[i];
                    return ListTile(
                      title: Text(site['name'] as String),
                      trailing: FilledButton.icon(
                        onPressed: () => context.go(
                          '/mines/$mineId/blast-events/create'
                          '?siteId=${site['id']}',
                        ),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('New Event'),
                      ),
                    );
                  },
                ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
