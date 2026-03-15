# Spec 04 — GCP Cloud Storage Service

## Goal
Create a service that authenticates with GCP using a service-account JSON key and performs Cloud Storage operations (upload, list, download) via the JSON API. **No backend required** — the app talks directly to GCS.

## Depends On
- Spec 01 (dependencies: `googleapis_auth`, `http`)
- Spec 03 (`GcpConfig` model)

## Files to Create

### [NEW] `lib/services/gcp_storage_service.dart`

### Public API

```dart
class GcpStorageService {
  GcpStorageService(GcpConfig config);

  /// Authenticate using the service-account JSON key.
  /// Creates an auto-refreshing HTTP client scoped to Cloud Storage.
  Future<void> authenticate();

  /// Validate that the bucket exists and credentials work.
  /// Calls GET /storage/v1/b/{bucket}
  /// Returns true on 200, throws on error.
  Future<bool> testConnection();

  /// Upload bytes to a given object path.
  /// Uses resumable upload: POST /upload/storage/v1/b/{bucket}/o?uploadType=resumable
  /// [objectPath] e.g. "photos/20240315_123456_IMG001.jpg"
  /// [bytes] raw file bytes
  /// [contentType] e.g. "image/jpeg"
  /// Returns the uploaded object's public URL or object name.
  Future<String> uploadObject({
    required String objectPath,
    required List<int> bytes,
    String contentType = 'image/jpeg',
  });

  /// List objects under a prefix.
  /// GET /storage/v1/b/{bucket}/o?prefix={prefix}
  /// Returns list of object names.
  Future<List<GcsObject>> listObjects(String prefix);

  /// Download object bytes.
  /// GET /storage/v1/b/{bucket}/o/{object}?alt=media
  Future<List<int>> downloadObject(String objectPath);

  /// Generate a short-lived signed URL for an object (for use with cached_network_image).
  /// Valid for 1 hour.
  Future<String> getSignedUrl(String objectPath);

  /// Dispose the HTTP client.
  void dispose();
}
```

### Supporting Model

```dart
class GcsObject {
  final String name;       // Full object path e.g. "thumbnails/img001.jpg"
  final String bucket;
  final int size;
  final DateTime updated;

  GcsObject({ ... });

  factory GcsObject.fromJson(Map<String, dynamic> json);
}
```

### Authentication Details

```dart
// Inside authenticate():
final credentials = ServiceAccountCredentials.fromJson(
  jsonDecode(config.serviceAccountJson),
);
final scopes = [StorageApi.devstorageFullControlScope];
// Scope: "https://www.googleapis.com/auth/devstorage.full_control"
_client = await clientViaServiceAccount(credentials, scopes);
```

Use `googleapis_auth` for auth and the plain `http` package `_client` for all subsequent API calls to `https://storage.googleapis.com/storage/v1/...`.

### Error Handling

- Wrap all API calls in try/catch.
- Throw custom `GcpStorageException` with:
  - `statusCode`
  - `message`
  - `objectPath` (if applicable)
- Common errors to handle:
  - 401 → "Invalid credentials"
  - 403 → "Access denied — check bucket IAM"
  - 404 → "Bucket not found"
  - 409 → "Object already exists" (optional: overwrite)

### Riverpod Provider

```dart
// lib/providers/ — or co-locate in this file
final gcpStorageServiceProvider = Provider<GcpStorageService?>((ref) {
  final config = ref.watch(gcpConfigProvider);
  if (config == null) return null;
  return GcpStorageService(config);
});
```

## Acceptance Criteria

- [ ] `authenticate()` successfully creates an auth client from a valid service-account JSON
- [ ] `testConnection()` returns `true` for a valid bucket
- [ ] `uploadObject()` uploads a file and it appears in the GCS bucket
- [ ] `listObjects('thumbnails/')` returns objects with that prefix
- [ ] `downloadObject()` returns the correct bytes
- [ ] Invalid credentials throw `GcpStorageException` with status 401
- [ ] `flutter analyze` passes
