import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/gcp_config.dart';

final gcpConfigProvider = StateNotifierProvider<GcpConfigNotifier, GcpConfig?>(
  (ref) => GcpConfigNotifier(),
);

class GcpConfigNotifier extends StateNotifier<GcpConfig?> {
  static const _secureStorage = FlutterSecureStorage();

  GcpConfigNotifier() : super(null) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();

    // Check for old service account config (migration path)
    final oldJson = prefs.getString('gcp_config');
    if (oldJson != null) {
      final oldData = oldJson.contains('serviceAccountJson');
      if (oldData) {
        state = GcpConfig(
          projectId: '',
          bucketName: '',
          clientId: '',
        );
        return;
      }
    }

    // Load non-sensitive config from SharedPreferences
    final projectId = prefs.getString('gcp_project_id') ?? '';
    final bucketName = prefs.getString('gcp_bucket_name') ?? '';

    // Load sensitive config from secure storage
    final clientId = await _secureStorage.read(key: 'oauth_client_id') ?? '';
    final refreshToken = await _secureStorage.read(key: 'oauth_refresh_token');
    final accessToken = await _secureStorage.read(key: 'oauth_access_token');
    final expiryStr = await _secureStorage.read(key: 'oauth_expiry');
    final accessTokenExpiry =
        expiryStr != null ? DateTime.tryParse(expiryStr) : null;

    if (projectId.isEmpty && bucketName.isEmpty && clientId.isEmpty) {
      state = null;
      return;
    }

    state = GcpConfig(
      projectId: projectId,
      bucketName: bucketName,
      clientId: clientId,
      refreshToken: refreshToken,
      accessToken: accessToken,
      accessTokenExpiry: accessTokenExpiry,
    );
  }

  Future<void> save(GcpConfig config) async {
    final prefs = await SharedPreferences.getInstance();

    // Save non-sensitive config
    await prefs.setString('gcp_project_id', config.projectId);
    await prefs.setString('gcp_bucket_name', config.bucketName);

    // Save sensitive config
    await _secureStorage.write(key: 'oauth_client_id', value: config.clientId);
    if (config.refreshToken != null) {
      await _secureStorage.write(
          key: 'oauth_refresh_token', value: config.refreshToken);
    }
    if (config.accessToken != null) {
      await _secureStorage.write(
          key: 'oauth_access_token', value: config.accessToken);
    }
    if (config.accessTokenExpiry != null) {
      await _secureStorage.write(
          key: 'oauth_expiry', value: config.accessTokenExpiry!.toIso8601String());
    }

    state = config;
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();

    // Clear non-sensitive config
    await prefs.remove('gcp_project_id');
    await prefs.remove('gcp_bucket_name');
    await prefs.remove('gcp_config'); // Remove old key if present

    // Clear sensitive config
    await _secureStorage.delete(key: 'oauth_client_id');
    await _secureStorage.delete(key: 'oauth_refresh_token');
    await _secureStorage.delete(key: 'oauth_access_token');
    await _secureStorage.delete(key: 'oauth_expiry');

    state = null;
  }
}
