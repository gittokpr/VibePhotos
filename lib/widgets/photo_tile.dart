import 'package:flutter/material.dart';

import '../models/photo_item.dart';

class PhotoTile extends StatelessWidget {
  final PhotoItem photo;
  final Widget image;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const PhotoTile({
    super.key,
    required this.photo,
    required this.image,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Hero(
        tag: 'photo_${photo.id}',
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            border: isSelected
                ? Border.all(color: theme.colorScheme.primary, width: 3)
                : null,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Thumbnail image
              image,

              // Selection overlay
              if (isSelected) ...[
                // Dim overlay
                Container(
                  color: theme.colorScheme.primary.withValues(alpha: 0.15),
                ),
                // Check icon (top-left)
                Positioned(
                  top: 4,
                  left: 4,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: const Icon(
                      Icons.check,
                      size: 14,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
