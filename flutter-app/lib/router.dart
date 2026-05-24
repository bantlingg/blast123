import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';

import 'features/auth/login_screen.dart';
import 'features/blast_event/blast_event_screen.dart';
import 'features/blast_event/create_blast_event.dart';
import 'features/blast_passport/manual_entry_screen.dart';
import 'features/blast_passport/passport_screen.dart';
import 'features/blast_site/blast_site_screen.dart';
import 'features/jobs/jobs_screen.dart';
import 'features/media_upload/upload_screen.dart';
import 'features/metrics/metrics_screen.dart';
import 'features/mine/mine_detail_screen.dart';
import 'features/mine/mine_list_screen.dart';
import 'features/reports/reports_screen.dart';

// Lazy singleton — only created after WidgetsFlutterBinding is initialized
FlutterSecureStorage? _storageInstance;
FlutterSecureStorage get _storage =>
    _storageInstance ??= const FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
    );

final appRouter = GoRouter(
  initialLocation: '/login',
  redirect: (context, state) async {
    try {
      final token = await _storage.read(key: 'access_token');
      final isLoggedIn = token != null;
      final isLoginRoute = state.matchedLocation == '/login';
      if (!isLoggedIn && !isLoginRoute) return '/login';
      if (isLoggedIn && isLoginRoute) return '/mines';
    } catch (_) {
      // Storage failure — safe to show login
      return '/login';
    }
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (ctx, _) => const LoginScreen()),
    GoRoute(path: '/mines', builder: (ctx, _) => const MineListScreen()),
    GoRoute(
      path: '/mines/:mineId',
      builder: (ctx, state) =>
          MineDetailScreen(mineId: state.pathParameters['mineId']!),
      routes: [
        GoRoute(
          path: 'blast-events/create',
          builder: (ctx, state) => CreateBlastEventScreen(
            mineId: state.pathParameters['mineId']!,
            siteId: state.uri.queryParameters['siteId'] ?? '',
          ),
        ),
      ],
    ),
    GoRoute(
      path: '/blast-sites/:siteId',
      builder: (ctx, state) =>
          BlastSiteScreen(siteId: state.pathParameters['siteId']!),
    ),
    GoRoute(
      path: '/blast-events/:eventId',
      builder: (ctx, state) =>
          BlastEventScreen(eventId: state.pathParameters['eventId']!),
      routes: [
        GoRoute(
          path: 'passport',
          builder: (ctx, state) =>
              PassportScreen(eventId: state.pathParameters['eventId']!),
          routes: [
            GoRoute(
              path: 'manual',
              builder: (ctx, state) =>
                  ManualEntryScreen(eventId: state.pathParameters['eventId']!),
            ),
          ],
        ),
        GoRoute(
          path: 'upload',
          builder: (ctx, state) =>
              UploadScreen(eventId: state.pathParameters['eventId']!),
        ),
        GoRoute(
          path: 'jobs',
          builder: (ctx, state) =>
              JobsScreen(eventId: state.pathParameters['eventId']!),
        ),
        GoRoute(
          path: 'reports',
          builder: (ctx, state) =>
              ReportsScreen(eventId: state.pathParameters['eventId']!),
        ),
        GoRoute(
          path: 'metrics',
          builder: (ctx, state) =>
              MetricsScreen(eventId: state.pathParameters['eventId']!),
        ),
      ],
    ),
  ],
);
