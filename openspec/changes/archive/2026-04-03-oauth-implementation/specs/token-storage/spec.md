## ADDED Requirements

### Requirement: Secure Token Storage
The system SHALL store OAuth tokens using `flutter_secure_storage` (platform Keychain/Keystore), not `SharedPreferences`. The following keys SHALL be used:
- `oauth_client_id`: OAuth client ID string
- `oauth_refresh_token`: Long-lived refresh token
- `oauth_access_token`: Cached access token (short-lived)
- `oauth_expiry`: Access token expiry timestamp

#### Scenario: Store tokens after successful OAuth
- **WHEN** the user completes OAuth consent and receives tokens
- **THEN** the system writes the client ID, refresh token, access token, and expiry to flutter_secure_storage

#### Scenario: Load tokens on app startup
- **WHEN** the app initializes and loads configuration
- **THEN** the system reads the client ID, refresh token, access token, and expiry from flutter_secure_storage

#### Scenario: Clear tokens on logout
- **WHEN** the user clears their GCP configuration
- **THEN** the system removes all OAuth keys from flutter_secure_storage

### Requirement: Token Persistence Across Sessions
The system SHALL persist the refresh token across app sessions so that the user does not need to re-authenticate on each launch.

#### Scenario: App restart with valid refresh token
- **WHEN** the app is restarted and a valid refresh token exists in secure storage
- **THEN** the system restores the OAuth credentials and creates an auto-refreshing client without user interaction

#### Scenario: App restart without refresh token
- **WHEN** the app is restarted and no refresh token exists
- **THEN** the system marks the GCP configuration as incomplete and requires OAuth setup

### Requirement: Non-Sensitive Config in SharedPreferences
The system SHALL continue to store `projectId` and `bucketName` in `SharedPreferences` as non-sensitive configuration, separate from OAuth tokens.

#### Scenario: Save non-sensitive config
- **WHEN** the user saves their GCP configuration
- **THEN** projectId and bucketName are written to SharedPreferences while tokens are written to flutter_secure_storage

#### Scenario: Load unified config
- **WHEN** the configuration provider loads
- **THEN** it merges data from both SharedPreferences and flutter_secure_storage into a single GcpConfig object
