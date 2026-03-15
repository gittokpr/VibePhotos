# Spec 09 — Photos Tab (Device Gallery)

## Goal
Build a Google Photos-style grid showing device photos grouped by date. Supports long-press multi-select and a "Back Up" FAB that triggers the backup flow.

## Depends On
- Spec 02 (theme)
- Spec 05 (`galleryProvider`, `groupedGalleryProvider`)
- Spec 07 (`backupStateProvider`)

## Files to Create/Modify

### [NEW] `lib/screens/photos_tab.dart`

### UI Layout

```
┌──────────────────────────────────┐
│  Photos         🔍  👤           │  ← AppBar (search decorative, avatar)
├──────────────────────────────────┤
│  Today                           │  ← Date header (sticky)
│  ┌─────┬─────┬─────┐            │
│  │     │     │     │            │  ← 3-column grid
│  │ 📷  │ 📷  │ 📷  │            │
│  │     │     │     │            │
│  ├─────┼─────┼─────┤            │
│  │ 📷  │ 📷  │     │            │
│  └─────┴─────┴─────┘            │
│                                  │
│  Yesterday                       │  ← Date header
│  ┌─────┬─────┬─────┐            │
│  │ 📷  │ 📷  │ 📷  │            │
│  ...                             │
│                                  │
│                     ┌──────────┐ │
│                     │ Back Up  │ │  ← FAB (visible when selected)
│                     │   (3)    │ │
│                     └──────────┘ │
└──────────────────────────────────┘
```

### Multi-Select Mode

```
Normal Mode:
  - Tap photo → full-screen preview (Hero animation)
  - Long-press photo → enter selection mode, select that photo

Selection Mode:
  - AppBar changes: shows "N selected" + close (✕) button
  - Tap photo → toggle selection
  - Selected photos show circular blue check overlay (top-left)
  - FAB appears: "Back Up (N)" with cloud-upload icon
  - Tap ✕ → exit selection mode, clear selection
```

### [NEW] `lib/widgets/photo_grid.dart`

Reusable widget for both Photos tab and Backup tab.

```dart
class PhotoGrid extends StatelessWidget {
  /// Grouped photos: key = date label, value = photos in that group
  final Map<String, List<PhotoItem>> groupedPhotos;

  /// Currently selected photo IDs (empty = no selection mode)
  final Set<String> selectedIds;

  /// How to build each tile's image
  final Widget Function(PhotoItem photo) thumbnailBuilder;

  /// Callbacks
  final void Function(PhotoItem photo) onTap;
  final void Function(PhotoItem photo) onLongPress;

  /// Grid config
  final int crossAxisCount; // default: 3
  final double spacing;     // default: 2.0

  const PhotoGrid({ ... });
}
```

Implementation: `CustomScrollView` with alternating `SliverToBoxAdapter` (date headers) and `SliverGrid` (photo tiles).

### [NEW] `lib/widgets/photo_tile.dart`

```dart
class PhotoTile extends StatelessWidget {
  final PhotoItem photo;
  final Widget image;           // thumbnail widget
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const PhotoTile({ ... });
}
```

Visual spec:
- `ClipRRect` with 0 radius (edge-to-edge in grid)
- On selection: blue border (2px) + circular check icon (top-left, Google Blue bg, white check)
- `Hero` tag: `'photo_${photo.id}'`
- Ink splash on tap

### [NEW] `lib/widgets/backup_fab.dart`

```dart
class BackupFab extends StatelessWidget {
  final int selectedCount;
  final VoidCallback onPressed;

  const BackupFab({ ... });
}
```

- Extended FAB style: icon (cloud_upload) + label "Back Up (N)"
- Animated entry (scale transition) when `selectedCount > 0`
- Google Blue color from theme

### [NEW] `lib/widgets/progress_overlay.dart`

Full-screen semi-transparent overlay shown during backup:

```
┌──────────────────────────────┐
│ ░░░░░░░░░░░░░░░░░░░░░░░░░░░ │  ← dim background
│                              │
│      ┌──────────────┐        │
│      │  Backing Up   │       │
│      │  ████████░░░░ │       │  ← LinearProgressIndicator
│      │  3 of 5       │       │
│      │  IMG_1234.jpg │       │  ← current file name
│      └──────────────┘        │
│                              │
└──────────────────────────────┘
```

Shows `BackupProgress` data from `backupStateProvider`. Auto-dismisses on completion with a SnackBar result summary.

### State Management

```dart
// In photos_tab.dart — local state for selection
final _selectedIdsProvider = StateProvider<Set<String>>((ref) => {});

// Selection mode derived
final _isSelectionModeProvider = Provider<bool>((ref) {
  return ref.watch(_selectedIdsProvider).isNotEmpty;
});
```

## Acceptance Criteria

- [ ] Device photos render in a 3-column date-grouped grid
- [ ] Date headers show "Today", "Yesterday", or formatted date
- [ ] Long-press enters multi-select mode with blue check overlays
- [ ] Selected count shows in AppBar; ✕ clears selection
- [ ] FAB appears with count when photos are selected
- [ ] Tapping FAB triggers backup and shows progress overlay
- [ ] Progress overlay shows file name and progress bar
- [ ] Overlay dismisses with SnackBar on completion
- [ ] Scrolling is smooth (thumbnails loaded efficiently)
- [ ] `flutter analyze` passes
