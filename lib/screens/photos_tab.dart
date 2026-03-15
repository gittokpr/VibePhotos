import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/backup_provider.dart';
import '../providers/gallery_provider.dart';
import '../services/photo_service.dart';
import '../widgets/backup_fab.dart';
import '../widgets/photo_grid.dart';
import '../widgets/progress_overlay.dart';

// Local selection state
final _selectedIdsProvider = StateProvider<Set<String>>((ref) => {});

class PhotosTab extends ConsumerStatefulWidget {
  const PhotosTab({super.key});

  @override
  ConsumerState<PhotosTab> createState() => _PhotosTabState();
}

class _PhotosTabState extends ConsumerState<PhotosTab> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // User returned to the app (e.g. from camera), refresh the gallery
      ref.invalidate(galleryProvider);
    }
  }

  Future<void> _refreshGallery() async {
    // Invalidate the future provider and await the new future
    return await ref.refresh(galleryProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final galleryAsync = ref.watch(galleryProvider);
    final groupedPhotos = ref.watch(groupedGalleryProvider);
    final selectedIds = ref.watch(_selectedIdsProvider);
    final isSelectionMode = selectedIds.isNotEmpty;
    final backupState = ref.watch(backupStateProvider);
    final photoService = ref.read(photoServiceProvider);

    // Listen for backup completion
    ref.listen<BackupState>(backupStateProvider, (prev, next) {
      if (next.status == BackupStatus.completed ||
          next.status == BackupStatus.error) {
        // Clear selection
        ref.read(_selectedIdsProvider.notifier).state = {};

        // Show result snackbar
        final result = next.result;
        if (result != null && context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                result.isFullSuccess
                    ? 'Backed up ${result.succeeded} photos successfully'
                    : 'Backed up ${result.succeeded} of ${result.total} photos '
                        '(${result.failed} failed)',
              ),
            ),
          );
        }
        ref.read(backupStateProvider.notifier).reset();
      }
    });

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(
            title: isSelectionMode
                ? Text('${selectedIds.length} selected')
                : const Text('Photos'),
            leading: isSelectionMode
                ? IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      ref.read(_selectedIdsProvider.notifier).state = {};
                    },
                  )
                : null,
            actions: [
              if (!isSelectionMode) ...[
                IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () {},
                ),
              ],
            ],
          ),
          body: galleryAsync.when(
            loading: () =>
                const Center(child: CircularProgressIndicator()),
            error: (error, stack) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      'Could not load photos.\n$error',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onFocusChange: null,
                      onPressed: _refreshGallery,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
            data: (photos) {
              if (photos.isEmpty) {
                return RefreshIndicator(
                  onRefresh: _refreshGallery,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 100),
                      Icon(Icons.photo_library_outlined,
                          size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Center(child: Text('No photos found on this device')),
                    ],
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: _refreshGallery,
                child: PhotoGrid(
                  groupedPhotos: groupedPhotos,
                  selectedIds: selectedIds,
                  thumbnailBuilder: (photo) => _DeviceThumbnail(
                    photoService: photoService,
                    assetId: photo.id,
                  ),
                  onTap: (photo) {
                    if (isSelectionMode) {
                      final current = Set<String>.from(selectedIds);
                      if (current.contains(photo.id)) {
                        current.remove(photo.id);
                      } else {
                        current.add(photo.id);
                      }
                      ref.read(_selectedIdsProvider.notifier).state = current;
                    }
                    // Normal tap = preview (placeholder for now)
                  },
                  onLongPress: (photo) {
                    final current = Set<String>.from(selectedIds);
                    current.add(photo.id);
                    ref.read(_selectedIdsProvider.notifier).state = current;
                  },
                ),
              );
            },
          ),
          floatingActionButton: BackupFab(
            selectedCount: selectedIds.length,
            onPressed: () {
              final allPhotos = ref.read(galleryProvider).valueOrNull ?? [];
              final selected = allPhotos
                  .where((p) => selectedIds.contains(p.id))
                  .toList();
              ref.read(backupStateProvider.notifier).startBackup(selected);
            },
          ),
        ),

        // Progress overlay
        if (backupState.status == BackupStatus.running &&
            backupState.progress != null)
          ProgressOverlay(progress: backupState.progress!),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Device Thumbnail Widget — loads thumbnail bytes from PhotoService
// ---------------------------------------------------------------------------

class _DeviceThumbnail extends StatefulWidget {
  final PhotoService photoService;
  final String assetId;

  const _DeviceThumbnail({
    required this.photoService,
    required this.assetId,
  });

  @override
  State<_DeviceThumbnail> createState() => _DeviceThumbnailState();
}

class _DeviceThumbnailState extends State<_DeviceThumbnail> {
  Uint8List? _bytes;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  Future<void> _loadThumbnail() async {
    final bytes = await widget.photoService.getThumbnail(widget.assetId);
    if (mounted) {
      setState(() {
        _bytes = bytes;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Container(color: Colors.grey[200]);
    }
    if (_bytes == null) {
      return Container(
        color: Colors.grey[300],
        child: const Icon(Icons.broken_image, color: Colors.grey),
      );
    }
    return Image.memory(
      _bytes!,
      fit: BoxFit.cover,
      gaplessPlayback: true,
    );
  }
}
