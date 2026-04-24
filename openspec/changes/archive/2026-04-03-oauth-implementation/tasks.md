## 1. Dependencies

- [x] 1.1 Add `url_launcher: ^6.2.0` to pubspec.yaml
- [x] 1.2 Add `flutter_secure_storage: ^9.0.0` to pubspec.yaml
- [x] 1.3 Run `flutter pub get` to install new dependencies

## 2. GcpConfig Model

- [x] 2.1 Update `lib/models/gcp_config.dart` — replace `serviceAccountJson` field with `clientId`, `refreshToken`, `accessToken`, and `accessTokenExpiry`
- [x] 2.2 Update `GcpConfig.toJson()` to serialize new OAuth fields
- [x] 2.3 Update `GcpConfig.fromJson()` to deserialize new OAuth fields
- [x] 2.4 Update `GcpConfig.isValid` getter to check `clientId` and `refreshToken` instead of `serviceAccountJson`

## 3. GcpConfigNotifier (Dual-Source Persistence)

- [x] 3.1 Update `lib/providers/gcp_config_provider.dart` — add `flutter_secure_storage` import and initialize `FlutterSecureStorage` instance
- [x] 3.2 Update `_load()` to read `projectId`/`bucketName` from SharedPreferences and OAuth tokens from flutter_secure_storage, merging into a single GcpConfig
- [x] 3.3 Update `save()` to write `projectId`/`bucketName` to SharedPreferences and OAuth tokens to flutter_secure_storage
- [x] 3.4 Update `clear()` to remove keys from both SharedPreferences and flutter_secure_storage
- [x] 3.5 Add migration logic: detect old `serviceAccountJson` key in SharedPreferences and mark config as needing re-authentication

## 4. GcpStorageService (OAuth Authentication)

- [x] 4.1 Update `lib/services/gcp_storage_service.dart` — replace `ServiceAccountCredentials.fromJson()` with OAuth-based `AccessCredentials`
- [x] 4.2 Implement `authenticate()` method using `clientViaUserConsent()` with localhost redirect URI and ephemeral HttpServer
- [x] 4.3 Ensure `AutoRefreshingAuthClient` is used for all HTTP calls (transparent token refresh)
- [x] 4.4 Verify existing public API (`uploadObject`, `listObjects`, `downloadObject`, `getSignedUrl`, `testConnection`) signatures remain unchanged
- [x] 4.5 Update error handling for OAuth-specific errors (token revocation, consent denied)

## 5. Settings UI

- [x] 5.1 Update `lib/widgets/connection_form.dart` — replace JSON key import button with OAuth Client ID text field
- [x] 5.2 Add "Sign in with Google" button that triggers OAuth flow via url_launcher
- [x] 5.3 Implement OAuth callback handling: start local HttpServer, launch browser, capture authorization code, exchange for tokens
- [x] 5.4 Add loading state and error display for OAuth flow in progress
- [x] 5.5 Update form validation to require Project ID, Bucket Name, and Client ID
- [x] 5.6 On successful OAuth, auto-test connection and show result
- [x] 5.7 Update `lib/screens/settings_screen.dart` to pass OAuth-aware callbacks to ConnectionForm

## 6. Migration and Cleanup

- [x] 6.1 Add migration prompt in Settings if old service account config is detected
- [x] 6.2 Remove `file_picker` dependency from pubspec.yaml if no longer used elsewhere
- [x] 6.3 Remove service account-related imports from gcp_storage_service.dart
- [x] 6.4 Run `flutter analyze` to verify no lint errors
- [x] 6.5 Run `flutter pub deps` to confirm dependency tree is clean
