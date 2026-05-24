import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/connectivity/connectivity_provider.dart';
import '../../core/db/sync_queue.dart';
import '../../core/theme/app_theme.dart';

final minesProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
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
            icon: const Icon(Icons.logout_outlined),
            tooltip: 'Logout',
            onPressed: () async {
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) context.go('/login');
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          _OfflineBanner(),
          Expanded(
            child: mines.when(
              data: (list) => list.isEmpty
                  ? EmptyState(
                      icon: Icons.terrain_outlined,
                      title: 'No mines found',
                      subtitle: 'Contact your administrator to add mine sites',
                    )
                  : RefreshIndicator(
                      onRefresh: () => ref.refresh(minesProvider.future),
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: list.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1, indent: 72),
                        itemBuilder: (ctx, i) => _MineTile(mine: list[i]),
                      ),
                    ),
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => ErrorState(
                error: e,
                onRetry: () => ref.invalidate(minesProvider),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MineTile extends StatelessWidget {
  final Map<String, dynamic> mine;
  const _MineTile({required this.mine});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.primaryDim,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.terrain, size: 20, color: AppColors.primary),
      ),
      title: Text(
        mine['name'] as String? ?? 'Mine',
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: mine['location'] != null
          ? Text(mine['location'] as String)
          : null,
      trailing: const Icon(Icons.chevron_right, color: AppColors.textDisabled),
      onTap: () => context.go('/mines/${mine['id']}'),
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
      color: const Color(0xFF2A1E00),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined,
              size: 15, color: AppColors.warning),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              pending > 0
                  ? 'Offline — $pending action(s) queued'
                  : 'Offline — changes will sync when connected',
              style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.warning,
                  fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
