import 'dart:io';
import 'dart:typed_data';

import 'package:photo_manager/photo_manager.dart';

import '../models/photo_item.dart';

class PhotoService {
  /// Request storage/photos permission.
  /// Returns true if granted.
  Future<bool> requestPermission() async {
    final PermissionState ps = await PhotoManager.requestPermissionExtend();
    return ps.isAuth || ps == PermissionState.limited;
  }

  /// Check if permission is already granted.
  Future<bool> hasPermission() async {
    final PermissionState ps = await PhotoManager.requestPermissionExtend();
    return ps.isAuth || ps == PermissionState.limited;
  }

  /// Fetch all images from the device gallery.
  /// Returns sorted by date descending (newest first).
  Future<List<PhotoItem>> getAllPhotos() async {
    final List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
      type: RequestType.image,
    );

    if (albums.isEmpty) return [];

    // "Recent" album contains all photos
    final AssetPathEntity recentAlbum = albums.firstWhere(
      (a) => a.isAll,
      orElse: () => albums.first,
    );

    final int count = await recentAlbum.assetCountAsync;
    if (count == 0) return [];

    final List<AssetEntity> assets = await recentAlbum.getAssetListRange(
      start: 0,
      end: count,
    );

    // Convert to PhotoItem
    return assets
        .map(
          (a) => PhotoItem(
            id: a.id,
            name: a.title ?? 'Unknown',
            createdAt: a.createDateTime,
            source: PhotoSource.device,
            localPath: null, // resolved lazily via getOriginalFile
          ),
        )
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// Get a thumbnail for a device photo.
  /// Returns bytes suitable for display in a grid (200x200).
  Future<Uint8List?> getThumbnail(String assetId) async {
    final asset = await AssetEntity.fromId(assetId);
    if (asset == null) return null;
    return asset.thumbnailDataWithSize(const ThumbnailSize(200, 200));
  }

  /// Get the full-resolution original file for a device photo.
  Future<File?> getOriginalFile(String assetId) async {
    final asset = await AssetEntity.fromId(assetId);
    if (asset == null) return null;
    return asset.file;
  }
}
