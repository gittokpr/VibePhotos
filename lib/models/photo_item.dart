enum PhotoSource { device, cloud }

class PhotoItem {
  final String id; // AssetEntity.id (device) or GCS object name (cloud)
  final String name; // Display filename
  final DateTime createdAt; // Date taken / uploaded
  final PhotoSource source;
  final String? thumbnailUrl; // Signed URL for cloud thumbnails
  final String? localPath; // File path for device photos

  const PhotoItem({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.source,
    this.thumbnailUrl,
    this.localPath,
  });
}
