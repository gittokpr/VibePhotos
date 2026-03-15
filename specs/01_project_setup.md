# Spec 01 — Project Setup

## Goal
Initialize the Flutter project, create the folder structure, and add all dependencies.

## Prerequisites
- Flutter SDK 3.x installed
- Android SDK configured

## Steps

### 1. Create Flutter Project

```bash
flutter create --org com.antigravity --project-name photos .
```

Run from `G:\Projects\antigravity\photos`.

### 2. Folder Structure

Create the following directory tree under `lib/`:

```
lib/
├── main.dart
├── app/
│   ├── router.dart
│   └── theme.dart
├── models/
│   ├── gcp_config.dart
│   └── photo_item.dart
├── services/
│   ├── gcp_storage_service.dart
│   ├── thumbnail_service.dart
│   ├── photo_service.dart
│   └── backup_service.dart
├── providers/
│   ├── gcp_config_provider.dart
│   ├── gallery_provider.dart
│   └── backup_provider.dart
├── screens/
│   ├── home_screen.dart
│   ├── photos_tab.dart
│   ├── backup_tab.dart
│   └── settings_screen.dart
├── widgets/
│   ├── photo_grid.dart
│   ├── photo_tile.dart
│   ├── backup_fab.dart
│   ├── connection_form.dart
│   └── progress_overlay.dart
```

Create placeholder files (empty Dart files with just a comment `// TODO: implement`) so imports don't break across specs.

### 3. Dependencies (`pubspec.yaml`)

Add these under `dependencies:`:

```yaml
dependencies:
  flutter:
    sdk: flutter
  flutter_riverpod: ^2.5.1
  go_router: ^14.2.0
  photo_manager: ^3.2.0
  googleapis_auth: ^1.6.0
  http: ^1.2.1
  image: ^4.2.0
  path_provider: ^2.1.3
  shared_preferences: ^2.2.3
  intl: ^0.19.0
  cached_network_image: ^3.3.1
  permission_handler: ^11.3.1
  file_picker: ^8.0.3
```

### 4. Android Permissions

In `android/app/src/main/AndroidManifest.xml`, add:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"/>
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>
```

### 5. Minimum SDK

In `android/app/build.gradle`, set:

```groovy
minSdkVersion 21
compileSdkVersion 34
```

### 6. `main.dart` — Minimal Entry Point

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  runApp(
    const ProviderScope(
      child: PhotosApp(),
    ),
  );
}

class PhotosApp extends StatelessWidget {
  const PhotosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Photos',
      theme: ThemeData(
        colorSchemeSeed: Colors.blue,
        useMaterial3: true,
      ),
      home: const Scaffold(
        body: Center(child: Text('Photos App')),
      ),
    );
  }
}
```

## Acceptance Criteria

- [ ] `flutter analyze` passes with no errors
- [ ] `flutter run` launches the app showing "Photos App" text
- [ ] All placeholder files exist in the correct directories
- [ ] All dependencies resolve (`flutter pub get` succeeds)
