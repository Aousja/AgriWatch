# Mobile Supabase Auth handoff

## Current behavior

The Flutter app has a **Supabase Auth preview** for project `gtbfmrefgwodphjurvdq`, which is also used by the website. The regular launch uses the existing Firebase sign-in flow. The preview is selected in [VS Code](../.vscode/launch.json) or by passing `USE_NATIVE_SUPABASE_AUTH=true` at build time.

| Flow | Supabase Auth preview |
| --- | --- |
| Email and password | Supabase handles signup, sign-in, email confirmation and password recovery. |
| Continue with Google | Supabase starts Google OAuth and returns to the mobile app through `agriwatch://auth-callback/`. |
| Verify a mobile number | From **Settings → Linked accounts**, an existing Supabase user verifies a number with Firebase SMS. The `verifyAccountPhone` function checks the Supabase session and recent Firebase proof before confirming the phone on that account. |
| Sign in with a phone number alone | Supabase SMS OTP (`signInWithOtp` / `verifyOTP`, same as the website). Sign-in does not create accounts; sign-up does. Needs the Supabase **Phone** provider (SMS sender, e.g. Twilio) enabled for Project A; until then the farmer sees "SMS sign-in is not available yet". |

The shared account ID comes from `auth.users`. Mobile reads and writes role profiles in `public.website_signup_requests` using `user_id`. Native mobile reports use `public.complaints.user_id`, the same owner field as web reports. A pending PDMA registration cannot grant officer access. New farmer registrations use the website's pending status.

## What still uses Firebase with `USE_NATIVE_SUPABASE_AUTH=true`

| Part | Why |
| --- | --- |
| `firebase_core` + `firebase_messaging` | Push notifications (FCM topics, not tied to a user ID). Supabase has no push service. |
| Firebase phone verification (`linked_sign_in_methods_screen.dart`, `verifyAccountPhone` function) | Adding a phone to an existing account. Can move to Supabase `updateUser(phone)` once the Phone provider is on. |
| Cloud Functions (`functions/`) | Drought-alert pushes; access-request approval for Firebase accounts until they are migrated. |
| Firestore / Firebase Auth code paths | Only the default (Firebase) build. Removed after the user migration in `AgriWatch_web/docs/migration/AUTH_MIGRATION.md`. |

The Firebase → Supabase third-party bridge (`SupabaseBridge` passing a Firebase ID token as `accessToken`) is off in native mode: Supabase, the advisory API and the irrigation API all receive the Supabase access token (`SupabaseAccount.accessToken`).

## Local setup

From the repo root, run `flutter pub get` and `npm ci --prefix functions` to restore dependencies. The following locations are local and Git-ignored.

| Path | Contents |
| --- | --- |
| `.local/flutter-defines.json` | Project A `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`. Add `PHONE_VERIFICATION_URL` after the function is deployed. |
| `functions/.env` | Project A `SUPABASE_URL` for Cloud Functions. |
| `functions/node_modules/` | Dependencies installed from `functions/package-lock.json`. |

Keep `SUPABASE_SERVICE_ROLE_KEY` in Firebase Functions secrets. See the [Functions README](../functions/README.md#supabase-account-phone-verification).

```powershell
flutter run --dart-define-from-file=.local/flutter-defines.json --dart-define=USE_NATIVE_SUPABASE_AUTH=true
```

## Before changing the default launch

1. Add `agriwatch://auth-callback/` to the Supabase Auth redirect allowlist for Project A. Test Google sign-in, email confirmation and password recovery on a device.
2. Deploy `verifyAccountPhone` to Firebase project `agriwatch-pakistan`, configure the endpoint URL in the preview, and verify Firebase OTP with a test account. The checked `us-central1` endpoint returned HTTP 404.
3. Sign in as the same test user on mobile and the website. Verify the same Supabase user ID, profile row and report ownership on both clients. Supabase's public Auth settings showed email and Google enabled and its phone provider disabled.
4. Resolve phone-only sign-in before cutover. The exchange must verify the Firebase proof on the server and match the correct Supabase account. Firebase-only accounts still need verified ownership migration for their profiles and reports.
5. Verify institutional access, farm persistence, advisory and irrigation against native Supabase sessions. The preview points PDMA applicants to the website. Mobile NGO requests and legacy farm persistence are unavailable in preview mode.

## Verification completed

- `flutter analyze --no-pub` found no issues.
- The Flutter suite had 145 passing tests and one skipped integration test. The new shared-profile repository test also passed in a separate run.
- `npm test --prefix functions` passed all 49 tests, including phone-proof validation and account ownership checks.
- Live sign-in and the production cutover remain pending.
