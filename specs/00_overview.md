# Google Photos App — Spec Overview

A Flutter app that mirrors the Google Photos UI but backs up photos to the user's own **GCP Cloud Storage bucket** — no backend server.

## Spec Documents (Implementation Order)

| # | Spec | Description | Depends On |
|---|------|-------------|------------|
| 01 | [Project Setup](./01_project_setup.md) | Flutter project init, folder structure, dependencies | — |
| 02 | [Theme & Design System](./02_theme_and_design.md) | Google Photos-inspired theme, colors, typography | 01 |
| 03 | [Models & Data Layer](./03_models_and_data.md) | Data classes for GCP config, photo items, persistence | 01 |
| 04 | [GCP Storage Service](./04_gcp_storage_service.md) | Auth & Cloud Storage API wrapper (upload/list/download) | 01, 03 |
| 05 | [Device Photo Access](./05_device_photo_access.md) | Read device gallery, permissions, date grouping | 01, 03 |
| 06 | [Thumbnail Service](./06_thumbnail_service.md) | On-device image resize for preview generation | 01 |
| 07 | [Backup Service](./07_backup_service.md) | Orchestrates select → resize → upload flow | 04, 05, 06 |
| 08 | [Settings Screen](./08_settings_screen.md) | GCP config entry, JSON key import, connection test | 02, 03, 04 |
| 09 | [Photos Tab](./09_photos_tab.md) | Device photo grid with multi-select & backup FAB | 02, 05, 07 |
| 10 | [Backup Tab](./10_backup_tab.md) | Backed-up photos grid loaded from GCP thumbnails | 02, 04 |
| 11 | [Home Screen & Navigation](./11_home_and_navigation.md) | Bottom nav, routing, app shell | 08, 09, 10 |

## Architecture Diagram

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

## Tech Stack

- **Flutter 3.x** with Material 3
- **Riverpod** for state management
- **GoRouter** for navigation
- **photo_manager** for device gallery
- **googleapis_auth** + `http` for GCP API
- **image** (dart) for thumbnail resize

## Agent Instructions

Each spec is **self-contained** — it lists the exact files to create/modify, the public API surface, input/output contracts, and acceptance criteria. Implement them in dependency order (or in parallel where no dependency exists).
