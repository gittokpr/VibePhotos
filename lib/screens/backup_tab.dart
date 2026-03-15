import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../models/photo_item.dart';
import '../providers/gallery_provider.dart';
import '../services/gcp_storage_service.dart';
import '../widgets/photo_grid.dart';

// ---------------------------------------------------------------------------
// Backed-up photos provider
// ---------------------------------------------------------------------------

final backedUpPhotosProvider = FutureProvider<List<PhotoItem>>((ref) async {
  final storage = ref.watch(gcpStorageServiceProvider);
  if (storage == null) return [];

  await storage.authenticate();
  final objects = await storage.listObjects('thumbnails/');

  return objects.map((obj) {
    final name = obj.name.split('/').last;
    DateTime date;
    try {
      final dateStr = name.substring(0, 15); // "20240315_143022"
      date = DateFormat('yyyyMMdd_HHmmss').parse(dateStr);
    } catch (_) {
      date = obj.updated;
    }

    return PhotoItem(
      id: obj.name,
      name: name,
      createdAt: date,
      source: PhotoSource.cloud,
      thumbnailUrl: null,
    );
  }).toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
});

// Group backed-up photos by date
final _groupedBackedUpProvider = Provider<Map<String, List<PhotoItem>>>((ref) {
  final photos = ref.watch(backedUpPhotosProvider).valueOrNull ?? [];
  return groupByDate(photos);
});

// ---------------------------------------------------------------------------
// BackupTab
// ---------------------------------------------------------------------------

class BackupTab extends ConsumerWidget {
  const BackupTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storageService = ref.watch(gcpStorageServiceProvider);
    final backedUpAsync = ref.watch(backedUpPhotosProvider);
    final groupedPhotos = ref.watch(_groupedBackedUpProvider);

    // Not configured state
    if (storageService == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Backed Up')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.cloud_off, size: 64, color: Colors.grey[400]),
                const SizedBox(height: 16),
                const Text(
                  'Set up your cloud storage\nto see backed-up photos',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                TextButton(
                  onPressed: () => context.go('/settings'),
                  child: const Text('Go to Settings'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Backed Up')),
      body: backedUpAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline,
                    size: 48, color: Theme.of(context).colorScheme.error),
                const SizedBox(height: 16),
                Text(
                  'Could not load backed-up photos.\n$error',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () => ref.invalidate(backedUpPhotosProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (photos) {
          if (photos.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.photo_camera_outlined,
                      size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('No photos backed up yet.'),
                  SizedBox(height: 4),
                  Text(
                    'Select photos from the Photos tab.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(backedUpPhotosProvider);
              // Wait for the provider to complete
              await ref.read(backedUpPhotosProvider.future);
            },
            child: PhotoGrid(
              groupedPhotos: groupedPhotos,
              thumbnailBuilder: (photo) => _CloudThumbnail(
                storageService: storageService,
                objectPath: photo.id,
              ),
              onTap: (photo) {
                // Full-screen view placeholder for MVP
              },
              onLongPress: (photo) {},
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Cloud Thumbnail Widget — downloads thumbnail bytes from GCS
// ---------------------------------------------------------------------------

class _CloudThumbnail extends StatefulWidget {
  final GcpStorageService storageService;
  final String objectPath;

  const _CloudThumbnail({
    required this.storageService,
    required this.objectPath,
  });

  @override
  State<_CloudThumbnail> createState() => _CloudThumbnailState();
}

class _CloudThumbnailState extends State<_CloudThumbnail> {
  Uint8List? _bytes;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadThumbnail();
  }

  Future<void> _loadThumbnail() async {
    try {
      final bytes = await widget.storageService.downloadObject(
        widget.objectPath,
      );
      if (mounted) {
        setState(() {
          _bytes = Uint8List.fromList(bytes);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
      }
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
