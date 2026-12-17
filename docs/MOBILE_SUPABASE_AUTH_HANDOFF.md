# Mobile Supabase Auth handoff

## Current behavior

The Flutter app has a **Supabase Auth preview** for project `gtbfmrefgwodphjurvdq`, which is also used by the website. The regular launch uses the existing Firebase sign-in flow. The preview is selected in [VS Code](../.vscode/launch.json) or by passing `USE_NATIVE_SUPABASE_AUTH=true` at build time.

| Flow | Supabase Auth preview |
| --- | --- |
| Email and password | Supabase handles signup, sign-in, email confirmation and password recovery. |
| Continue with Google | Supabase starts Google OAuth and returns to the mobile app through `agriwatch://auth-callback/`. |
| Verify a mobile number | From **Settings → Linked accounts**, an existing Supabase user verifies a number with Firebase SMS. The `verifyAccountPhone` function checks the Supabase session and recent Firebase proof before confirming the phone on that account. |
| Sign in with a phone number alone | Pending. The preview needs a server-side flow that turns a verified Firebase phone sign-in into a native Supabase session for the correct account. |

The shared account ID comes from `auth.users`. Mobile reads and writes role profiles in `public.website_signup_requests` using `user_id`. Native mobile reports use `public.complaints.user_id`, the same owner field as web reports. A pending PDMA registration cannot grant officer access. New farmer registrations use the website's pending status.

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
