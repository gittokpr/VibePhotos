# Spec 05 — Device Photo Access

## Goal
Create a service and provider that reads photos from the device gallery, groups them by date, and handles runtime permissions. This powers the "Photos" tab.

## Depends On
- Spec 01 (dependencies: `photo_manager`, `permission_handler`)
- Spec 03 (`PhotoItem` model)

## Files to Create

### [NEW] `lib/services/photo_service.dart`

### Public API

```dart
class PhotoService {
  /// Request storage/photos permission.
  /// Returns true if granted.
  Future<bool> requestPermission();

  /// Check if permission is already granted.
  Future<bool> hasPermission();

  /// Fetch all images from the device gallery.
  /// Returns sorted by date descending (newest first).
  /// Uses photo_manager's AssetPathEntity (albums) and AssetEntity (photos).
  Future<List<PhotoItem>> getAllPhotos();

  /// Get a thumbnail for a device photo.
  /// Returns bytes suitable for display in a grid (200x200).
  Future<Uint8List?> getThumbnail(String assetId);

  /// Get the full-resolution original file for a device photo.
  Future<File?> getOriginalFile(String assetId);
}
```

### Implementation Notes

```dart
// Permission request
final PermissionState ps = await PhotoManager.requestPermissionExtend();
if (!ps.isAuth) { /* handle denied */ }

// Fetch all image assets
final List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
  type: RequestType.image,
);

// "Recent" album contains all photos
final AssetPathEntity recentAlbum = albums.firstWhere(
  (a) => a.isAll,
  orElse: () => albums.first,
);

final int count = await recentAlbum.assetCountAsync;
final List<AssetEntity> assets = await recentAlbum.getAssetListRange(
  start: 0,
  end: count,
);

// Convert to PhotoItem
return assets.map((a) => PhotoItem(
  id: a.id,
  name: a.title ?? 'Unknown',
  createdAt: a.createDateTime,
  source: PhotoSource.device,
  localPath: null, // resolved lazily via getOriginalFile
)).toList()
  ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
```

### Date Grouping Utility

Provide a helper function (or extension) to group photos by date for the grid:

```dart
/// Groups photos by date string (e.g. "Today", "Yesterday", "March 12, 2024")
Map<String, List<PhotoItem>> groupByDate(List<PhotoItem> photos) {
  // Use intl package for formatting
  // Group logic:
  //   - Today → "Today"
  //   - Yesterday → "Yesterday"
  //   - This year → "Month Day" (e.g. "March 12")
  //   - Older → "Month Day, Year" (e.g. "March 12, 2023")
}
```

### Riverpod Provider

```dart
final photoServiceProvider = Provider((ref) => PhotoService());

final galleryProvider = FutureProvider<List<PhotoItem>>((ref) async {
  final service = ref.read(photoServiceProvider);
  final hasPermission = await service.requestPermission();
  if (!hasPermission) return [];
  return service.getAllPhotos();
});

final groupedGalleryProvider = Provider<Map<String, List<PhotoItem>>>((ref) {
  final photos = ref.watch(galleryProvider).valueOrNull ?? [];
  return groupByDate(photos);
});
```

## Acceptance Criteria

- [ ] Permission dialog shows on first launch; subsequent launches skip it
- [ ] `getAllPhotos()` returns all device images sorted newest-first
- [ ] `getThumbnail()` returns displayable bytes for any asset
- [ ] `getOriginalFile()` returns the full-res `File` object
- [ ] `groupByDate()` correctly labels "Today", "Yesterday", and date strings
- [ ] `galleryProvider` exposes an async list of `PhotoItem`s
- [ ] Works on Android 10+ (scoped storage)
- [ ] `flutter analyze` passes
