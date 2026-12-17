# AgriWatch — Development Handoff

**Snapshot:** 17 December 2026 · **Branch:** `main` on `github.com/Aousja/AgriWatch` · **Local path:** `D:\AgriWatch-main`

**Commit as:** `eng-ui <232559028+eng-ui@users.noreply.github.com>`. Do not add any `Co-Authored-By: Claude` line.

**Source of this handoff:** the repository, test runs and checks made on 12–17 December 2026. Hosted Supabase and pilot facts in section 6 come from the earlier (5 December) handoff and were **not** rechecked.

## 1. Goal

AgriWatch is the BS-IT final-year project (Aousja Haidar, Muhammad Waleed Qamar, Afaq Munir; supervisor Mam Romana Maroof). It is a Flutter app for drought awareness and farming in Pakistan, in English and Urdu, with three mobile account types: Farmer, Citizen (General Public) and Authority. Administration is web-only.

Current focus: finish and stabilise the mobile modules, including M10 (Weather Forecast & AI Irrigation Scheduler), then test on a phone and deploy.

## 2. Related systems

| System | Where | Notes |
|---|---|---|
| Mobile app (this repo) | `D:\AgriWatch-main` | Flutter 3.47, Android tested on a Redmi phone over USB |
| Crop Advisor backend | `eng-ui/farmer-advisory-api`, local `D:\farmer-advisory-api`, live `farmer-advisory-api-ashy.vercel.app` | FastAPI + Gemini RAG. Latest `main`: Punjab production plans (1,251 passages) and a wheat rust photo check (`image_assessment`, commit `71e179e`). Whether Vercel runs that commit is not confirmed |
| AI irrigation backend (M10) | `eng-ui/irrigation-module`, local `D:\Flutter_projects\irrigation-module`, live `https://irrigation-module.vercel.app` | Agentic planner (Gemini + FAO-56 check). Pushing to its `main` deploys to production |
| Drought pipeline (M03/M05, Afaq) | `https://agriwatch-pipeline.vercel.app` | Public `/locations` (160 districts) and `/forecast/{loc_id}`; research-prototype forecasts; no SMAP soil moisture |
| Supabase | Project A `gtbfmrefgwodphjurvdq` only | Project B `bvogzrgltxuswbegwayt` must stay untouched |
| Firebase | Project `agriwatch-pakistan` | Auth, Firestore profiles, Cloud Functions, Cloud Messaging |

## 3. Running the app

The [mobile Supabase Auth handoff](docs/MOBILE_SUPABASE_AUTH_HANDOFF.md) covers the optional preview, shared database tables, Firebase OTP and remaining deployment work.

```powershell
flutter run --dart-define-from-file=.local/flutter-defines.json
```

Or press F5 in VS Code and pick **AgriWatch (Supabase)**.

- `.local/flutter-defines.json` is git-ignored and holds the Supabase settings. It now contains only `SUPABASE_URL` (Project A) and `SUPABASE_PUBLISHABLE_KEY`, so Reports work.
- `USE_SUPABASE_PROFILES` and `ENABLE_FARM_PERSISTENCE` are **off**. The manual Fields / irrigation planner therefore shows "Account field storage is not configured for this build".
  - Turning both on also moves profile reads to Supabase.
  - Farm storage on Project A is limited to pilot-enrolled accounts.
- After adding a package with native code, stop the app and run again; hot reload is not enough.
- Windows desktop builds now compile. Google and phone sign-in do not work on Windows; use Android.

## 4. Work completed (12–17 December, all pushed to `main`)

| Commit | Change |
|---|---|
| `877e91b` | Windows build: MSVC warning C4238 disabled for the `firebase_auth` plugin only. Analyzer skips `build/` and platform folders |
| `6f73cda` | Advisory chatbot design and CrewAI migration brief in `lib/chat/README.md`; earlier handoff |
| `ee04c21` | Daily drought push alerts: `functions/drought-alerts.js`, scheduled function `sendDroughtAlerts` (08:00 Asia/Karachi), tests, no-send preview script |
| `d9f65f2` | App features listed below |

App features in `d9f65f2`:

- **AI irrigation advisor (M10) inside the app (`lib/irrigation/`).**
  - **Entry point:** the Home **Smart irrigation** tile (farmers only) opens it with the existing Firebase login, so there is no second sign-in. The API URL is set by `IRRIGATION_API_URL`, separate from the chat's `API_BASE_URL`.
  - **Automatic farm setup:**
    - location from GPS, or the centre of the profile district
    - district from the pipeline `/locations` list, with aliases for app spellings (Vihari→Vehari, Karachi→six districts and others)
    - crop and sowing date by season
    - soil loam, water source tubewell, 1 acre
  - **Editing:** a "Your farm" card with an **Edit** button. The farm form has labels above the fields and three section cards.
  - **Location:** a map picker (OpenStreetMap via `flutter_map`, plus `geolocator` for GPS).
  - **Language:** the advisor follows the app language; its own language menu was removed.
  - **Manual planner:** still reachable from Profile → Irrigation Plans.
- **Live notifications.**
  - **Screen:** Profile/Settings → Notifications has an on/off switch.
  - **Subscription:** Firebase Cloud Messaging topics `agriwatch_alerts`, `district_<pipeline id>` (for example `district_dist_pk301`) and `role_<role>`.
  - **Off:** unsubscribes and deletes the push token. Sign-out turns it off.
  - **App open:** notifications show as a snackbar.
- **Text size setting** 1–5 (Profile/Settings → Text size), applied app-wide on top of the phone's font size and capped at 2×.
- **Crop Advisor.**
  - **Wheat rust photo check:** a "Photo check (estimate)" card, read from `image_assessment` (or from `response.image_assessment` when a conversation is reloaded).
  - **Language:** follows the app language; the language menu was removed.
  - **Overflow fix:** the empty state scrolls (it overflowed by 1.4 px before).
- **Profile:** removed the duplicate "Personal information" row (edit from the top **Edit profile** button).

## 5. Verification (17 December)

| Check | Result |
|---|---|
| `flutter analyze` | 1 pre-existing warning: `lib/features/complaints/repositories/firestore_complaint_repository.dart:105` (`return await` needed) |
| `flutter test` | 145 passed, 1 skipped, including 36 overflow checks at text sizes 1 and 5 (English and Urdu) |
| Functions `npm test` | 46 passed (run `npm ci` in `functions/` first) |
| Drought alert preview | `node functions/scripts/preview-drought-alerts.js` on 16 December: 160 districts, 12 alerts due, nothing sent |
| Live irrigation backend | `/health` OK; requests without a token get 401 as expected |
| **On a phone** | **None of the features in section 4 has been tested on a device yet** |

## 6. Hosted state (from the 5 December handoff, not rechecked)

- The Project A pilot schema was deployed on 5 December (17 tables, 23 functions, RLS on). **Do not apply it again.**
- Authority, farm and Supabase-profile feature flags are off.
- The pilot identity/enrolment scripts were interrupted, so the state of the pilot accounts is unknown. Check it read-only before retrying anything.
- The scripts live in `.local/` on the original PC (`C:\agriwatch_mobile\agriwatch`), not on this one.
- A logical backup exists; no restore rehearsal has been done.

## 7. Next steps

1. **Phone test** with the defines file:
   - Smart irrigation: auto setup, Edit, map picker, 7-day plan, ask the agent
   - notifications on/off
   - text size 5 across screens
   - Crop Advisor with a wheat photo
   - logout
2. **Deploy the alert function:** `firebase deploy --only functions:sendDroughtAlerts`. Then send a test from the Firebase console to topic `agriwatch_alerts`.
3. **Irrigation reminders:**
   - add a daily cron to the M10 backend that pushes "irrigate today" to farm owners
   - ask the owner first, because pushing that repo deploys to production
4. **Crop Advisor backend:** confirm Vercel runs commit `71e179e` so the photo check card appears.
5. **Small fixes:**
   - the analyzer warning in section 5
   - the root `README.md` advisory paragraph (it still says "placeholder")
   - iOS push needs an APNs key in Firebase
6. **Pilot work (needs the `.local` pilot scripts):** reconcile the pilot accounts, run signed-session checks, then enable the pilot farm/Authority flags.
7. **Before release:** production signing (release still uses debug signing), and restrict the Firebase client API keys in Google Cloud.

## 8. Keep in mind

- **Never commit credentials.** `.local/`, `functions/.env*` and `functions/node_modules` are git-ignored. The Firebase admin key is at `D:\agriwatch-pakistan-firebase-adminsdk-…json`, outside the repo; keep it there.
- **Local VS Code setting:** `.vscode/settings.json` has a local `cmake.sourceDirectory` line that is intentionally not committed.
- **Formatting:** don't run `dart format` over all of `lib/`. It reformats untouched files; format only the files you changed.
- **Alerts are research forecasts:** the pipeline's forecasts are `RESEARCH_PROTOTYPE`, so alert wording must stay "research forecast" / "estimate".
