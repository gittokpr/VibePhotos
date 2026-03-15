# Spec 03 — Models & Data Layer

## Goal
Define the core data classes and local persistence for GCP configuration and photo metadata.

## Depends On
- Spec 01 (project exists)

## Files to Create

### [NEW] `lib/models/gcp_config.dart`

```dart
class GcpConfig {
  final String projectId;
  final String bucketName;
  final String serviceAccountJson; // Full JSON key contents

  const GcpConfig({
    required this.projectId,
    required this.bucketName,
    required this.serviceAccountJson,
  });

  bool get isValid =>
      projectId.isNotEmpty &&
      bucketName.isNotEmpty &&
      serviceAccountJson.isNotEmpty;

  // Serialization for shared_preferences
  Map<String, dynamic> toJson() => { ... };
  factory GcpConfig.fromJson(Map<String, dynamic> json) => ...;
}
```

**Key points:**
- `serviceAccountJson` stores the entire JSON key string (not a file path).
- `toJson` / `fromJson` for persistence via `shared_preferences`.

---

### [NEW] `lib/models/photo_item.dart`

```dart
enum PhotoSource { device, cloud }

class PhotoItem {
  final String id;            // AssetEntity.id (device) or GCS object name (cloud)
  final String name;          // Display filename
  final DateTime createdAt;   // Date taken / uploaded
  final PhotoSource source;
  final String? thumbnailUrl; // Signed URL for cloud thumbnails
  final String? localPath;    // File path for device photos

  const PhotoItem({ ... });
}
```

**Usage:**
- `PhotoSource.device` — returned by `photo_service`, displayed on Photos tab.
- `PhotoSource.cloud` — returned by `gcp_storage_service.listObjects('thumbnails/')`, displayed on Backup tab.

---

### [NEW] `lib/providers/gcp_config_provider.dart`

```dart
// Riverpod StateNotifier that wraps shared_preferences

final gcpConfigProvider = StateNotifierProvider<GcpConfigNotifier, GcpConfig?>(
  (ref) => GcpConfigNotifier(),
);

class GcpConfigNotifier extends StateNotifier<GcpConfig?> {
  GcpConfigNotifier() : super(null) { _load(); }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('gcp_config');
    if (json != null) {
      state = GcpConfig.fromJson(jsonDecode(json));
    }
  }

  Future<void> save(GcpConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('gcp_config', jsonEncode(config.toJson()));
    state = config;
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('gcp_config');
    state = null;
  }
}
```

## Acceptance Criteria

- [ ] `GcpConfig` round-trips through `toJson` / `fromJson` without data loss
- [ ] `GcpConfigNotifier` loads persisted config on init and exposes it via Riverpod
- [ ] `PhotoItem` can represent both device and cloud photos
- [ ] `flutter analyze` passes
