import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/db/sync_queue.dart';
import 'core/theme/app_theme.dart';
import 'router.dart';

void main() {
  // MUST be first — required before any plugin accesses native code
  WidgetsFlutterBinding.ensureInitialized();

  runZonedGuarded(
    () => runApp(const ProviderScope(child: BlastAnalysisApp())),
    (error, stack) {
      // Top-level error handler — prevents crash on unhandled async exceptions
      debugPrint('Unhandled error: $error\n$stack');
    },
  );
}

class BlastAnalysisApp extends ConsumerWidget {
  const BlastAnalysisApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep sync queue alive for the app's lifetime; errors are caught internally
    ref.watch(syncQueueProvider);

    return MaterialApp.router(
      title: 'Blast Analysis',
      theme: AppTheme.dark(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      debugShowCheckedModeBanner: false,
      routerConfig: appRouter,
    );
  }
}
