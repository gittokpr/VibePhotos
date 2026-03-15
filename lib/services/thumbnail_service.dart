import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;

// ---------------------------------------------------------------------------
// ThumbnailService
// ---------------------------------------------------------------------------

class ThumbnailService {
  /// Generate a JPEG thumbnail from raw image bytes.
  ///
  /// [originalBytes] — the full-resolution image file bytes.
  /// [maxDimension] — longest side in pixels (default: 256).
  /// [quality] — JPEG quality 0-100 (default: 75).
  ///
  /// Returns compressed JPEG bytes as Uint8List.
  Future<Uint8List> generateThumbnail({
    required Uint8List originalBytes,
    int maxDimension = 256,
    int quality = 75,
  }) async {
    // Decode/resize on isolate to avoid blocking UI
    final thumbnail = await compute(
      _processImage,
      _ThumbnailParams(
        bytes: originalBytes,
        maxDimension: maxDimension,
        quality: quality,
      ),
    );
    return thumbnail;
  }

  static Uint8List _processImage(_ThumbnailParams params) {
    final original = img.decodeImage(params.bytes)!;

    // Resize maintaining aspect ratio
    final img.Image resized;
    if (original.width > original.height) {
      resized = img.copyResize(original, width: params.maxDimension);
    } else {
      resized = img.copyResize(original, height: params.maxDimension);
    }

    // Encode as JPEG
    return Uint8List.fromList(
      img.encodeJpg(resized, quality: params.quality),
    );
  }
}

// ---------------------------------------------------------------------------
// Supporting model for isolate communication
// ---------------------------------------------------------------------------

class _ThumbnailParams {
  final Uint8List bytes;
  final int maxDimension;
  final int quality;

  const _ThumbnailParams({
    required this.bytes,
    required this.maxDimension,
    required this.quality,
  });
}

// ---------------------------------------------------------------------------
// Riverpod Provider
// ---------------------------------------------------------------------------

final thumbnailServiceProvider = Provider((ref) => ThumbnailService());
