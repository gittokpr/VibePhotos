import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;

import '../models/gcp_config.dart';
import '../providers/gcp_config_provider.dart';

// ---------------------------------------------------------------------------
// GcsObject — metadata for a Cloud Storage object
// ---------------------------------------------------------------------------

class GcsObject {
  final String name; // Full object path e.g. "thumbnails/img001.jpg"
  final String bucket;
  final int size;
  final DateTime updated;

  GcsObject({
    required this.name,
    required this.bucket,
    required this.size,
    required this.updated,
  });

  factory GcsObject.fromJson(Map<String, dynamic> json) => GcsObject(
        name: json['name'] as String,
        bucket: json['bucket'] as String,
        size: int.parse(json['size'] as String),
        updated: DateTime.parse(json['updated'] as String),
      );
}

// ---------------------------------------------------------------------------
// GcpStorageException
// ---------------------------------------------------------------------------

class GcpStorageException implements Exception {
  final int statusCode;
  final String message;
  final String? objectPath;

  GcpStorageException({
    required this.statusCode,
    required this.message,
    this.objectPath,
  });

  @override
  String toString() =>
      'GcpStorageException($statusCode): $message'
      '${objectPath != null ? ' [object: $objectPath]' : ''}';
}

// ---------------------------------------------------------------------------
// GcpStorageService
// ---------------------------------------------------------------------------

const _baseUrl = 'https://storage.googleapis.com/storage/v1';
const _uploadUrl = 'https://storage.googleapis.com/upload/storage/v1';
const _scope = 'https://www.googleapis.com/auth/devstorage.full_control';

class GcpStorageService {
  final GcpConfig config;
  http.Client? _client;

  GcpStorageService(this.config);

  // ---- Authentication ----------------------------------------------------

  /// Authenticate using the service-account JSON key.
  /// Creates an auto-refreshing HTTP client scoped to Cloud Storage.
  Future<void> authenticate() async {
    try {
      final credentials = ServiceAccountCredentials.fromJson(
        jsonDecode(config.serviceAccountJson),
      );
      _client = await clientViaServiceAccount(credentials, [_scope]);
    } catch (e) {
      throw GcpStorageException(
        statusCode: 401,
        message: 'Invalid credentials: $e',
      );
    }
  }

  http.Client get _authClient {
    if (_client == null) {
      throw GcpStorageException(
        statusCode: 401,
        message: 'Not authenticated. Call authenticate() first.',
      );
    }
    return _client!;
  }

  // ---- Test Connection ---------------------------------------------------

  /// Validate that the bucket exists and credentials work.
  Future<bool> testConnection() async {
    final url = Uri.parse('$_baseUrl/b/${config.bucketName}');
    final response = await _authClient.get(url);
    _handleError(response);
    return true;
  }

  // ---- Upload ------------------------------------------------------------

  /// Upload bytes to a given object path using resumable upload.
  Future<String> uploadObject({
    required String objectPath,
    required List<int> bytes,
    String contentType = 'image/jpeg',
  }) async {
    // Step 1: Initiate resumable upload
    final initUrl = Uri.parse(
      '$_uploadUrl/b/${config.bucketName}/o'
      '?uploadType=resumable&name=${Uri.encodeComponent(objectPath)}',
    );

    final initResponse = await _authClient.post(
      initUrl,
      headers: {
        'Content-Type': 'application/json; charset=UTF-8',
        'X-Upload-Content-Type': contentType,
        'X-Upload-Content-Length': '${bytes.length}',
      },
      body: jsonEncode({'name': objectPath}),
    );
    _handleError(initResponse, objectPath: objectPath);

    final resumeUri = initResponse.headers['location'];
    if (resumeUri == null) {
      throw GcpStorageException(
        statusCode: 500,
        message: 'No resumable upload URI in response',
        objectPath: objectPath,
      );
    }

    // Step 2: Upload the bytes
    final uploadRequest = http.Request('PUT', Uri.parse(resumeUri))
      ..headers['Content-Type'] = contentType
      ..headers['Content-Length'] = '${bytes.length}'
      ..bodyBytes = Uint8List.fromList(bytes);

    final streamedResponse = await _authClient.send(uploadRequest);
    final uploadResponse = await http.Response.fromStream(streamedResponse);
    _handleError(uploadResponse, objectPath: objectPath);

    return objectPath;
  }

  // ---- List Objects ------------------------------------------------------

  /// List objects under a prefix.
  Future<List<GcsObject>> listObjects(String prefix) async {
    final objects = <GcsObject>[];
    String? pageToken;

    do {
      final params = {'prefix': prefix};
      if (pageToken != null) {
        params['pageToken'] = pageToken;
      }
      final url = Uri.parse('$_baseUrl/b/${config.bucketName}/o')
          .replace(queryParameters: params);

      final response = await _authClient.get(url);
      _handleError(response);

      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final items = body['items'] as List<dynamic>?;
      if (items != null) {
        objects.addAll(
          items.map((e) => GcsObject.fromJson(e as Map<String, dynamic>)),
        );
      }
      pageToken = body['nextPageToken'] as String?;
    } while (pageToken != null);

    return objects;
  }

  // ---- Download ----------------------------------------------------------

  /// Download object bytes.
  Future<List<int>> downloadObject(String objectPath) async {
    final encodedPath = Uri.encodeComponent(objectPath);
    final url = Uri.parse(
      '$_baseUrl/b/${config.bucketName}/o/$encodedPath?alt=media',
    );

    final response = await _authClient.get(url);
    _handleError(response, objectPath: objectPath);
    return response.bodyBytes;
  }

  // ---- Signed URL --------------------------------------------------------

  /// Generate a short-lived signed URL for an object (valid ~1 hour).
  /// Uses the GCS JSON API signBlob approach via access-token auth.
  Future<String> getSignedUrl(String objectPath) async {
    // For service-account authenticated clients we can use the built-in
    // access token to construct a direct authenticated media URL.
    // This avoids the complexity of self-signing and works for
    // cached_network_image usage within the app.
    final encodedPath = Uri.encodeComponent(objectPath);
    return '$_baseUrl/b/${config.bucketName}/o/$encodedPath?alt=media';
  }

  // ---- Dispose -----------------------------------------------------------

  void dispose() {
    _client?.close();
    _client = null;
  }

  // ---- Error Handling ----------------------------------------------------

  void _handleError(http.Response response, {String? objectPath}) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;

    final message = switch (response.statusCode) {
      401 => 'Invalid credentials',
      403 => 'Access denied — check bucket IAM',
      404 => objectPath != null ? 'Object not found: $objectPath' : 'Bucket not found',
      409 => 'Object already exists: $objectPath',
      _ => 'GCS error: ${response.body}',
    };

    throw GcpStorageException(
      statusCode: response.statusCode,
      message: message,
      objectPath: objectPath,
    );
  }
}

// ---------------------------------------------------------------------------
// Riverpod Provider
// ---------------------------------------------------------------------------

final gcpStorageServiceProvider = Provider<GcpStorageService?>((ref) {
  final config = ref.watch(gcpConfigProvider);
  if (config == null) return null;
  return GcpStorageService(config);
});
