# AGENTS.md — Photos (Flutter)

## Project Overview

**Photos** is a Flutter app that backs up device photos to the user's own **GCP Cloud Storage bucket** — no backend server. It mirrors the Google Photos UI with Material 3 theming.

- **Package name**: `photos`
- **Platforms**: Android, iOS, Linux, macOS, Windows, Web
- **Dart SDK**: ^3.11.1
- **Branch**: `main`

## Architecture

### State Management
- **Riverpod** (`flutter_riverpod`) for all state — `Provider`, `StateProvider`, `StateNotifierProvider`, `FutureProvider`
- `ProviderScope` wraps the app in `main.dart`
- No `ChangeNotifier` or `ValueNotifier` — Riverpod is the sole state solution

### Navigation
- **GoRouter** with a single `ShellRoute` wrapping three tabs
- Shell: `HomeScreen` renders the bottom nav and hosts the child widget
- Routes: `/photos` → `PhotosTab`, `/backup` → `BackupTab`, `/settings` → `SettingsScreen`

### Layer Structure (lib/)
```
lib/
  app/
    router.dart          # GoRouter setup with ShellRoute
    theme.dart           # AppTheme.light — Google Photos-inspired M3 theme
  models/
    photo_item.dart      # PhotoItem enum+class (device vs cloud source)
    gcp_config.dart      # GcpConfig (projectId, bucketName, serviceAccountJson)
  providers/
    gcp_config_provider.dart   # GcpConfigNotifier — persistent via SharedPreferences
    gallery_provider.dart      # galleryProvider (FutureProvider), groupedGalleryProvider
    backup_provider.dart       # BackupNotifier (StateNotifier) — idle/running/completed/error
  screens/
    home_screen.dart      # Shell with BottomNavigationBar (3 items)
    photos_tab.dart       # Device photo grid, multi-select, refresh, backup FAB
    backup_tab.dart       # Backed-up photos from GCS thumbnails
    settings_screen.dart  # GCP config form with JSON import + connection test
  services/
    photo_service.dart         # Wraps photo_manager — permission, fetch, thumbnails
    gcp_storage_service.dart   # Direct GCS REST API — auth, upload, list, download, signed URLs
    backup_service.dart        # Orchestrates: read → resize → upload original + thumbnail
    thumbnail_service.dart     # Image resize via `image` package on compute isolate
  widgets/
    photo_grid.dart       # Sliver grid with date-grouped headers
    photo_tile.dart       # Single tile with selection overlay
    backup_fab.dart       # Animated FAB for "Back Up (N)"
    progress_overlay.dart  # Full-screen overlay with progress bar during backup
    connection_form.dart  # Form for GCP config (project, bucket, JSON key import)
```

### GCP Storage
- Direct REST API calls to `storage.googleapis.com` — **no** `googleapis` SDK
- Auth via `googleapis_auth` service-account credentials with auto-refreshing HTTP client
- Resumable uploads for originals and thumbnails
- Object paths: `photos/{timestamp}_{name}` and `thumbnails/{timestamp}_{name}`

### Key Dependencies
| Package | Purpose |
|---------|---------|
| `flutter_riverpod` | State management |
| `go_router` | Declarative routing |
| `photo_manager` | Device gallery access |
| `googleapis_auth` | OAuth2 service account auth |
| `http` | REST API client |
| `image` | Thumbnail resize (on compute isolate) |
| `shared_preferences` | Persist GCP config |
| `cached_network_image` | Cloud image caching |
| `permission_handler` | Runtime permissions |
| `file_picker` | JSON key file import |
| `intl` | Date formatting |
| `path_provider` | Temp file paths |

## Coding Conventions

- No `print()` — the project uses no logging framework; errors propagate as exceptions
- `//---- Section Name ----` dividers for logical sections within files
- Riverpod providers: suffix `Provider` (e.g., `galleryProvider`, `backupStateProvider`)
- Services: plain classes with a matching Riverpod `Provider` at the bottom of the file
- Error handling: exceptions propagate to UI which shows error state with retry
- No `BuildContext` in services — keep them pure
- `WidgetRef` access uses `ref.watch()` for reactive, `ref.read()` for one-shot

## Build & Run

```bash
flutter pub get          # Install dependencies
flutter run              # Run on connected device/emulator
flutter analyze          # Lint check (uses flutter_lints)
flutter test             # Run tests (currently no tests written)
```

## Specs

Full spec documents live in `specs/` — they are self-contained with exact file-level instructions:
- `specs/00_overview.md` — Master index with architecture diagram
- `specs/01_project_setup.md` through `specs/11_home_and_navigation.md`

## Current State

All 11 specs are implemented. The app has no test coverage — `flutter_test` is a dev dependency but no tests exist. Areas of note:
- Settings search icon is a no-op placeholder
- Photo tap-to-preview (full-screen view) is a placeholder
- Long-press on cloud thumbnails is a no-op
- Thumbnails for cloud photos re-download on every grid rebuild (no local caching)
