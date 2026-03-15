# Spec 08 — Settings Screen

## Goal
Build the settings screen where users enter their GCP connection details (project ID, bucket name) and import a service-account JSON key. Includes a "Test Connection" button to validate.

## Depends On
- Spec 02 (theme)
- Spec 03 (`GcpConfig` model, `gcpConfigProvider`)
- Spec 04 (`GcpStorageService.testConnection()`)

## Files to Create/Modify

### [NEW] `lib/screens/settings_screen.dart`

### UI Layout

```
┌──────────────────────────────┐
│  ← Settings                  │  ← AppBar
├──────────────────────────────┤
│                              │
│  🔧 GCP Configuration       │  ← Section header
│                              │
│  ┌──────────────────────┐    │
│  │ Project ID            │   │  ← TextField
│  └──────────────────────┘    │
│                              │
│  ┌──────────────────────┐    │
│  │ Bucket Name           │   │  ← TextField
│  └──────────────────────┘    │
│                              │
│  ┌──────────────────────┐    │
│  │ 📎 Import JSON Key    │   │  ← FilePicker button
│  │    key-file.json  ✓   │   │  ← Shows filename when imported
│  └──────────────────────┘    │
│                              │
│  ┌──────────────────────┐    │
│  │   Test Connection     │   │  ← OutlinedButton
│  └──────────────────────┘    │
│                              │
│  ┌──────────────────────┐    │
│  │   Save Configuration  │   │  ← ElevatedButton (primary)
│  └──────────────────────┘    │
│                              │
│  ── Connection Status ──     │
│  ✅ Connected (or ❌ error)  │
│                              │
└──────────────────────────────┘
```

### Behavior

| Action | Effect |
|--------|--------|
| Tap "Import JSON Key" | Opens `file_picker` filtered to `.json` files. Reads file contents into `serviceAccountJson`. Shows filename with ✓ icon. |
| Tap "Test Connection" | Creates a temporary `GcpStorageService`, calls `testConnection()`. Shows `CircularProgressIndicator` during test. Displays success (✅) or error message (❌ with details). |
| Tap "Save Configuration" | Validates all fields non-empty → saves via `gcpConfigProvider.save()` → shows SnackBar "Configuration saved". Disabled if fields empty. |
| On screen load | Pre-fills fields from existing `gcpConfigProvider` state if available. |

### [NEW] `lib/widgets/connection_form.dart`

Extracted form widget containing the text fields and import button. Accepts callbacks for `onSave` and `onTest`.

```dart
class ConnectionForm extends StatefulWidget {
  final GcpConfig? initialConfig;
  final Future<void> Function(GcpConfig config) onSave;
  final Future<bool> Function(GcpConfig config) onTest;

  const ConnectionForm({ ... });
}
```

### Validation Rules

- **Project ID**: non-empty, alphanumeric + hyphens
- **Bucket Name**: non-empty, lowercase alphanumeric + hyphens + dots, 3-63 chars
- **JSON Key**: must be valid JSON containing `"type": "service_account"`

### Error States

- JSON file not valid JSON → "Invalid file — must be a JSON service account key"
- Test connection fails → Show the `GcpStorageException.message`
- Save without all fields → Show inline validation errors

## Acceptance Criteria

- [ ] All three fields render with proper labels and validation
- [ ] File picker opens filtered to `.json`, imported filename shown
- [ ] "Test Connection" shows spinner, then ✅ or ❌
- [ ] "Save" persists config to shared_preferences
- [ ] On re-open, fields are pre-filled from saved config
- [ ] Theme matches Google Photos style (white bg, blue primary)
- [ ] `flutter analyze` passes
