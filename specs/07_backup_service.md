# Spec 07 — Backup Service

## Goal
Orchestrate the manual backup flow: take selected device photos, generate thumbnails, and upload both originals and thumbnails to GCP Cloud Storage. Track progress and errors.

## Depends On
- Spec 04 (`GcpStorageService` — upload)
- Spec 05 (`PhotoService` — get original file)
- Spec 06 (`ThumbnailService` — generate thumbnail)

## Files to Create

### [NEW] `lib/services/backup_service.dart`

### Public API

```dart
class BackupService {
  BackupService({
    required GcpStorageService storageService,
    required PhotoService photoService,
    required ThumbnailService thumbnailService,
  });

  /// Back up a list of selected photos.
  /// Emits progress via [onProgress] callback.
  /// Returns a BackupResult with success/failure counts.
  Future<BackupResult> backupPhotos({
    required List<PhotoItem> photos,
    required void Function(BackupProgress) onProgress,
  });
}
```

### Backup Flow (per photo)

```
1. Read original file bytes via PhotoService.getOriginalFile(photo.id)
2. Generate object name:  "photos/{yyyyMMdd_HHmmss}_{original_filename}"
3. Upload original to GCS via GcpStorageService.uploadObject()
4. Generate thumbnail via ThumbnailService.generateThumbnail()
5. Upload thumbnail to GCS at "thumbnails/{same_name}"
6. Update progress
7. If any step fails, record error but continue with next photo
```

### Supporting Models

```dart
class BackupProgress {
  final int total;
  final int completed;
  final int failed;
  final String currentFileName;
  final double percentage; // 0.0 to 1.0

  const BackupProgress({ ... });
}

class BackupResult {
  final int total;
  final int succeeded;
  final int failed;
  final List<BackupError> errors;
  final Duration duration;

  const BackupResult({ ... });

  bool get isFullSuccess => failed == 0;
}

class BackupError {
  final String fileName;
  final String errorMessage;

  const BackupError({ ... });
}
```

### Riverpod Provider

```dart
/// Holds the current backup state
final backupStateProvider = StateNotifierProvider<BackupNotifier, BackupState>(
  (ref) => BackupNotifier(ref),
);

enum BackupStatus { idle, running, completed, error }

class BackupState {
  final BackupStatus status;
  final BackupProgress? progress;
  final BackupResult? result;

  const BackupState({
    this.status = BackupStatus.idle,
    this.progress,
    this.result,
  });
}

class BackupNotifier extends StateNotifier<BackupState> {
  final Ref _ref;
  BackupNotifier(this._ref) : super(const BackupState());

  Future<void> startBackup(List<PhotoItem> photos) async {
    state = BackupState(status: BackupStatus.running);

    final service = BackupService(
      storageService: _ref.read(gcpStorageServiceProvider)!,
      photoService: _ref.read(photoServiceProvider),
      thumbnailService: _ref.read(thumbnailServiceProvider),
    );

    final result = await service.backupPhotos(
      photos: photos,
      onProgress: (progress) {
        state = BackupState(
          status: BackupStatus.running,
          progress: progress,
        );
      },
    );

    state = BackupState(
      status: result.isFullSuccess ? BackupStatus.completed : BackupStatus.error,
      result: result,
    );
  }

  void reset() => state = const BackupState();
}
```

### Object Naming Convention

```
photos/20240315_143022_IMG_1234.jpg       ← original
thumbnails/20240315_143022_IMG_1234.jpg   ← 256px preview
```

Timestamp prefix ensures uniqueness and natural chronological ordering in the bucket.

## Acceptance Criteria

- [ ] Selecting 3 photos and backing up uploads 6 objects (3 originals + 3 thumbnails)
- [ ] Progress callback fires after each photo with correct counts
- [ ] If one photo fails, remaining photos still upload
- [ ] `BackupResult` accurately reports succeeded/failed counts
- [ ] Object names follow the `{prefix}/{timestamp}_{filename}` convention
- [ ] `BackupNotifier` transitions through `idle → running → completed`
- [ ] `flutter analyze` passes
