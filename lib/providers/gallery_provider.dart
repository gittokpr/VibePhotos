import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../models/photo_item.dart';
import '../services/photo_service.dart';

// ---------------------------------------------------------------------------
// Providers
// ---------------------------------------------------------------------------

final photoServiceProvider = Provider((ref) => PhotoService());

final galleryProvider = FutureProvider<List<PhotoItem>>((ref) async {
  final service = ref.read(photoServiceProvider);
  final hasPermission = await service.requestPermission();
  if (!hasPermission) return [];
  return service.getAllPhotos();
});

final groupedGalleryProvider = Provider<Map<String, List<PhotoItem>>>((ref) {
  final photos = ref.watch(galleryProvider).valueOrNull ?? [];
  return groupByDate(photos);
});

// ---------------------------------------------------------------------------
// Date Grouping Utility
// ---------------------------------------------------------------------------

/// Groups photos by date string (e.g. "Today", "Yesterday", "March 12, 2024").
/// Maintains insertion order so newest groups come first.
Map<String, List<PhotoItem>> groupByDate(List<PhotoItem> photos) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));
  final thisYearFormat = DateFormat('MMMM d');
  final olderFormat = DateFormat('MMMM d, y');

  final grouped = <String, List<PhotoItem>>{};

  for (final photo in photos) {
    final photoDate = DateTime(
      photo.createdAt.year,
      photo.createdAt.month,
      photo.createdAt.day,
    );

    final String label;
    if (photoDate == today) {
      label = 'Today';
    } else if (photoDate == yesterday) {
      label = 'Yesterday';
    } else if (photoDate.year == now.year) {
      label = thisYearFormat.format(photo.createdAt);
    } else {
      label = olderFormat.format(photo.createdAt);
    }

    grouped.putIfAbsent(label, () => []).add(photo);
  }

  return grouped;
}
