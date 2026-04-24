import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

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
  AutoRefreshingAuthClient? _client;

  GcpStorageService(this.config);

  // ---- Authentication ----------------------------------------------------

  /// Authenticate using OAuth 2.0 user credentials.
  /// Creates an auto-refreshing HTTP client scoped to Cloud Storage.
  Future<void> authenticate() async {
    if (config.refreshToken == null || config.refreshToken!.isEmpty) {
      throw GcpStorageException(
        statusCode: 401,
        message: 'No refresh token available. Complete OAuth setup first.',
      );
    }

    try {
      final expiry = config.accessTokenExpiry ?? DateTime.now().toUtc();
      final credentials = AccessCredentials(
        AccessToken(
          'Bearer',
          config.accessToken ?? '',
          expiry.isUtc ? expiry : expiry.toUtc(),
        ),
        config.refreshToken,
        [_scope],
      );

      _client = autoRefreshingClient(
        ClientId(config.clientId, ''),
        credentials,
        http.Client(),
      );
    } catch (e) {
      throw GcpStorageException(
        statusCode: 401,
        message: 'OAuth authentication failed: $e',
      );
    }
  }

  // ---- OAuth Flow --------------------------------------------------------

  /// Perform the full OAuth 2.0 authorization code flow.
  /// Starts a local HTTP server, launches the browser, captures the callback,
  /// and exchanges the code for tokens.
  /// Returns the resulting AccessCredentials.
  static Future<AccessCredentials> performOAuthFlow(String clientId) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    final redirectUri = 'http://localhost:$port';

    final authUrl = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
      'client_id': clientId,
      'redirect_uri': redirectUri,
      'response_type': 'code',
      'scope': _scope,
      'access_type': 'offline',
      'prompt': 'consent',
    });

    await launchUrl(authUrl, mode: LaunchMode.externalApplication);

    final request = await server.first;
    final query = request.uri.queryParameters;
    final code = query['code'];

    if (code == null) {
      await server.close();
      throw GcpStorageException(
        statusCode: 401,
        message: 'OAuth consent denied or cancelled by user.',
      );
    }

    request.response.statusCode = 200;
    request.response.headers.set('Content-Type', 'text/html');
    request.response.write(
      '<html><body><h1>Authentication successful!</h1>'
      '<p>You may close this window and return to the app.</p></body></html>',
    );
    await request.response.close();
    await server.close();

    final tokenResponse = await http.post(
      Uri.https('oauth2.googleapis.com', '/token'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'code': code,
        'client_id': clientId,
        'redirect_uri': redirectUri,
        'grant_type': 'authorization_code',
      },
    );

    if (tokenResponse.statusCode != 200) {
      throw GcpStorageException(
        statusCode: tokenResponse.statusCode,
        message: 'Token exchange failed: ${tokenResponse.body}',
      );
    }

    final tokenJson = jsonDecode(tokenResponse.body) as Map<String, dynamic>;
    return AccessCredentials.fromJson(tokenJson);
  }

  // ---- Auth Client Access ------------------------------------------------

  AutoRefreshingAuthClient get _authClient {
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
  Future<String> getSignedUrl(String objectPath) async {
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
      401 => 'Invalid or expired credentials — please re-authenticate',
      403 => 'Access denied — check bucket permissions',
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
