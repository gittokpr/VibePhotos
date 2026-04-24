## ADDED Requirements

### Requirement: OAuth Authorization Code Flow
The system SHALL implement Google OAuth 2.0 authorization code flow to authenticate the user for GCS access. The flow SHALL use a localhost redirect URI with an ephemeral HTTP server to capture the authorization code.

#### Scenario: Successful OAuth consent
- **WHEN** the user initiates OAuth authentication with a valid client ID
- **THEN** the system starts a local HTTP server on an ephemeral port, launches the browser with the Google OAuth consent URL, waits for the callback, extracts the authorization code, and exchanges it for access and refresh tokens

#### Scenario: User denies consent
- **WHEN** the user denies consent on the Google OAuth consent screen
- **THEN** the system cancels the authentication flow, closes the local server, and notifies the user that authentication was denied

#### Scenario: Browser fails to launch
- **WHEN** the browser cannot be launched (e.g., no browser available, url_launcher fails)
- **THEN** the system closes the local server and displays an error message to the user

#### Scenario: OAuth timeout
- **WHEN** the user does not complete consent within 5 minutes
- **THEN** the system closes the local server and displays a timeout error to the user

### Requirement: GCS Scope Configuration
The system SHALL request the `https://www.googleapis.com/auth/devstorage.full_control` scope during OAuth authentication to enable upload, download, list, and delete operations on GCS objects.

#### Scenario: Scope is included in auth request
- **WHEN** the system builds the OAuth authorization URL
- **THEN** the URL includes the `devstorage.full_control` scope parameter

### Requirement: OAuth Client ID Input
The system SHALL require the user to provide their OAuth Client ID from their GCP project before initiating the OAuth flow. The Client ID SHALL be validated as non-empty before proceeding.

#### Scenario: Valid client ID entered
- **WHEN** the user enters a non-empty OAuth Client ID
- **THEN** the system accepts the input and enables the "Sign in with Google" button

#### Scenario: Empty client ID
- **WHEN** the user attempts to authenticate without entering a Client ID
- **THEN** the system displays a validation error and does not launch the OAuth flow

### Requirement: Auto-Refreshing Auth Client
The system SHALL use `googleapis_auth`'s `AutoRefreshingAuthClient` to wrap OAuth credentials, providing automatic access token refresh when tokens expire.

#### Scenario: Token auto-refresh on expiry
- **WHEN** an API call is made with an expired access token
- **THEN** the AutoRefreshingAuthClient automatically refreshes the token using the refresh token before making the request

#### Scenario: Refresh token is invalid
- **WHEN** the refresh token has been revoked or expired
- **THEN** the system throws an authentication error that propagates to the UI for user re-authentication

### Requirement: Re-authentication on Token Revocation
The system SHALL detect when OAuth tokens have been revoked and clear stored credentials, prompting the user to re-authenticate.

#### Scenario: Token revoked during operation
- **WHEN** a GCS API call returns 401 and token refresh fails
- **THEN** the system clears stored OAuth tokens and marks the configuration as unauthenticated
