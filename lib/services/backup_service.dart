import 'dart:typed_data';

import 'package:intl/intl.dart';

import '../models/photo_item.dart';
import '../services/gcp_storage_service.dart';
import '../services/photo_service.dart';
import '../services/thumbnail_service.dart';

// ---------------------------------------------------------------------------
// Supporting Models
// ---------------------------------------------------------------------------

class BackupProgress {
  final int total;
  final int completed;
  final int failed;
  final String currentFileName;
  final double percentage; // 0.0 to 1.0

  const BackupProgress({
    required this.total,
    required this.completed,
    required this.failed,
    required this.currentFileName,
    required this.percentage,
  });
}

class BackupResult {
  final int total;
  final int succeeded;
  final int failed;
  final List<BackupError> errors;
  final Duration duration;

  const BackupResult({
    required this.total,
    required this.succeeded,
    required this.failed,
    required this.errors,
    required this.duration,
  });

  bool get isFullSuccess => failed == 0;
}

class BackupError {
  final String fileName;
  final String errorMessage;

  const BackupError({
    required this.fileName,
    required this.errorMessage,
  });
}

// ---------------------------------------------------------------------------
// BackupService
// ---------------------------------------------------------------------------

class BackupService {
  final GcpStorageService storageService;
  final PhotoService photoService;
  final ThumbnailService thumbnailService;

  BackupService({
    required this.storageService,
    required this.photoService,
    required this.thumbnailService,
  });

  /// Back up a list of selected photos.
  /// Emits progress via [onProgress] callback.
  /// Returns a BackupResult with success/failure counts.
  Future<BackupResult> backupPhotos({
    required List<PhotoItem> photos,
    required void Function(BackupProgress) onProgress,
  }) async {
    final stopwatch = Stopwatch()..start();
    final errors = <BackupError>[];
    int completed = 0;
    int failed = 0;
    final dateFormat = DateFormat('yyyyMMdd_HHmmss');

    for (final photo in photos) {
      onProgress(BackupProgress(
        total: photos.length,
        completed: completed,
        failed: failed,
        currentFileName: photo.name,
        percentage: photos.isEmpty ? 0 : completed / photos.length,
      ));

      try {
        // Step 1: Read original file bytes
        final file = await photoService.getOriginalFile(photo.id);
        if (file == null) {
          throw Exception('Could not read file for ${photo.name}');
        }
        final bytes = await file.readAsBytes();

        // Step 2: Generate object name
        final timestamp = dateFormat.format(photo.createdAt);
        final objectName = '${timestamp}_${photo.name}';

        // Step 3: Upload original
        await storageService.uploadObject(
          objectPath: 'photos/$objectName',
          bytes: bytes,
          contentType: 'image/jpeg',
        );

        // Step 4: Generate thumbnail
        final thumbnailBytes = await thumbnailService.generateThumbnail(
          originalBytes: Uint8List.fromList(bytes),
        );

        // Step 5: Upload thumbnail
        await storageService.uploadObject(
          objectPath: 'thumbnails/$objectName',
          bytes: thumbnailBytes,
          contentType: 'image/jpeg',
        );

        completed++;
      } catch (e) {
        // Step 7: Record error but continue with next photo
        failed++;
        errors.add(BackupError(
          fileName: photo.name,
          errorMessage: e.toString(),
        ));
      }
    }

    stopwatch.stop();

    // Final progress update
    onProgress(BackupProgress(
      total: photos.length,
      completed: completed,
      failed: failed,
      currentFileName: '',
      percentage: 1.0,
    ));

    return BackupResult(
      total: photos.length,
      succeeded: completed,
      failed: failed,
      errors: errors,
      duration: stopwatch.elapsed,
    );
  }
}
