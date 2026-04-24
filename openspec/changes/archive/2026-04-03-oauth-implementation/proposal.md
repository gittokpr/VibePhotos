## Why

Service account JSON key files are cumbersome for end users to obtain and manage. They require navigating the GCP console, understanding IAM roles, and securely exporting key files. OAuth 2.0 provides a more user-friendly authentication flow where users grant permission through a browser-based consent screen, eliminating the need to handle sensitive key files.

## What Changes

- Replace service account JSON key authentication with Google OAuth 2.0 authorization code flow
- Users authenticate via browser redirect instead of importing JSON key files
- Store OAuth refresh tokens instead of service account credentials
- Add new dependencies: `url_launcher` for browser redirects, `flutter_secure_storage` for secure token storage
- **BREAKING**: Existing service account configurations will need to be migrated to OAuth (users must re-authenticate)

## Capabilities

### New Capabilities
- `oauth-auth`: Google OAuth 2.0 authorization code flow with PKCE for user authentication to GCS
- `token-storage`: Secure persistence and auto-refresh of OAuth access/refresh tokens

### Modified Capabilities
- `gcp-configuration`: Remove serviceAccountJson field, add OAuth client ID and token fields to config model
- `gcp-storage-authentication`: Change from service account credentials to user-delegated OAuth tokens for GCS API access

## Impact

**Modified Files:**
- `lib/models/gcp_config.dart` — Replace serviceAccountJson with OAuth fields (clientId, refreshToken, accessToken)
- `lib/services/gcp_storage_service.dart` — Change authenticate() to use OAuth credentials instead of service account
- `lib/providers/gcp_config_provider.dart` — Update persistence for new config structure
- `lib/widgets/connection_form.dart` — Replace JSON import UI with OAuth consent button
- `lib/screens/settings_screen.dart` — Update connection test logic

**New Dependencies:**
- `url_launcher: ^6.2.0` — Launch browser for OAuth consent
- `flutter_secure_storage: ^9.0.0` — Secure token storage (Keychain/Keystore)

**Unchanged:**
- `lib/services/backup_service.dart` — No changes (uses storage service abstraction)
- `lib/services/photo_service.dart` — No changes
- `lib/services/thumbnail_service.dart` — No changes
- All UI components (photos_tab, backup_tab, etc.) — No changes
