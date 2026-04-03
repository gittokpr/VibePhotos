## ADDED Requirements

### Requirement: OAuth-Based GCS Authentication
The GcpStorageService SHALL authenticate to Google Cloud Storage using OAuth 2.0 user credentials instead of service account credentials. The service SHALL use `googleapis_auth`'s `AutoRefreshingAuthClient` to manage the HTTP client with automatic token refresh.

#### Scenario: Authenticate with stored refresh token
- **WHEN** the service is initialized with a config containing a valid refresh token
- **THEN** the service creates an AutoRefreshingAuthClient that can make authenticated GCS API calls

#### Scenario: Authenticate without refresh token
- **WHEN** the service is initialized with a config that has no refresh token
- **THEN** the service throws an error indicating authentication is not configured

### Requirement: Token Refresh on Expiry
The GcpStorageService SHALL automatically refresh the access token when it expires during API operations, without requiring user intervention.

#### Scenario: Token refresh during API call
- **WHEN** an API call is made with an expired access token
- **THEN** the AutoRefreshingAuthClient refreshes the token using the refresh token and retries the request

#### Scenario: Refresh token is revoked
- **WHEN** the refresh token has been revoked by the user or Google
- **THEN** the service throws an authentication error that propagates to the UI

### Requirement: Maintain Existing GCS API Contract
The GcpStorageService SHALL maintain its existing public API methods: `uploadObject`, `listObjects`, `downloadObject`, `getSignedUrl`, and `testConnection`. The authentication mechanism change SHALL NOT alter the method signatures or return types.

#### Scenario: Upload object with OAuth
- **WHEN** uploadObject is called with valid OAuth credentials
- **THEN** the file is uploaded to GCS using resumable upload, returning the object path

#### Scenario: List objects with OAuth
- **WHEN** listObjects is called with valid OAuth credentials
- **THEN** the method returns a list of GcsObject metadata from the bucket

#### Scenario: Download object with OAuth
- **WHEN** downloadObject is called with valid OAuth credentials
- **THEN** the method returns the object bytes from GCS

#### Scenario: Test connection with OAuth
- **WHEN** testConnection is called with valid OAuth credentials
- **THEN** the method returns true if the bucket is accessible, or throws an error otherwise

### Requirement: Service Disposal
The GcpStorageService SHALL properly dispose of the AutoRefreshingAuthClient when `dispose()` is called, closing the underlying HTTP client and releasing resources.

#### Scenario: Dispose service
- **WHEN** dispose is called on the service
- **THEN** the underlying HTTP client is closed and subsequent API calls throw an error
