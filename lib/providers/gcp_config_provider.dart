import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/gcp_config.dart';

final gcpConfigProvider = StateNotifierProvider<GcpConfigNotifier, GcpConfig?>(
  (ref) => GcpConfigNotifier(),
);

class GcpConfigNotifier extends StateNotifier<GcpConfig?> {
  GcpConfigNotifier() : super(null) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('gcp_config');
    if (json != null) {
      state = GcpConfig.fromJson(jsonDecode(json));
    }
  }

  Future<void> save(GcpConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('gcp_config', jsonEncode(config.toJson()));
    state = config;
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('gcp_config');
    state = null;
  }
}
