import 'package:flutter/material.dart';

import '../models/photo_item.dart';
import 'photo_tile.dart';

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
  final int crossAxisCount;
  final double spacing;

  const PhotoGrid({
    super.key,
    required this.groupedPhotos,
    this.selectedIds = const {},
    required this.thumbnailBuilder,
    required this.onTap,
    required this.onLongPress,
    this.crossAxisCount = 3,
    this.spacing = 2.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = groupedPhotos.entries.toList();

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        for (final entry in entries) ...[
          // Date header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Text(
                entry.key,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ),
          // Photo grid
          SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              mainAxisSpacing: spacing,
              crossAxisSpacing: spacing,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final photo = entry.value[index];
              return PhotoTile(
                photo: photo,
                image: thumbnailBuilder(photo),
                isSelected: selectedIds.contains(photo.id),
                onTap: () => onTap(photo),
                onLongPress: () => onLongPress(photo),
              );
            }, childCount: entry.value.length),
          ),
        ],
      ],
    );
  }
}
