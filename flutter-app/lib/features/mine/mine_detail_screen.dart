import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/theme/app_theme.dart';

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
        data: (list) => list.isEmpty
            ? EmptyState(
                icon: Icons.place_outlined,
                title: 'No blast sites',
                subtitle: 'This mine has no configured blast sites',
              )
            : RefreshIndicator(
                onRefresh: () =>
                    ref.refresh(blastSitesByMineProvider(mineId).future),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: list.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, indent: 72),
                  itemBuilder: (ctx, i) => _SiteTile(
                    site: list[i],
                    mineId: mineId,
                  ),
                ),
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
          error: e,
          onRetry: () => ref.invalidate(blastSitesByMineProvider(mineId)),
        ),
      ),
    );
  }
}

class _SiteTile extends StatelessWidget {
  final Map<String, dynamic> site;
  final String mineId;
  const _SiteTile({required this.site, required this.mineId});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.secondaryDim,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.place_outlined,
            size: 20, color: AppColors.secondary),
      ),
      title: Text(
        site['name'] as String? ?? 'Site',
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        site['coordinates'] as String? ?? 'No coordinates',
        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
      ),
      trailing: FilledButton.icon(
        onPressed: () => context.go(
          '/mines/$mineId/blast-events/create?siteId=${site['id']}',
        ),
        icon: const Icon(Icons.add, size: 16),
        label: const Text('New Event'),
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
