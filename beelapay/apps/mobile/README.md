# Beelapay Mobile

Flutter/Dart customer mobile app (Android + iOS). Feature-based architecture, Riverpod for state management, Dio for networking, platform-secure storage for tokens.

## What's implemented in this foundations phase

- App shell + routing (`go_router`) with redirect-based auth guarding.
- Auth feature (M01/M02 — see `documentation/10_M01_M02_Identity_KYC_Implementation.md`):
  - Two-step registration (create account → verify phone via OTP) mirroring `apps/web`'s flow.
  - Login, logout (server-side session revocation), forgot/reset password.
  - Transaction PIN creation, on the Profile screen.
  - Profile screen: account details, PIN, and device/session list with per-device revoke.
  - KYC screen: document upload (via `image_picker`), submission, and status/history display.
  - Consent management is web-only in this foundations phase (not yet ported to a mobile screen) — tracked below.
- `ApiClient` (Dio): correlation-id header on every request, automatic access-token attachment, 401 → refresh-token rotation → retry — mirrors `apps/web/src/api/client.js` exactly. A per-installation device fingerprint is generated once and kept in secure storage (`SecureTokenStorage.readOrCreateDeviceFingerprint`), sent with login/OTP-verify calls for device/session management (mirrors `apps/web/src/features/auth/device.js`'s localStorage fingerprint).
- Secure token storage via `flutter_secure_storage` (platform keystore/keychain, never plaintext).
- Push notification abstraction (`PushNotificationService` interface + a Firebase-backed implementation) — not wired to a real Firebase project (no credentials exist yet; see root README).
- Theme (`BeelapayTheme`) hand-mirroring the web app's Tailwind design tokens.

## ⚠️ Verification status — read before assuming this runs

**The Flutter SDK is not installed in the sandbox this was built in**, so `flutter pub get`, `flutter analyze`, `flutter test` and `flutter run` have **not** been executed or verified here. The code is written to the current stable Flutter/Dart API surface (null-safety, Flutter 3.22+, Riverpod 2.6, go_router 14), but it must be verified on a machine with the Flutter SDK before being treated as working. This is the one foundation in this repository that could not be build-verified in this environment — treat it as reviewed-but-unverified code, not tested code.

## Local development (once verified on a machine with Flutter installed)

```bash
flutter pub get
flutter run
```

Android emulator reaches the API host via `10.0.2.2` (see `core/network/api_client.dart`); iOS simulator uses `localhost` directly.

## Testing

```bash
flutter test
```

## Outstanding / not decided here

- Firebase project (push notifications) is not created; `firebase_messaging`/`firebase_core` are dependencies but have no real project config.
- Environment-variable injection strategy (`--dart-define` vs. a config package) is not finalized.
- Consent management (brief item 13) has no mobile screen yet — only the web app exposes it in this phase.
- `image_picker` (new dependency for KYC document upload) has not been run through `flutter pub get`/platform permission setup (camera/photo-library usage strings in `Info.plist`/`AndroidManifest.xml`) — flagged as part of the same unverified-mobile-build limitation above, not a separate gap.
