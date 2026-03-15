import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/photo_item.dart';
import '../providers/gallery_provider.dart';
import '../services/backup_service.dart';
import '../services/gcp_storage_service.dart';
import '../services/thumbnail_service.dart';

// ---------------------------------------------------------------------------
// Backup State
// ---------------------------------------------------------------------------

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

// ---------------------------------------------------------------------------
// Backup Notifier
// ---------------------------------------------------------------------------

final backupStateProvider = StateNotifierProvider<BackupNotifier, BackupState>(
  (ref) => BackupNotifier(ref),
);

class BackupNotifier extends StateNotifier<BackupState> {
  final Ref _ref;

  BackupNotifier(this._ref) : super(const BackupState());

  Future<void> startBackup(List<PhotoItem> photos) async {
    state = const BackupState(status: BackupStatus.running);

    final storageService = _ref.read(gcpStorageServiceProvider);
    if (storageService == null) {
      state = BackupState(
        status: BackupStatus.error,
        result: BackupResult(
          total: photos.length,
          succeeded: 0,
          failed: photos.length,
          errors: [
            const BackupError(
              fileName: '',
              errorMessage: 'GCP connection not configured',
            ),
          ],
          duration: Duration.zero,
        ),
      );
      return;
    }

    final service = BackupService(
      storageService: storageService,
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
