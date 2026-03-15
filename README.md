# Google Photos Clone (GCP Direct Backup)

A Flutter application that mirrors the Google Photos UI but backs up your photos directly to your own **Google Cloud Platform (GCP) Cloud Storage bucket**. It operates completely serverless, with no intermediate backend.

## Features

- **Google Photos-Inspired UI**: Familiar design with a clean, Material 3-based interface.
- **Local Device Gallery**: View and select photos directly from your device using `photo_manager`.
- **Direct-to-GCP Backup**: Seamlessly upload original photos and their thumbnails directly to your own GCP bucket.
- **On-Device Thumbnail Generation**: Resizes images locally before upload to save bandwidth and enable fast loading from the cloud.
- **In-App GCP Configuration**: Easily configure your GCP access by importing a service account JSON key in the settings screen.
- **Cloud Gallery**: View your backed-up photos pulled straight from your GCP Cloud Storage bucket.

## Architecture

The app uses a direct-to-cloud approach without a backend server, utilizing the device's compute power for thumbnail generation and direct uploads.

```mermaid
graph LR
    subgraph Device
        A[Photo Gallery] -->|select| B[Backup Service]
        B -->|resize| C[Thumbnail Service]
        B -->|upload original| D[GCP Cloud Storage]
        C -->|upload thumb| D
    end
    subgraph GCP Bucket
        D --> E["photos/ prefix"]
        D --> F["thumbnails/ prefix"]
    end
    F -->|download| G[Backed-Up Gallery UI]
```

### Tech Stack

- **Framework**: Flutter 3.x (Material 3)
- **State Management**: Riverpod
- **Routing**: GoRouter
- **Device Gallery Access**: photo_manager
- **GCP Integration**: googleapis_auth + http
- **Image Processing**: image (Dart library for thumbnail resizing)

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.11.1 or later.
- An Android device/emulator (minSdkVersion 21, compileSdkVersion 34).
- A Google Cloud Platform (GCP) project with Cloud Storage enabled and a Service Account JSON key with Storage Object Admin permissions.

### Setup and Installation

1. **Clone the repository** (or download the project files).
2. **Navigate to the project directory**:
   ```bash
   cd photos
   ```
3. **Get Flutter dependencies**:
   ```bash
   flutter pub get
   ```
4. **Run the application**:
   ```bash
   flutter run
   ```

## How It Works

1. **Configure GCP**: Start by going to the Settings screen in the app. Enter your GCP Project ID, Bucket Name, and paste the contents of your Service Account JSON key to test and save the connection.
2. **View Photos**: The "Photos" tab reads your device gallery using `photo_manager`, grouping them by date.
3. **Backup Mode**: Long-press any photo to enter multi-select mode, select the photos you want to safeguard, and hit the Backup FAB (Floating Action Button).
4. **Thumbnail Generation & Upload**: The `BackupService` coordinates the process. It uses `ThumbnailService` to create a lightweight preview of each image locally, then uses `GcpStorageService` to upload both the high-resolution original (to the `photos/` prefix) and the thumbnail (to the `thumbnails/` prefix) in your configured GCP bucket.
5. **View Cloud Photos**: The "Backed Up" tab displays your cloud photos by quickly fetching the thumbnails from your GCP bucket.
