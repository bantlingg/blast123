import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/db/sync_queue.dart';
import 'router.dart';

void main() {
  runApp(const ProviderScope(child: BlastAnalysisApp()));
}

class BlastAnalysisApp extends ConsumerWidget {
  const BlastAnalysisApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep sync queue alive for the app's lifetime; it auto-listens to connectivity
    ref.watch(syncQueueProvider);

    return MaterialApp.router(
      title: 'Blast Analysis',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueGrey),
        useMaterial3: true,
      ),
      routerConfig: appRouter,
    );
  }
}
