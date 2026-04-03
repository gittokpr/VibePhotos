import 'package:flutter/material.dart';
import 'package:googleapis_auth/auth_io.dart';

import '../models/gcp_config.dart';
import '../services/gcp_storage_service.dart';

class ConnectionForm extends StatefulWidget {
  final GcpConfig? initialConfig;
  final Future<void> Function(GcpConfig config) onSave;
  final Future<bool> Function(GcpConfig config) onTest;

  const ConnectionForm({
    super.key,
    this.initialConfig,
    required this.onSave,
    required this.onTest,
  });

  @override
  State<ConnectionForm> createState() => _ConnectionFormState();
}

class _ConnectionFormState extends State<ConnectionForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _projectIdController;
  late final TextEditingController _bucketNameController;
  late final TextEditingController _clientIdController;
  bool _isAuthenticating = false;
  bool _isTesting = false;
  bool _isSaving = false;
  String? _testResult;
  bool _isAuthenticated = false;
  AccessCredentials? _oauthCredentials;

  @override
  void initState() {
    super.initState();
    _projectIdController = TextEditingController(
      text: widget.initialConfig?.projectId ?? '',
    );
    _bucketNameController = TextEditingController(
      text: widget.initialConfig?.bucketName ?? '',
    );
    _clientIdController = TextEditingController(
      text: widget.initialConfig?.clientId ?? '',
    );
    _isAuthenticated = widget.initialConfig?.refreshToken != null &&
        widget.initialConfig!.refreshToken!.isNotEmpty;
  }

  @override
  void dispose() {
    _projectIdController.dispose();
    _bucketNameController.dispose();
    _clientIdController.dispose();
    super.dispose();
  }

  GcpConfig _buildConfig() => GcpConfig(
        projectId: _projectIdController.text.trim(),
        bucketName: _bucketNameController.text.trim(),
        clientId: _clientIdController.text.trim(),
        refreshToken: _oauthCredentials?.refreshToken,
        accessToken: _oauthCredentials?.accessToken.data,
        accessTokenExpiry: _oauthCredentials?.accessToken.expiry,
      );

  bool get _isFormValid =>
      _projectIdController.text.trim().isNotEmpty &&
      _bucketNameController.text.trim().isNotEmpty &&
      _clientIdController.text.trim().isNotEmpty &&
      _isAuthenticated;

  Future<void> _signInWithGoogle() async {
    final clientId = _clientIdController.text.trim();
    if (clientId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter your OAuth Client ID first'),
          ),
        );
      }
      return;
    }

    setState(() {
      _isAuthenticating = true;
      _testResult = null;
    });

    try {
      _oauthCredentials = await GcpStorageService.performOAuthFlow(clientId);
      setState(() {
        _isAuthenticated = true;
        _testResult = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Google authentication successful')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _testResult = e.toString());
      }
    } finally {
      if (mounted) setState(() => _isAuthenticating = false);
    }
  }

  Future<void> _testConnection() async {
    if (!_isFormValid) return;

    setState(() {
      _isTesting = true;
      _testResult = null;
    });

    try {
      await widget.onTest(_buildConfig());
      setState(() => _testResult = 'success');
    } catch (e) {
      setState(() => _testResult = e.toString());
    } finally {
      setState(() => _isTesting = false);
    }
  }

  Future<void> _saveConfig() async {
    if (!_formKey.currentState!.validate() || !_isFormValid) return;

    setState(() => _isSaving = true);
    try {
      await widget.onSave(_buildConfig());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.build_outlined, color: theme.colorScheme.secondary),
              const SizedBox(width: 8),
              Text(
                'GCP Configuration',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Project ID
          TextFormField(
            controller: _projectIdController,
            decoration: const InputDecoration(
              labelText: 'Project ID',
              hintText: 'my-gcp-project',
              prefixIcon: Icon(Icons.folder_outlined),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Project ID is required';
              }
              if (!RegExp(r'^[a-zA-Z0-9\-]+$').hasMatch(value.trim())) {
                return 'Only alphanumeric characters and hyphens allowed';
              }
              return null;
            },
            onChanged: (_) => setState(() => _testResult = null),
          ),
          const SizedBox(height: 16),

          // Bucket Name
          TextFormField(
            controller: _bucketNameController,
            decoration: const InputDecoration(
              labelText: 'Bucket Name',
              hintText: 'my-photos-bucket',
              prefixIcon: Icon(Icons.cloud_outlined),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Bucket name is required';
              }
              final v = value.trim();
              if (v.length < 3 || v.length > 63) {
                return 'Must be 3-63 characters';
              }
              if (!RegExp(r'^[a-z0-9\-\.]+$').hasMatch(v)) {
                return 'Only lowercase letters, numbers, hyphens, and dots';
              }
              return null;
            },
            onChanged: (_) => setState(() => _testResult = null),
          ),
          const SizedBox(height: 16),

          // OAuth Client ID
          TextFormField(
            controller: _clientIdController,
            decoration: const InputDecoration(
              labelText: 'OAuth Client ID',
              hintText: 'YOUR_CLIENT_ID.apps.googleusercontent.com',
              prefixIcon: Icon(Icons.key_outlined),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'OAuth Client ID is required';
              }
              return null;
            },
            onChanged: (_) => setState(() {
              _testResult = null;
              _isAuthenticated = false;
            }),
          ),
          const SizedBox(height: 24),

          // Sign in with Google
          FilledButton.icon(
            onPressed: _isAuthenticating ? null : _signInWithGoogle,
            icon: _isAuthenticating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.login),
            label: Text(_isAuthenticated
                ? 'Re-authenticate with Google'
                : 'Sign in with Google'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          if (_isAuthenticated) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green[600], size: 16),
                const SizedBox(width: 4),
                Text(
                  'Authenticated',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.green[600],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),

          // Test Connection
          OutlinedButton.icon(
            onPressed: _isTesting || !_isFormValid ? null : _testConnection,
            icon: _isTesting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.wifi_tethering),
            label: const Text('Test Connection'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          const SizedBox(height: 12),

          // Save Configuration
          FilledButton.icon(
            onPressed: _isSaving || !_isFormValid ? null : _saveConfig,
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.save),
            label: const Text('Save Configuration'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          const SizedBox(height: 24),

          // Connection Status
          if (_testResult != null) ...[
            const Divider(),
            const SizedBox(height: 12),
            Text(
              'Connection Status',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            if (_testResult == 'success')
              Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.green[600]),
                  const SizedBox(width: 8),
                  Text(
                    'Connected successfully',
                    style: TextStyle(color: Colors.green[600]),
                  ),
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.error, color: theme.colorScheme.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _testResult!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }
}
