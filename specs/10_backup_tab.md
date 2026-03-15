# Spec 10 — Backup Tab (Cloud Gallery)

## Goal
Build a tab that shows photos already backed up to GCP by loading thumbnails from the `thumbnails/` prefix. Uses the same grid style as the Photos tab.

## Depends On
- Spec 02 (theme)
- Spec 04 (`GcpStorageService` — `listObjects`, `getSignedUrl` / `downloadObject`)

## Files to Create

### [NEW] `lib/screens/backup_tab.dart`

### UI Layout

```
┌──────────────────────────────────┐
│  Backed Up       🔍  👤          │  ← AppBar
├──────────────────────────────────┤
│                                  │
│  (if GCP not configured)         │
│  ┌──────────────────────┐        │
│  │  ☁️  Set up your     │       │
│  │  cloud storage to    │       │
│  │  see backed-up photos│       │
│  │                      │       │
│  │  [Go to Settings]    │       │  ← TextButton navigates to Settings
│  └──────────────────────┘        │
│                                  │
│  (if configured, loading)        │
│  ┌──────────────────────┐        │
│  │  ⏳ Loading...       │       │
│  └──────────────────────┘        │
│                                  │
│  (if configured, has photos)     │
│  March 15, 2024                  │  ← Date header (from object name timestamp)
│  ┌─────┬─────┬─────┐            │
│  │ 🖼  │ 🖼  │ 🖼  │            │  ← Thumbnails from GCS
│  ├─────┼─────┼─────┤            │
│  │ 🖼  │ 🖼  │     │            │
│  └─────┴─────┴─────┘            │
│                                  │
│  (if configured, empty)          │
│  ┌──────────────────────┐        │
│  │  📷  No photos       │       │
│  │  backed up yet.      │       │
│  │  Select photos from  │       │
│  │  the Photos tab.     │       │
│  └──────────────────────┘        │
│                                  │
└──────────────────────────────────┘
```

### Behavior

| State | Display |
|-------|---------|
| GCP not configured | Empty state with prompt to go to Settings |
| Loading thumbnails | `CircularProgressIndicator` centered |
| No backed-up photos | Empty state with guidance text |
| Has backed-up photos | Date-grouped grid using `PhotoGrid` widget |
| Tap a thumbnail | Full-screen view → download original from `photos/` prefix |

### Data Flow

```dart
final backedUpPhotosProvider = FutureProvider<List<PhotoItem>>((ref) async {
  final storage = ref.watch(gcpStorageServiceProvider);
  if (storage == null) return [];

  await storage.authenticate();
  final objects = await storage.listObjects('thumbnails/');

  return objects.map((obj) {
    // Parse timestamp from object name: "thumbnails/20240315_143022_IMG_1234.jpg"
    final name = obj.name.split('/').last;
    final dateStr = name.substring(0, 15); // "20240315_143022"
    final date = DateFormat('yyyyMMdd_HHmmss').parse(dateStr);

    return PhotoItem(
      id: obj.name,
      name: name,
      createdAt: date,
      source: PhotoSource.cloud,
      thumbnailUrl: null, // loaded via downloadObject or signedUrl
    );
  }).toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
});
```

### Thumbnail Loading

For each tile, load the thumbnail image:

```dart
// Option A: Download bytes and display with Image.memory
final bytes = await storageService.downloadObject(photo.id);
Image.memory(Uint8List.fromList(bytes));

// Option B: Use signed URLs with cached_network_image
final url = await storageService.getSignedUrl(photo.id);
CachedNetworkImage(imageUrl: url);
```

> Prefer **Option A** for simplicity in the MVP. Cache downloaded bytes locally in `path_provider`'s temp directory to avoid re-downloading.

### Pull-to-Refresh

Wrap the grid in a `RefreshIndicator` to re-fetch the object list from GCS.

## Acceptance Criteria

- [ ] Shows "not configured" state when no GCP config exists
- [ ] Shows loading spinner while fetching object list
- [ ] Shows empty state when bucket has no `thumbnails/` objects
- [ ] Displays thumbnails in a date-grouped grid (dates parsed from object names)
- [ ] Pull-to-refresh re-fetches the list
- [ ] Tapping a thumbnail opens a full-screen view (can be a placeholder for MVP)
- [ ] Grid reuses the `PhotoGrid` / `PhotoTile` widgets from Spec 09
- [ ] `flutter analyze` passes
