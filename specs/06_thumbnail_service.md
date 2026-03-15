# Spec 06 — Thumbnail Service

## Goal
Generate small preview images on-device from full-resolution photos. Thumbnails are uploaded alongside originals to the `thumbnails/` prefix in GCP for fast gallery loading.

## Depends On
- Spec 01 (dependencies: `image` package)

## Files to Create

### [NEW] `lib/services/thumbnail_service.dart`

### Public API

```dart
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
  });
}
```

### Implementation

```dart
import 'package:image/image.dart' as img;

class ThumbnailService {
  Future<Uint8List> generateThumbnail({
    required Uint8List originalBytes,
    int maxDimension = 256,
    int quality = 75,
  }) async {
    // Decode on isolate to avoid blocking UI
    final thumbnail = await compute(_processImage, _ThumbnailParams(
      bytes: originalBytes,
      maxDimension: maxDimension,
      quality: quality,
    ));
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
```

### Key Design Decisions

1. **`compute()` isolate** — Image decoding/resizing is CPU-intensive; running on a separate isolate prevents UI jank.
2. **JPEG output** — Always output JPEG regardless of input format (PNG, HEIC, etc.) for consistent small size.
3. **256 px default** — Good balance between quality and size (~15-30 KB per thumbnail).
4. **Aspect ratio preserved** — Resize based on longest side, never distort.

### Riverpod Provider

```dart
final thumbnailServiceProvider = Provider((ref) => ThumbnailService());
```

## Acceptance Criteria

- [ ] A 4000×3000 JPEG is resized to 256×192 (aspect ratio maintained)
- [ ] A 3000×4000 JPEG is resized to 192×256 (portrait)
- [ ] Output is always valid JPEG bytes
- [ ] Processing does not block the UI thread (uses `compute`)
- [ ] Output size is reasonable (~15-50 KB for typical photos)
- [ ] `flutter analyze` passes
