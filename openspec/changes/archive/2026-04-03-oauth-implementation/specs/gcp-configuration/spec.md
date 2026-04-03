## ADDED Requirements

### Requirement: GcpConfig OAuth Fields
The GcpConfig model SHALL contain the following fields:
- `projectId` (String, required): The GCP project identifier
- `bucketName` (String, required): The GCS bucket name
- `clientId` (String, required): The OAuth client ID from the user's GCP project
- `refreshToken` (String, nullable): The OAuth refresh token
- `accessToken` (String, nullable): The cached OAuth access token
- `accessTokenExpiry` (DateTime, nullable): The access token expiration timestamp

The model SHALL NOT contain a `serviceAccountJson` field.

#### Scenario: Config with OAuth tokens is valid
- **WHEN** a GcpConfig is created with non-empty projectId, bucketName, clientId, and a non-null refreshToken
- **THEN** the config's `isValid` property returns true

#### Scenario: Config without refresh token is incomplete
- **WHEN** a GcpConfig is created with projectId, bucketName, and clientId but no refreshToken
- **THEN** the config's `isValid` property returns false

#### Scenario: Config serialization includes OAuth fields
- **WHEN** a GcpConfig is serialized to JSON
- **THEN** the output includes projectId, bucketName, clientId, refreshToken, accessToken, and accessTokenExpiry

#### Scenario: Config deserialization from JSON
- **WHEN** a GcpConfig is deserialized from JSON containing OAuth fields
- **THEN** all fields are correctly populated including refreshToken, accessToken, and accessTokenExpiry

### Requirement: Dual-Source Config Persistence
The GcpConfigNotifier SHALL load and save configuration from two sources:
- `SharedPreferences`: projectId and bucketName (non-sensitive)
- `flutter_secure_storage`: clientId, refreshToken, accessToken, accessTokenExpiry (sensitive)

#### Scenario: Save config to dual sources
- **WHEN** the user saves a GcpConfig
- **THEN** projectId and bucketName are written to SharedPreferences and OAuth tokens are written to flutter_secure_storage

#### Scenario: Load config from dual sources
- **WHEN** the GcpConfigNotifier initializes
- **THEN** it reads projectId and bucketName from SharedPreferences and OAuth tokens from flutter_secure_storage, merging them into a single GcpConfig

#### Scenario: Clear config from both sources
- **WHEN** the user clears their GCP configuration
- **THEN** all keys are removed from both SharedPreferences and flutter_secure_storage

### Requirement: OAuth Client ID Validation
The system SHALL validate that the OAuth Client ID is a non-empty string before allowing authentication or configuration save.

#### Scenario: Valid OAuth Client ID
- **WHEN** the user enters a non-empty OAuth Client ID
- **THEN** the system accepts the value and enables authentication

#### Scenario: Empty OAuth Client ID
- **WHEN** the user attempts to authenticate with an empty Client ID
- **THEN** the system displays a validation error
