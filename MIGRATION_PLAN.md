# AgriWatch React-to-Flutter UI Migration Plan

## Audit scope and guardrails

- Production target: `agriwatch` Flutter project in this workspace.
- UI/UX reference: `../AgriWatch-Reference/AgriWatch Authentication Redesign` (React 19/Vite Figma Make application).
- The React reference is a design and interaction source only. Its sample records, local-storage behavior, simulated authentication, demo controls, and preview backends are not production integrations.
- Audit was read-only against source and assets. No Flutter source files, dependencies, or assets were changed. This plan is the only audit deliverable.
- `git status` already showed modifications in generated Linux/macOS/Windows plugin registrants before this audit. Preserve those unrelated changes.

## React reference screen inventory

### App entry and authentication/onboarding (`src/App.tsx`)

The app is a screen-state prototype rather than a URL/router application; hash entry points include `#explore`, `#onboarding`, `#reports`, `#profile`, and `#alerts`. Screens and major states:

1. **Splash** – brand mark, orbit animation, tagline/loading transition.
2. **Welcome / public entry** – language toggle, Pakistan atlas illustration, create account, sign in, public drought explore.
3. **Register / Login** – phone number, OTP continuation, Google and email options; login adds password recovery and authentication-state preview.
4. **OTP verification** – six-digit entry, edit number, resend countdown, incorrect/expired/loading states.
5. **Role selection** – Farmer or Citizen; links to NDMA/government and NGO/organization access.
6. **Government access** – government login/request path; institutional identity and verification form.
7. **Government status** – pending/active/restricted approval states and follow-up actions.
8. **Organization access** – public information entry or request a briefing; briefing form and public-access boundary.
9. **Profile onboarding** – personal details (name, phone, province, district/locality, language), then farmer details (crop, farming district, farm size, water source); citizen flow skips farm step.
10. **Review details** – review/edit details before completion.
11. **Completion** – successful onboarding acknowledgement, then dashboard.
12. **Email auth** – email registration/sign-in mode and validation/error states.
13. **Password recovery** – recovery email workflow and sent/error state.
14. **Authentication edge-case gallery** – preview states for OTP and account state. This is prototype-only.
15. **Public explore** – lazy-loaded public map/insights experience, also directly available from welcome and organization flow.
16. **Farmer dashboard** – lazy-loaded after signed-in/demo path.

Shared auth UI in `App.tsx`: `Icon`, `BrandMark`, `Button`, `Field`, `SelectField`, `TopBar`, `ScreenTitle`, `Progress`, and `AtlasIllustration`. `PhoneStatusBar` and `StartupLoading` are also separate shared presentation components.

### Dashboard and operational panels (`src/FarmerDashboard.tsx`)

Bottom destinations are **Home**, **Explore**, **Reports**, and **Profile**. Home is a dashboard with weather, drought status, district/field summaries, advisory, irrigation, notifications, and report shortcuts. Navigation panels and nested workflows:

- **Advisor** – crop question/chat, answer/error/loading states, related explore context.
- **Irrigation** – schedule/routine and event views, field selection, add/edit schedule and irrigation event interactions.
- **Weather** – forecast detail.
- **Drought** – local drought detail/history.
- **Alerts / notifications** – notification center and notification detail/push-preview views.
- **Fields** – saved field list and field detail/edit paths.
- **Explore** – map, district insight screens, search/layer/about sheets.
- **Reports** – report list, new report wizard, tracking/detail.
- **Profile** – account hub and settings sub-screens.

Farmer-only features are guarded by the reference role. Non-farmer profiles use public Explore/Profile routes. Reference dashboard has a simulated offline/cache/scenario layer and sample local data.

### Explore module (`src/explore`)

- Map landing view with Pakistan/province/district selection and severity, NDVI, moisture, rainfall layers.
- District overview, historical journey/trends, future outlook/predictions, district weather, and alert detail (`ExploreView`: overview/history/outlook/weather/alert).
- Search sheet with province filters and district results; layer selector; about/reference and demo/state controls.
- Loading, error/retry, offline cached snapshot, unavailable/no-data states.
- `PakistanMap.tsx` renders map boundaries from `public/data/pakistan-geography.json`; `ExploreInsights.tsx` renders trend/weather narratives.

### Reports module (`src/reports`)

- Reports list with status counts/tabs, search, date/district filters, empty/loading/error/offline cases.
- Intro/education, category selection, location/district selection (manual and user-triggered GPS), description/impact details, optional photos, review, confirmation, success receipt, tracking/detail and timeline.
- Seven environment report categories, with farmer-only crop damage/irrigation categories. Existing report model/service includes drafts, local example data, validation, references and statuses. Report README documents intended safeguards, but all service behavior must be compared to Flutter's production repository before reuse.

### Notifications module (`src/notifications`)

- Notification feed with search and filters (all/read/unread), unread/read actions, snapshots, loading/storage/error/empty states.
- Notification detail, related report summary/actions, share/copy feedback, push notification preview (lock screen and shade).
- Feed uses model-generated/design examples and browser local persistence; preview contents are not server truth.

### Account module (`src/account`)

Sub-screen enum and inventory: **main**, **edit profile**, **farm/fields**, **password**, **phone/OTP**, **notification preferences**, **language**, **privacy**, **help**, **about**, **updates/release**, **terms**, **policy**, and **switch role/account**. Also includes loading, missing/setup, offline/save-error and role/access approval/suspension previews. `account-ui.tsx` provides select, row, switch, avatar, and dialog primitives.

### Other React modules/assets

- `dashboard-ui.tsx`: Glyph, Action, IconAction, Heading, Section, Input, Select, Notice, Empty, Brand.
- `dashboard-data.ts`: prototype types, profile/field/forecast/advisory sample data, browser local-storage helpers.
- Assets under `public`: `images/wheat-field.jpg`; fonts Manrope, Outfit, Noto Nastaliq Urdu (WOFF2 and license texts); `data/pakistan-geography.json`; `data/app-release.json`; favicon SVG. The atlas/brand/map and many illustrations/icons are inline SVG/CSS, not standalone images.
- React runtime dependencies are React/React DOM 19; Vite/TypeScript/Tailwind 4 are build tooling. These are not Flutter dependencies.

## Existing Flutter architecture

### Structure

- `lib/main.dart`, `lib/firebase_options.dart`: startup and app configuration.
- `lib/core/config`: `AppConfig` and build-time `SupabaseConfig`.
- `lib/core/design`: `AppDesign`/`AppCopy` and `WorkflowCopy`.
- `lib/core/services`: local preferences, Firebase-ID-token-to-Supabase bridge, linked-account gateway.
- `lib/core/utils`: Pakistan phone formatting/utilities.
- `lib/features/auth`: auth gate, Firebase auth service, application role, auth screens and OTP/field/button/animation widgets.
- `lib/features/shell`: app shell, profile loading/error wrapper, bottom destinations.
- `lib/features/home`, `alerts`, `advisory`, `complaints`, `profile`, `language`, `Splash`: existing UI feature modules.
- Complaints/profile use models, repository interfaces/implementations and services; existing tests cover auth, profile, complaints, bridge and navigation contracts.
- `assets/images`, `assets/animations`, `assets/videos`: current app assets declared in `pubspec.yaml`.
- Platform scaffolding is present for Android, iOS, Windows, macOS, Linux and web.

### Startup, navigation and state

`main()` initializes Firebase, Supabase bridge, Google Sign-In, and `LocalStorageService`, then builds `MaterialApp`. Startup goes to `SplashScreen`, which checks auth and routes through `AuthGate`/`AppShell`. `AppShell` uses a `StatefulWidget`, local selected-tab index, `IndexedStack`, Firebase token-change listener, lifecycle refresh, and profile future. There is no app-wide Provider/Riverpod/BLoC or declarative router found; feature state is primarily `StatefulWidget`/`setState`, streams/futures, and `ValueNotifier` for language. Preserve these established contracts during visual work.

### Production integrations

- **Firebase**: Core, Auth (phone OTP and Google/email flows), Firestore profile/access-request/complaint paths, and Storage for complaint evidence. Firebase options and Android service config exist.
- **Supabase**: initialized as Firebase-authenticated third-party bridge; profile, access-request, and complaint repositories exist with migration/build flags. `useSupabaseProfiles` and `useSupabaseAccessRequests` default false, so corresponding service paths may still use Firestore. Complaint repository/service supports mock, Firestore, and Supabase adapters (inspect current selection before migration).
- **Other APIs**: `lib/chat/chat_api.dart` provides authenticated chat HTTP client; `AppConfig.baseUrl` is a placeholder (`http://YOUR_FASTAPI_SERVER`). No production notifications/maps/forecast integration was identified in Flutter sources audited.
- **Local persistence**: `shared_preferences` through `LocalStorageService` for language and other small local settings.

### Existing screen and reusable-widget inventory

- Screens: Splash; welcome; phone; OTP; email auth; linked sign-in methods; home; alerts; advisory; complaints hub; submit complaint; complaint detail; complaint success; profile; profile edit/setup; access request; settings; language.
- Common design widgets: `AppSectionHeader`, `EmptyState`, `StatusCard`, `ActionTile`.
- Auth widgets: `AuthButton`, `AuthTextField`, `OTPInput`, `OTPBox`, `ResendTimer`, `VerifyButton`, `GoogleLogoIcon`, `SuccessAnimation`, `ErrorAnimation`.
- Complaint widgets: `ComplaintCard`, `ComplaintCategorySelector`, `ComplaintStatusBadge`, `ComplaintSummaryCard`, `ComplaintTimeline`, `EvidenceUploadCard`.
- Profile: `ProfileReadView`; service/repository abstractions and mappers for user profiles/access requests.
- Existing dependencies include Firebase, Supabase, Google Sign-In, `image_picker`, `flutter_svg`, Lottie, video player, HTTP, `iconsax`, URL launcher, localization/intl, shared preferences, recording, and path provider.

## React-to-Flutter screen mapping

| React reference surface | Flutter production match | Audit disposition |
|---|---|---|
| Splash | `SplashScreen` | Exists; compare logo/background/animation and timing. |
| Welcome, language | `WelcomeScreen`, `LanguageScreen` | Exists; redesign presentation while retaining established route and persistence. |
| Register/login, phone, OTP | `PhoneScreen`, `OTPScreen`, `EmailAuthScreen`, `FirebaseAuthService` | Core flows exist. Google/email are integrated differently from React; preserve real Firebase identity behavior. |
| Role selection and onboarding | `ProfileSetupScreen`, `ApplicationRole`, `AccessRequestScreen` | Partial. No equivalent full reference role-choice/onboarding sequence or government/NGO access funnel in one screen flow; reconcile role claims and access-request production policy. |
| Government access/status | `AccessRequestScreen`, profile/access-request services and repository | Partial data/workflow foundation; dedicated branded access/status UI likely needs new screens. Avoid copying simulated approval status. |
| Organization access/briefing | No equivalent identified | New screen(s) required only if within approved migration scope; React UI is informational/demo and has no production submission service in Flutter. |
| Profile onboarding/review/completion | `ProfileSetupScreen`, `AuthGate`, `AppShell` | Partial; confirm required profile fields and completion navigation against Firebase profile contract. |
| Password recovery and auth edge gallery | `EmailAuthScreen` may cover auth recovery; no edge gallery | Recovery screen/state needs comparison; edge gallery is demo tooling, exclude from production. |
| Home dashboard | `HomeScreen`, `AdvisoryScreen`, `AlertsScreen`, `ComplaintsScreen` | Partial; major React farm dashboard cards/field context, weather, drought and irrigation workflows need mapping or new UI. Keep data backed by existing APIs only. |
| Explore map + district insights | None found in Flutter `lib` | New feature/screens and map/geography renderer required. React geography JSON is an asset candidate, not installed in Flutter. |
| Reports hub/list/details | `ComplaintsScreen`, `ComplaintDetailScreen` | Closest existing match. Flutter repo currently models drought complaints; align types/statuses/data contract before replacing labels/layout. |
| Report wizard and location/photos | `SubmitComplaintScreen`, `EvidenceUploadCard`, complaint category model | Partial. Existing image-picker upload path can be retained; district map/GPS, multi-step draft/review and full category parity may need additions. |
| Notifications center/detail/push previews | `AlertsScreen`, `AdvisoryHintNotification` | Partial. No push-notification provider/integration found in Flutter dependencies/source. Feed and permission/settings designs may require new widgets/service; don't use React sample feed as real data. |
| Profile/account/settings | `ProfileScreen`, `ProfileEditScreen`, `SettingsScreen`, `LanguageScreen`, `LinkedSignInMethodsScreen`, `AccessRequestScreen` | Broad but partial match. Privacy/help/terms/update screens and account-switch workflow are not clearly present. |
| Advisor/chat | `AdvisoryScreen`, `ChatApi` | Existing integration; restyle without changing request/auth contract. |
| Irrigation/fields/weather/drought panels | No equivalent dedicated Flutter screens identified | New UI and potentially backend contracts required; current `home_screen.dart` is not equivalent to the rich React prototype panels. |

## Design system audit

### React reference tokens

Core palette declared in `src/dashboard.css`: forest `#173E2C`, deep `#143727`, green `#36734C`, paper `#F8F9F4`, white `#FFFFFF`, text `#253A2C`, muted `#6F7868`, border `#E5E8DF`, sage `#EDF2E3`, soft green `#E5EDDB`, lime `#CFDF9E`, gold `#EFCF84`, gold soft `#F8F1DD`, blue `#5D8C97`, blue soft `#EDF3F3`, danger `#A34832`, danger soft `#F8EAE3`. Shared radius 22px; floating dock height 78px, bottom safe-area offset, 18px gutter, 28px radius. Dashboard home adds blended canvas/cream/sage/water colors. Auth `index.css` also defines separate `--ink #12160F`, `--ink-soft #596052`, `--paper #F7F8F2`, `--line #DCE1D3`, `--green #3F8C2C`, `--green-dark #0B3D1E`, lime `#8DC152`, sun `#F2C230`, clay `#C1442D`, blue `#52889A`; reconcile overlapping palettes into a single Flutter token set rather than duplicating both.

### Typography, layout and localization

- Manrope (body), Outfit (display/headings), Noto Nastaliq Urdu (Urdu); React uses responsive mobile page padding, rounded cards, subtle borders/shadows, compact labels, large Outfit headings, floating bottom dock and safe-area insets.
- React is English/Urdu bilingual with RTL and font-specific layout adjustments. Flutter supports `en`/`ur` locales and language selection, but `AppDesign` currently uses generic `sans`; custom fonts are not declared in `pubspec.yaml`.
- Flutter baseline differs: Material 3, green `#2E7D32`, dark green `#1B5E20`, soft green `#E8F5E9`, canvas `#F7F9F6`, ink `#17321D`, muted `#64716A`, border `#DCE5DC`, 18px radius, 20px horizontal padding, generic sans. Token alignment should be centralized before screen-by-screen styling.

## Assets, fonts and dependency gaps

### Current Flutter assets

Declared: `assets/images/Agriwatch logo.png`, `assets/images/google_logo.svg`, `assets/videos/0731_fixed.mp4`, and all `assets/animations/`. Launcher config points to `assets/images/AgriWatch Icon.png` (present in the folder but not separately listed under the asset bundle). Current assets do not include the reference wheat-field image, three fonts, or Pakistan geography JSON.

### Likely migration assets

- Manrope and Outfit WOFF2 plus Noto Nastaliq Urdu WOFF2: need Flutter-compatible font assets/weights and `pubspec.yaml` font declarations if visual parity is approved; include source license notices.
- `wheat-field.jpg`: home/dashboard visual candidate; currently absent from Flutter.
- `pakistan-geography.json`: needed for equivalent map boundary view; currently absent from Flutter. Review file size/license and Flutter parsing/render approach before adopting.
- Existing Flutter logos/animations may overlap React inline brand art; compare visually before duplicating assets. Inline SVG map/illustrations/icons would need a Flutter-native rendering or asset recreation approach.
- Existing `app-release.json` and favicon are web-specific; no apparent Flutter UI requirement.

### Dependency gaps to decide after approval

- No map/geospatial renderer, geolocation/GPS, local file picker beyond image picker, or push notification package is declared. The React map is a custom SVG boundary map, so map provider SDK is not automatically required; choose based on target interaction and data source.
- `image_picker` already supports the current complaint-evidence path; no additional image-picker dependency should be presumed.
- Existing `http` can support current API clients. No state-management or routing package is present; do not add one unless architecture review shows it is needed.
- Do not install anything during this audit. Validate exact need and platform constraints in a later implementation change.

## Recommended implementation sequence

1. **Approve scope and mapping**: confirm which reference areas are in production migration scope (current Flutter capability set vs all prototype modules). Resolve institutional/public access requirements and farmer/citizen role support.
2. **Contract baseline**: document current Firebase profile/role claims, complaint categories/statuses, upload path, advisory API and Supabase rollout flags. Keep production service/repository behavior as source of truth.
3. **Foundation**: add centralized Flutter color/type/spacing/radius tokens; establish common screen scaffold, app bar, cards, buttons, form fields, status/empty/loading/error patterns, and EN/UR RTL behavior. Preserve current Material 3 navigation/state architecture unless explicitly changed.
4. **Auth/onboarding**: migrate welcome/auth/OTP/profile setup surfaces, testing real Firebase OTP/Google/email and profile/access-request workflow in each state.
5. **Shared shell and Home**: align bottom navigation and dashboard with current live screens, then restyle Home and wire existing advisory/alerts/reports without importing sample data.
6. **Reports**: map React report journey onto complaint entities/repositories; deliver list, categories, wizard, evidence, location, review, receipt and detail while retaining RLS/backend contract and existing upload behavior.
7. **Explore**: adopt/recreate geography asset, implement map/search/layers/district insights and error/offline behavior; define real data provider/API first. Avoid presenting demo values as live forecasts.
8. **Account/profile**: migrate profile, farm details, account settings, language, linked methods, access-request status and support/legal items as product-approved.
9. **Notifications and other panels**: implement only after defining production notification source/permissions; then advisor, irrigation, weather, fields and drought screens against verified APIs.
10. **Parity and regression review**: compare English and Urdu screens at small/large phone sizes, safe areas, keyboard/form errors, loading/offline/data states, navigation return paths and existing regression contracts. Implementation work should add/adjust tests only when asked.

## Potential technical issues / decisions

- **Scope mismatch**: reference has significantly more screens than Flutter production currently implements. Many reference screens represent demos, not production requirements.
- **Auth differences**: React local demo allows bypass/simulated OTP, Google and email outcomes; Flutter uses Firebase sessions, OTP, Google sign-in, claims, linked identities and profile-gating. Preserve Flutter auth semantics.
- **Backend mismatch**: React report/explore/notifications rely partly on sample/local browser data. Flutter has active Firestore/Supabase abstractions and schema migrations. Mapping UI must not silently alter data contracts, identity keys, categories, security rules or backend rollout flags.
- **Role model mismatch**: React offers farmer/citizen plus officer/org preview flows. Flutter application-role/access-request implementation may represent different accepted production roles. Confirm product/security decisions before adding routes.
- **Geography**: React fetches a bundled GeoJSON/JSON boundary dataset then renders SVG with custom map positioning. Flutter needs an explicit asset loading, projection, hit-testing, zoom/pan and performance decision; no map package currently exists.
- **Device features**: location, camera/gallery permissions, SMS OTP autofill, notifications and Android/iOS lifecycle/safe-area behaviors need native parity checks. Current `image_picker` exists; geolocation/push providers do not appear present.
- **Fonts and Urdu**: bundled Urdu Nastaliq affects baselines, line height, card height, direction, icon placement and scrolling. Current Flutter strings show evidence of mojibake in Urdu literals in several files; audit/fix localization encoding as a separate targeted change.
- **Design drift**: React auth and dashboard/module styles have overlapping, different palettes and many per-module CSS overrides. Use the design-system palette with product review; don't mechanically copy all raw CSS constants.
- **Flutter platform/config**: `AppConfig.baseUrl` is a placeholder; Supabase values are build-time defines, and migration flags default off. Visual migration cannot assume these services are configured in every build.
- **Working tree**: generated platform registrant files are already modified. Avoid unrelated regeneration/formatting and inspect status before any later write.

## Audit completion

The migration plan records the source inventory, current Flutter structure/integrations/widgets, screen mappings, design tokens/assets/dependencies, implementation sequence, and risks. No existing Flutter source was modified and no dependencies were installed.
