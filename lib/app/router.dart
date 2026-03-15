import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../screens/backup_tab.dart';
import '../screens/home_screen.dart';
import '../screens/photos_tab.dart';
import '../screens/settings_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/photos',
    routes: [
      ShellRoute(
        builder: (context, state, child) => HomeScreen(child: child),
        routes: [
          GoRoute(
            path: '/photos',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: PhotosTab(),
            ),
          ),
          GoRoute(
            path: '/backup',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: BackupTab(),
            ),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => const NoTransitionPage(
              child: SettingsScreen(),
            ),
          ),
        ],
      ),
    ],
  );
});
