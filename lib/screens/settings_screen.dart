import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/gcp_config_provider.dart';
import '../services/gcp_storage_service.dart';
import '../widgets/connection_form.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(gcpConfigProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: ConnectionForm(
          initialConfig: config,
          onSave: (newConfig) async {
            await ref.read(gcpConfigProvider.notifier).save(newConfig);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Configuration saved')),
              );
            }
          },
          onTest: (testConfig) async {
            final service = GcpStorageService(testConfig);
            try {
              await service.authenticate();
              final result = await service.testConnection();
              service.dispose();
              return result;
            } catch (e) {
              service.dispose();
              rethrow;
            }
          },
        ),
      ),
    );
  }
}
