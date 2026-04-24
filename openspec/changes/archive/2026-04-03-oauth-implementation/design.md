## Context

The Photos app currently authenticates to Google Cloud Storage using service account JSON key files. Users must export a key from the GCP console, import it via file picker, and the app uses `googleapis_auth`'s `clientViaServiceAccount()` to create an auto-refreshing HTTP client.

The app is a single-user Flutter app targeting Android, iOS, and desktop. It uses Riverpod for state management, GoRouter for navigation, and `SharedPreferences` for config persistence. The GCS scope is `devstorage.full_control`.

## Goals / Non-Goals

**Goals:**
- Replace service account authentication with OAuth 2.0 authorization code flow
- Use browser-based consent via `url_launcher` for user-friendly setup
- Securely persist refresh tokens using platform secure storage
- Maintain the same `GcpStorageService` public API (upload, list, download, signed URL)
- Auto-refresh access tokens transparently during use

**Non-Goals:**
- Multi-user support (single user per device)
- Supporting other OAuth providers (Google only)
- Web platform OAuth (uses different flow — deferred)
- Automatic migration of existing service account configs
- Google app verification for production distribution

## Decisions

### 1. Use `clientViaUserConsent` from `googleapis_auth`

**Decision:** Use `googleapis_auth`'s `clientViaUserConsent()` instead of manual OAuth implementation.

**Why:** The package already handles the full OAuth 2.0 flow — authorization URL generation, code exchange, token refresh, and auto-refreshing HTTP client. Reusing it avoids reinventing token lifecycle management.

```
┌──────────────┐     ┌──────────┐     ┌──────────────┐
│  Flutter App │     │ Browser  │     │ Google OAuth │
└──────┬───────┘     └────┬─────┘     └──────┬───────┘
       │                  │                  │
       │  1. Generate     │                  │
       │  auth URL ──────>│                  │
       │                  │  2. User consents│
       │                  │─────────────────>│
       │                  │                  │
       │  3. Auth code    │                  │
       │<─────────────────│                  │
       │                  │                  │
       │  4. Exchange code for tokens        │
       │────────────────────────────────────>│
       │                  │                  │
       │  5. Access + Refresh tokens         │
       │<────────────────────────────────────│
       │                  │                  │
       │  6. Auto-refresh on expiry          │
       │────────────────────────────────────>│
```

**Alternatives considered:**
- Manual OAuth with `http` + `url_launcher`: More control but duplicates `googleapis_auth` logic
- `google_sign_in` package: Simpler UX but tied to Google Sign-In (not GCS scopes)

### 2. Localhost Redirect URI for Installed Apps

**Decision:** Use `http://localhost` as the OAuth redirect URI with a local HTTP server to capture the authorization code.

**Why:** Google requires a redirect URI for OAuth flows. For installed apps, `http://localhost` with a random port is the standard pattern. The app starts a temporary `HttpServer` on an ephemeral port, launches the browser with the auth URL, and captures the callback.

```
GcpOAuthService.authenticate():
  1. Start HttpServer on localhost:0 (random port)
  2. Build auth URL with redirect_uri=http://localhost:{port}
  3. Launch browser via url_launcher
  4. Wait for callback on the server
  5. Extract code from query params
  6. Exchange code for tokens
  7. Close the server
```

**Alternatives considered:**
- Custom URI scheme (`photos://callback`): Requires platform-specific configuration (Android intent filters, iOS URL schemes)
- Loopback IP (`127.0.0.1`): Equivalent to localhost, no meaningful difference

### 3. Token Storage: `flutter_secure_storage`

**Decision:** Store OAuth tokens in `flutter_secure_storage`, not `SharedPreferences`.

**Why:** Refresh tokens are long-lived credentials equivalent to passwords. `flutter_secure_storage` uses platform-specific secure storage:
- Android: EncryptedSharedPreferences / Keystore
- iOS: Keychain
- Linux: libsecret
- Windows: Credential Vault
- macOS: Keychain

**Storage keys:**
```
flutter_secure_storage:
  "oauth_client_id"     → OAuth client ID string
  "oauth_refresh_token" → Refresh token (long-lived)
  "oauth_access_token"  → Access token (cached, short-lived)
  "oauth_expiry"        → Access token expiry timestamp
```

`SharedPreferences` continues to store `projectId` and `bucketName` (non-sensitive config).

### 4. Token Refresh Strategy

**Decision:** Use `googleapis_auth`'s `AutoRefreshingAuthClient` for transparent token refresh.

**Why:** The package already implements the refresh logic — it intercepts 401 responses, refreshes the access token using the refresh token, and retries the request. No custom refresh logic needed.

On app startup:
```
1. Load refresh token from flutter_secure_storage
2. Load projectId/bucketName from SharedPreferences
3. If refresh token exists:
   → Create AccessCredentials with refresh token
   → Wrap in AutoRefreshingAuthClient
   → GcpStorageService is ready
4. If no refresh token:
   → Config is incomplete, show OAuth setup in Settings
```

### 5. GcpConfig Model Changes

**Decision:** Split config into two storage layers:

```
SharedPreferences (non-sensitive):
  - projectId: String
  - bucketName: String

flutter_secure_storage (sensitive):
  - clientId: String
  - refreshToken: String?
  - accessToken: String?
  - accessTokenExpiry: DateTime?
```

The `GcpConfig` model holds both layers merged. The provider loads from both sources and presents a unified config.

```
┌─────────────────────────────────────────────┐
│              GcpConfigNotifier              │
├─────────────────────────────────────────────┤
│                                             │
│  load() ──► SharedPreferences ──► projectId │
│             flutter_secure_storage ─► tokens│
│                                             │
│  save() ──► Write both sources              │
│                                             │
│  clear() ──► Remove from both sources       │
│                                             │
└─────────────────────────────────────────────┘
```

### 6. Settings UI: OAuth Consent Button

**Decision:** Replace the JSON key import button with a single "Sign in with Google" button.

**Flow:**
1. User enters Project ID and Bucket Name
2. User enters OAuth Client ID (from their GCP project)
3. User taps "Sign in with Google"
4. Browser opens for consent
5. On success, connection is tested automatically
6. User taps "Save Configuration"

The Client ID field is required because each user creates their own OAuth credentials in their GCP project. This is a one-time entry, stored in secure storage.

### 7. Scope Remains `devstorage.full_control`

**Decision:** Keep the same GCS scope. This scope covers upload, download, list, and delete — all operations the app needs.

**Note:** This is a restricted scope that requires Google verification for production apps. For side-project/personal use, this is not a blocker.

## Risks / Trade-offs

| Risk | Mitigation |
|------|-----------|
| **Access token expires during backup** | `AutoRefreshingAuthClient` handles transparent refresh. If refresh fails, error propagates to UI with retry. |
| **Refresh token revoked** (user revokes app access) | Detect on next API call, clear stored tokens, redirect to re-authentication. |
| **Local server port conflict** | Use port 0 (ephemeral) — OS assigns an available port. |
| **Browser doesn't return to app** | User must manually switch back. Add a timeout and clear instructions in the consent screen. |
| **flutter_secure_storage desktop support** | Linux (libsecret) and Windows (Credential Vault) require system libraries. May need fallback to encrypted file on desktop. |
| **User must create OAuth credentials in GCP** | This is unavoidable for personal GCP projects. Provide clear setup instructions in Settings. |
| **No web platform support initially** | Web uses a different OAuth flow (implicit/PKCE in browser). Defer to a future change. |

## Migration Plan

**No automatic migration.** Service account and OAuth are fundamentally different auth models:

1. Users with existing service account configs continue to work until they clear their config
2. On first launch after update, if `serviceAccountJson` field is detected, show a migration prompt:
   - "Service account authentication is deprecated. Please re-authenticate using OAuth."
   - Button: "Set up OAuth" → navigates to Settings
3. Old `serviceAccountJson` field is removed from `GcpConfig` model — existing saved configs become invalid and trigger re-setup

**Rollback:** If issues arise, users can clear their config and re-import a service account key (if the old code path is temporarily retained during transition).

## Open Questions

1. **Should we support both auth methods during transition?** Keeping service account auth alongside OAuth adds complexity. The proposal marks this as BREAKING, but a gradual migration may be preferable.

2. **What happens if the user has multiple devices?** Each device needs its own OAuth consent. Refresh tokens are device-specific. This is expected behavior but should be documented.

3. **Should we cache the access token in memory?** `AutoRefreshingAuthClient` handles this internally, but we may want to expose token state for debugging (e.g., "Last refreshed: 5 min ago").
