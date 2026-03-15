# Feature Specification: Gallery Refresh & Pull-to-Refresh

## 1. Overview
The Photos tab displays pictures located on the user's device. Previously, the gallery list was loaded only once when the app started. If the user navigated away to take a new photograph and returned, the new image would not appear until the app was fully restarted.

This specification outlines two new mechanisms to keep the gallery up to date:
1. **Auto-refresh on Resume**: Automatically reloading the gallery when the app returns from the background.
2. **Pull-to-Refresh**: A manual user gesture to refresh the gallery.

## 2. Auto-refresh on Resume (App Lifecycle)

### 2.1 Behavior
When the user switches away from the Photos app (e.g., to open the Camera app) and then switches back, the app transitions from the `paused` lifecycle state to the `resumed` state. Upon entering the `resumed` state, the app will automatically request a fresh list of photos from the device so newly captured images immediately appear.

### 2.2 Implementation Details
- The `PhotosTab` widget must observe app lifecycle changes.
- It will mix in `WidgetsBindingObserver` and implement `didChangeAppLifecycleState`.
- When the state is `AppLifecycleState.resumed`, the `galleryProvider` will be invalidated using `ref.invalidate(galleryProvider)`, which triggers `PhotoService` to fetch the updated photo list.

## 3. Pull-to-Refresh

### 3.1 Behavior
While on the Photos tab, a user can manually drag down from the top of the photo grid to trigger a refresh. A standard Material refresh indicator (a spinning progress circle) will appear during the fetch and disappear once the updated images are displayed.

### 3.2 Implementation Details
- The custom scroll view containing the photo grid will be wrapped in a `RefreshIndicator` widget.
- The `onRefresh` callback will invalidate `galleryProvider` and await its new Future (`ref.refresh(galleryProvider.future)`).
- **Physics Constraint**: To ensure the pull-to-refresh drag works even when the device has very few photos (not enough to fill the screen), the list's scroll physics will be explicitly set to `AlwaysScrollableScrollPhysics`.

## 4. Dependencies
- Updates to `lib/screens/photos_tab.dart` (App lifecycle observer and RefreshIndicator).
- Updates to `lib/widgets/photo_grid.dart` (Adding AlwaysScrollableScrollPhysics).
- Updates to `lib/providers/gallery_provider.dart` (No major structural changes needed, just utilizing Riverpod's built-in invalidation).
