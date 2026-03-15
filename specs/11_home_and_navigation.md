# Spec 11 — Home Screen & Navigation

## Goal
Wire together the three tabs (Photos, Backed Up, Settings) with a bottom navigation bar and GoRouter, forming the app shell.

## Depends On
- Spec 08 (`SettingsScreen`)
- Spec 09 (`PhotosTab`)
- Spec 10 (`BackupTab`)

## Files to Create/Modify

### [NEW] `lib/app/router.dart`

```dart
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/photos',
    routes: [
      ShellRoute(
        builder: (context, state, child) => HomeScreen(child: child),
        routes: [
          GoRoute(
            path: '/photos',
            pageBuilder: (context, state) => NoTransitionPage(
              child: PhotosTab(),
            ),
          ),
          GoRoute(
            path: '/backup',
            pageBuilder: (context, state) => NoTransitionPage(
              child: BackupTab(),
            ),
          ),
          GoRoute(
            path: '/settings',
            pageBuilder: (context, state) => NoTransitionPage(
              child: SettingsScreen(),
            ),
          ),
        ],
      ),
    ],
  );
});
```

Use `NoTransitionPage` so tab switches feel instant (like Google Photos).

### [NEW] `lib/screens/home_screen.dart`

```dart
class HomeScreen extends StatelessWidget {
  final Widget child;
  const HomeScreen({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: _BottomNav(),
    );
  }
}
```

### Bottom Navigation Bar

```
┌──────────┬──────────┬──────────┐
│  📷      │  ☁️      │  ⚙️      │
│  Photos  │ Backed Up│ Settings │
└──────────┴──────────┴──────────┘
```

| Tab | Icon | Route |
|-----|------|-------|
| Photos | `Icons.photo_library_outlined` / `Icons.photo_library` (selected) | `/photos` |
| Backed Up | `Icons.cloud_outlined` / `Icons.cloud` (selected) | `/backup` |
| Settings | `Icons.settings_outlined` / `Icons.settings` (selected) | `/settings` |

Determine active index from `GoRouterState.of(context).uri.path`.

### [MODIFY] `lib/main.dart`

Replace the placeholder `MaterialApp` with `MaterialApp.router`:

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/router.dart';
import 'app/theme.dart';

void main() {
  runApp(const ProviderScope(child: PhotosApp()));
}

class PhotosApp extends ConsumerWidget {
  const PhotosApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'Photos',
      theme: AppTheme.light,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
```

### First-Launch Flow

On first launch (no GCP config saved):
1. App opens to **Photos** tab (shows device gallery or permission request).
2. **Backed Up** tab shows "Set up cloud storage" prompt.
3. User navigates to **Settings**, enters config, tests connection, saves.
4. Returning to **Backed Up** tab now loads from GCS.

> No forced onboarding — the user can explore freely and configure when ready.

## Acceptance Criteria

- [ ] App launches to Photos tab
- [ ] Bottom nav has 3 tabs with correct icons and labels
- [ ] Tapping tabs switches views without transition animation
- [ ] Active tab is highlighted with Google Blue
- [ ] `GoRouter` URL state stays in sync with bottom nav
- [ ] `MaterialApp.router` uses `AppTheme.light`
- [ ] Debug banner is hidden
- [ ] `flutter analyze` passes
- [ ] `flutter build apk --debug` succeeds
