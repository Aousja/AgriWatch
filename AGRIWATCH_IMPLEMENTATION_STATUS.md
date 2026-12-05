# Hosted readiness and web integration - 2026-12-05

**Controlled Project A pilot exercised with signed demo sessions.** Nine synthetic Firebase personas and six synthetic native Supabase identities signed in. The five demonstration organizations received expiring, scoped memberships without changing the legacy admin list. Signed backend workflows passed for crop damage through closure, irrigation routing, PDMA/NDMA escalation, explicit NGO assignment, rejection and revocation, and two-account farm persistence. These were real provider sessions invoking the shared backend contracts. Physical Android and positive protected-admin acceptance remain pending. General production flags remain disabled. Logout now opens sign-in directly and clears the previous route stack.

**Project A pilot schema deployed December 5, 2026.** The approved single transaction committed after verifying the target, both SQL hashes, a fresh preflight, catalog drift and a native recovery archive. The read-only postflight found 17 new RLS-enabled tables, 23 new functions and zero pilot enrollments, bindings, cases or mobile workspaces. Legacy data fingerprints and policies matched. Authority, farm persistence, Supabase profile and Supabase request flags remain disabled. No demo accounts or complaints were created. The hold notes below are historical. [Recovery and deployment evidence](supabase/proposals/HOSTED_AUTHORITY_HANDOFF.md)

On the owner's renewed approval, the same Project A target, SQL hashes, zero-failure preflight and unchanged catalog were verified again. The recovery gate still blocks execution: physical backup inventory is empty and PITR remains disabled. A restorable Project A backup or verified recovery point is the outstanding prerequisite. The prior approval remains recorded.

**Project A deployment is on hold at the recovery check.** The owner approved the reviewed schema batch for `gtbfmrefgwodphjurvdq`. The target, both SQL hashes, fresh preflight and catalog comparison matched. The backup listing returned no physical backups with PITR disabled. The logical dump could not run because Docker and Podman were unavailable. The schema batch was not sent. Pilot and mobile farm tables remain absent. No demo accounts, test complaints, enrollment or feature changes occurred. [Deployment readiness record](supabase/proposals/HOSTED_AUTHORITY_HANDOFF.md)

Project A is the only hosted backend. Project B is outside the project and must remain untouched. The locally assembled, atomic Project A batch adds the missing farm and Authority objects with an initially empty pilot list. Component migrations, postflight, enrollment and rollback are documented. Schema execution and demo enrollment await approval. The previously installed language screen awaits manual acceptance. [Deployment order and rollback](supabase/proposals/HOSTED_AUTHORITY_HANDOFF.md)

# Authority implementation and installed language update - 2026-12-04

Local implementation now includes the Authority workspace, capability/state-gated case actions, membership selection, actual history/notifications, canonical identity binding adapter, staged web RPC adapter, automatic compatible-category routing adapter, and feature-gated reporter organization tracking/replies. The SQL candidate, protected web membership approval/revocation and non-destructive rollback are locally tested. Details and activation limits: [Authority rollout](supabase/proposals/AUTHORITY_ROLLOUT.md). This is not a hosted deployment; existing identity providers, names, roles, complaint and farm ownership remain unchanged.

Configured debug APK installed successfully on Redmi `428a4f1b` using `adb install -r`, without clearing data or uninstalling. Backup: ignored `.local/installed-before-authority-stage.apk`. App opened for manual language verification. Installed APK SHA-256 matches the built artifact: `3f2f325758c66a8fefadad6f21ea0b041c441ef854e006a895b151f82856be95`. New backend activation flag remains off. The installed APK contains the language correction and Authority UI prepared at build time; subsequent local routing/approval additions remain in the reviewed source checkpoint, not a claimed enabled device backend.

Fresh full Flutter suite: 93 passed, 1 skipped. Functions suite: 37 passed. Full Flutter analysis: no issues. Isolated Authority and farmer ownership/persistence database checks passed. App Language still awaits the owner's manual acceptance; the six earlier device PASS results remain the baseline. No push, hosted migration, production test data, identity grant or deployment was performed.

---

# Revised role architecture and typography - 2026-12-04

Latest owner device acceptance: Home, Reports, Profile, Explore, Navigation and Farmer tools PASS. App Language needs typography correction only; the owner confirmed its other behavior works. Reduced language fonts, separated English/Urdu text directions and font families, and preserved the 230 x 230 logo. Ten local regression/render checks passed and targeted analysis is clean. Device re-acceptance and installation of this revision remain pending; do not claim App Language PASS yet.

Recommended three mobile account types, web-only system administration, organization membership/capabilities, navigation, complaint routing and additive backend requirements are recorded in [system architecture](AGRIWATCH_SYSTEM_ARCHITECTURE.md#revised-role-decision-2026-12-04) and [reporting workflow](AGRIWATCH_REPORTING_WORKFLOW.md#revised-routing-contract-2026-12-04). These are reviewed source-based recommendations, not deployed Authority functionality. The current UUID-based PDMA case permissions do not automatically authorize approved Firebase institutional users. No identity migration or grant was performed.

Project A remains primary. Read-only management verification again returned HTTP 401; exact hosted catalog inspection and a concrete migration diff are prerequisites to requesting deployment approval. Existing identities, CMP records and working Reports retrieval remain intact. Scope deviations are recorded for team/supervisor review, and the earlier agreed scope is explicitly marked as historical where superseded.

---

# Physical-device correction stage - 2026-12-04

Historical checkpoint: 3f919a9. The current owner decision limits AgriWatch to Project A and excludes any use of Project B.

## Confirmed root causes

Reports: physical Redmi runtime logged '[SupabaseComplaint] list SELECT not sent', urlConfigured=false, publishableKeyConfigured=false. The pulled installed APK matched the local debug APK by SHA-256 and contained neither known Supabase host. No failing backend HTTP request existed for this symptom: build-time client configuration was omitted. Existing .local/flutter-defines.json points to A. New scripts/build_configured.ps1 validates configuration, rejects privileged keys and builds debug/release/web with the defines file. An actual configured-device request remains the acceptance gate.

Greeting: Home used a role-based branch that rendered the name only for farmers and forced 'General Public' for citizens. Owner confirms Profile already shows the registered name. Home now uses the same loaded profile for all roles, first-name display, neutral Welcome and profile-completion action if missing. Existing ShellProfileView loading and account/session refresh remain intact; no name migration was needed.

## Implemented client changes

- Local language proportions: heading 26, support 15, option labels 17, action 15.5 and minimum 52 height; logo remains 230x230. Scrollable content and scalable button height preserve accessibility. Selection exposes button/selected semantics.
- Profile: remove unavailable Refer a Farmer and Change phone actions; move institutional request into Account & Security; remove main-card refresh and duplicate linked-sign-in entry. Keep edit, reports, language, notifications information, privacy, Help/About and confirmed logout. Account-only Settings avoids repeated preferences/support/logout; linking and recovery remain.
- Farmer-only My Fields/Irrigation Plans call the existing mounted Home workspace, avoiding duplicate caches or temporary repositories. Citizens do not receive these entries.
- Developer bridge write-test UI now requires ENABLE_DEVELOPER_TOOLS as well as debug/configured mode.
- Report list retains existing ownership query, mapping, error/empty/retry states; a stale-account response is rejected and successful debug reads log only a count.

## Architecture and blocked deployment

See AGRIWATCH_SYSTEM_ARCHITECTURE.md, AGRIWATCH_BACKEND_CONSOLIDATION.md, AGRIWATCH_REPORTING_WORKFLOW.md. Afaq source exists locally with several worktrees, including personal Firebase and verified identity-link experiments. A separate third web repository is not established. Both management probes freshly returned HTTP 401. No hosted migrations, identity cutover, profile flags, test accounts, report writes or institutional permission changes were applied. Firebase remains current session authority on mobile; native Supabase consolidation is designed, not claimed deployed. Hosted farm persistence remains PENDING HOSTED DEPLOYMENT.

## Verification in progress

88 Flutter tests passed / 1 skipped, focused feedback tests 8 passed, farm local PostgreSQL tests passed, Afaq report contracts 4 passed, identity-link/staging/client tests 16 passed. Analysis and final configured builds are being collected. Physical phone connected, existing failure reproduced in logs; automated taps denied INJECT_EVENTS. Updated APK/device acceptance will be recorded after observation. Do not confuse historical builds below with current results.

---

# Recovered progress audit - 2026-12-04

This section is the authoritative recovered status. All material below the historical-record divider is retained for provenance; older statements about temporary editing, required acreage, absent repository wiring, test counts, icon workarounds and untested live advisory are superseded here.

Scope: read-only inspection of application, Git, session history and existing artifacts, with only the two requested status reports updated. No application code, migration, configuration or backend was changed; no test/build/deployment or live account operation was rerun in this audit. Hosted state is the last observed state, not a fresh remote inspection.

## 1. Recovered session and completed work

Recovered the prior implementation session `01a23fb8-980d-7ad3-897a-2ba4910656ca` from `C:/Users/Syed Faheem Hyder/.codex/sessions/2026/12/04/rollout-2026-12-04T11-23-12-01a23fb8-980d-7ad3-897a-2ba4910656ca.jsonl`, including its closing report. Git HEAD is `425176f` (2026-10-12); the implementation remains uncommitted. The working-tree inventory includes earlier migration sessions as well as the last continuation, so it cannot all be attributed to one session.

The last continuation completed exact-request retry after an unconfirmed save, queued newer edits, account-epoch guards, unsaved-deletion reload confirmation, secure record IDs, schedule editing/removal, manual completed-watering entry/edit/confirmed deletion, preservation of recorded history and legacy irrigation methods, Profile -> My Reports, and environmental dataset/horizon/coverage presentation with mapped-only numeric-data rejection. It added the third migration and extended regression tests.

Earlier recovered work already present includes the shared visual system, reference welcome artwork and fonts, four-tab navigation, public Explore and bilingual boundary search, field CRUD, optional acreage, environmental repository/panels, onboarding review, recovery UI, draft guards and the normal icon-tree-shaking fix. Do not reimplement these.

## 2. Files created or modified

The exact Git-reported inventory captured by this audit appears below. `M` means tracked modification; new paths are untracked, not missing files. Generated plugin files are reported modified by Git status although the ordinary text diff does not show substantive changes for them. Ignored `.local` logs, disposable test artifacts and `build` outputs are evidence, not included in the source inventory. The two requested report files were already untracked before this audit.

## 3. Supabase field and irrigation persistence

Implemented in source, but not operational on the last checked hosted deployment. `FarmWorkspaceRepository` maps fields, routines and events and calls `read_farmer_workspace` / `save_farmer_workspace`. Home automatically loads and saves configured farmer workspaces, uses revisions, preserves unconfirmed requests and edits on errors, and exposes retry/reload. Account guards prevent stale callbacks crossing users. Fields/routines/events have real relational SQL storage rather than SharedPreferences persistence.

Activation requires configured Supabase, `USE_SUPABASE_PROFILES=true`, `ENABLE_FARM_PERSISTENCE=true`, and trusted farmer rows in `mobile_firebase_profiles`. Source defaults leave the gates off; the saved build is documented as using Firestore profiles. Builds alone do not enable persistence. Unconfigured Home refuses new temporary farm editing. Do not silently change profile backends or assume existing Firestore profiles already exist in Supabase.

## 4. Migration creation versus application

| File | Purpose | Applied locally | Applied to hosted Supabase by recovered session |
|---|---|---|---|
| `supabase/migrations/20261203_farmer_workspace.sql` | Workspace/field/routine/event tables, ownership policies and read/save RPCs | Yes, isolated PostgreSQL WASM test | No |
| `supabase/migrations/20261204_farmer_workspace_hardening.sql` | Farmer/issuer/audience checks, atomic upserts, constraints, nullable acreage and history indexes | Yes | No |
| `supabase/migrations/20261205_farmer_workspace_retry.sql` | Exact save replay, anonymous-provider rejection, finite dates and private internal apply function | Yes | No |

The third filename is an ordering label; despite `20261205`, it existed and was tested in the December 4 session. `test/backend/farm_persistence.cjs` applies the existing profile prerequisite and all three farm migrations to an isolated disk-backed database. It tests policy isolation, rollback, stale revisions, replay and close/reopen persistence with synthetic claims. This is not hosted JWT-signature acceptance. The saved live evidence shows farm RPC HTTP 404; the prior session records management metadata HTTP 401. No remote migration was submitted/applied in that session. A 404 by itself is not an authoritative database migration-ledger inspection; deployment must begin with a fresh staging preflight.

## 5. Figma reference improvements

The actual reference exists at `../agriwatch-reference/AgriWatch Authentication Redesign` (React/Figma Make). Implemented improvements include shared colors/type/components and bundled English/Urdu fonts; contour/river/pin/crop welcome artwork; wheat outlook imagery; styled auth/OTP screens; real password recovery; workspace loading and splash fallback/reduced motion; Home/Explore/Reports/Profile navigation; bilingual Explore search, map hatching and honest unavailable legend; field/irrigation forms and confirmation flows; onboarding review/edit/save; report review editing and unsaved-draft protection; account Help/About/My Reports and logout confirmation; native status-bar styling; and an application-used icon catalog allowing normal tree-shaking.

These are completed individual improvements, not complete pixel or interaction parity. Eighteen English/Urdu Flutter widget renders exist. Full onboarding (canonical province/tehsil/crop/water-source flow), dashboard metrics, district charts/weather/alert detail, account screens, large text, accessibility and device gestures remain partial/unverified. Prototype data/auth/localStorage were not substituted for production services.

## 6. Existing backend preserved

Git diff against HEAD is empty for `backend`, `functions`, `firestore.rules`, `storage.rules`, `lib/chat`, auth services, complaint repositories and profile repositories. UI integration files did change. Firebase phone/Google/email authentication, token refresh, linked identities, trusted role/access handling, Firebase-to-Supabase bridge, default Firestore profiles/access requests, optional Supabase repositories, active Supabase complaint submission/list/detail contract and authenticated advisory ChatApi are preserved. ComplaintService still selects SupabaseComplaintRepository. Language preferences remain local settings.

Recovered live checks exercised disposable email signup/sign-in and bridge reads, own Firestore profile create/update/re-read, denied foreign profile access (403), report retrieval (200), advisory history (200) and one nonempty advisory response. They did not certify every preserved feature or submit a fabricated production report.

## 7. Latest verification

Saved final logs and `.local/final-stabilization-results.json` confirm: format exit 0; analysis no issues; Flutter tests 80 passed / 1 skipped; debug APK, release APK and normal tree-shaken web builds exit 0. All three farm migrations passed isolated database checks in the recovered session. Existing APK/web artifacts are present. See AGRIWATCH_REGRESSION_REPORT.md for exact evidence and limits. These results were recovered, not rerun. Release still uses debug signing; device acceptance is outstanding.

## 8. Incomplete functionality

Hosted farm rollout and signed-token ownership/restart acceptance; canonical field geography and fuller farmer onboarding; complete Figma/RTL/accessibility/device acceptance; live OTP/Google/recovery/session/logout checks; controlled live report submission/lifecycle and advisory attachments; real monitoring/history/weather/forecast data and map classifications; notification inbox/read state/push/preferences; report photos and extra metadata/categories/GPS; phone change, cross-service account deletion, institutional briefing, published policy/support/update integration; production release signing.

## 9. Backend versus AI integration

| Pending ordinary backend/data work | Pending AI/scientific-model integration |
|---|---|
| Deploy/verify existing farm SQL/RPCs and Supabase farmer profile readiness | Deploy validated drought predictions/forecasts and field-specific recommendations |
| Report photo storage and agreed metadata/category extensions | Supply actual model output fixtures, model/dataset versions, horizons, units and validated uncertainty |
| Notification feed/read state/push/preferences; account deletion/phone change/support workflows | Validate coverage, interpretation, thresholds and recommendation quality with the model team |
| Observation/history/weather transport adapter and authoritative geography/crosswalk | Connect real outputs behind the existing EnvironmentalRepository; do not infer readings from chat text |

Geography/provenance and server contracts are shared dependencies. The current general advisory service already works; it is not waiting for the future environmental model integration. Manual fields and watering require no AI. Preserve 126 mobile boundaries. Final matching is deferred until exports from `/content/drive/MyDrive/AgriWatch_V2/` arrive: 160 districts, 577 tehsils, 603 directly modeled settlements, and 145,506 mapped registry entries are distinct concepts, not interchangeable coverage guarantees.

## 10. Exact resume point

Resume the existing persistence rollout, not implementation from scratch: select/confirm the intended staging Supabase project and obtain working management authorization; run `supabase/rollout/farmer_workspace_preflight.sql` read-only; inspect actual migration history, profile readiness, Firebase third-party auth and existing policies. Review/apply only missing migrations in order against that staging schema. Verify two disposable farmers and a citizen with signed Firebase tokens, isolation, retries/revisions and restart persistence. Only then enable the two farm/profile gates in a staging build and perform device CRUD/history acceptance. Do not silently migrate Firestore users. Production rollout follows successful staging acceptance.

Independent next client work is reference parity/device/RTL/accessibility review; future AI work starts with the already documented catalog/fixture export. No application implementation or deployment is authorized/performed by this recovery audit.

## Exact working-tree inventory at audit

### Tracked modifications

- `lib/core/design/app_design.dart`
- `lib/core/design/workflow_copy.dart`
- `lib/features/Splash/splash_screen.dart`
- `lib/features/advisory/advisory_screen.dart`
- `lib/features/alerts/alerts_screen.dart`
- `lib/features/auth/auth_gate.dart`
- `lib/features/auth/screens/email_auth_screen.dart`
- `lib/features/auth/screens/linked_sign_in_methods_screen.dart`
- `lib/features/auth/screens/otp_screen.dart`
- `lib/features/auth/screens/phone_screen.dart`
- `lib/features/auth/screens/welcome_screen.dart`
- `lib/features/auth/widgets/auth_textfield.dart`
- `lib/features/auth/widgets/otp_box.dart`
- `lib/features/auth/widgets/otp_input.dart`
- `lib/features/auth/widgets/resend_timer.dart`
- `lib/features/complaints/screens/complaints_screen.dart`
- `lib/features/complaints/screens/submit_complaint_screen.dart`
- `lib/features/complaints/widgets/complaint_category_selector.dart`
- `lib/features/complaints/widgets/evidence_upload_card.dart`
- `lib/features/home/home_screen.dart`
- `lib/features/language/language_screen.dart`
- `lib/features/profile/screens/access_request_screen.dart`
- `lib/features/profile/screens/profile_edit_screen.dart`
- `lib/features/profile/screens/profile_screen.dart`
- `lib/features/profile/screens/profile_setup_screen.dart`
- `lib/features/profile/screens/settings_screen.dart`
- `lib/features/shell/app_shell.dart`
- `lib/features/shell/shell_profile_view.dart`
- `lib/main.dart`
- `linux/flutter/generated_plugin_registrant.cc`
- `linux/flutter/generated_plugins.cmake`
- `macos/Flutter/GeneratedPluginRegistrant.swift`
- `pubspec.yaml`
- `test/features/home_navigation_test.dart`
- `test/features/phase1_workflow_test.dart`
- `windows/flutter/generated_plugin_registrant.cc`
- `windows/flutter/generated_plugins.cmake`

### New / untracked files

- `.vscode/settings.json`
- `AGRIWATCH_AI_INTEGRATION_PLAN.md`
- `AGRIWATCH_APP_AUDIT.md`
- `AGRIWATCH_BACKEND_REQUIREMENTS.md`
- `AGRIWATCH_IMPLEMENTATION_STATUS.md`
- `AGRIWATCH_REFERENCE_PARITY.md`
- `AGRIWATCH_REGRESSION_REPORT.md`
- `MIGRATION_PLAN.md`
- `assets/data/pakistan-geography.json`
- `assets/fonts/Manrope[wght].ttf`
- `assets/fonts/NotoNastaliqUrdu[wght].ttf`
- `assets/fonts/Outfit[wght].ttf`
- `assets/images/pakistan-outline.png`
- `assets/images/wheat-field.jpg`
- `docs/geography/mobile_boundary_inventory.json`
- `docs/licenses/iconsax-LICENSE`
- `lib/core/design/app_colors.dart`
- `lib/core/design/app_components.dart`
- `lib/core/design/app_icons.dart`
- `lib/core/design/app_typography.dart`
- `lib/core/design/unsaved_changes_guard.dart`
- `lib/core/services/record_id.dart`
- `lib/features/auth/screens/password_recovery_screen.dart`
- `lib/features/auth/widgets/confirm_sign_out.dart`
- `lib/features/auth/widgets/welcome_atlas.dart`
- `lib/features/explore/explore_screen.dart`
- `lib/features/explore/models/district_labels.dart`
- `lib/features/explore/models/environmental_record.dart`
- `lib/features/explore/models/explore_geography.dart`
- `lib/features/explore/models/geographic_crosswalk.dart`
- `lib/features/explore/services/environmental_repository.dart`
- `lib/features/explore/services/explore_geography_service.dart`
- `lib/features/explore/widgets/environmental_panel.dart`
- `lib/features/fields/models/farm_field.dart`
- `lib/features/fields/repositories/farm_workspace_repository.dart`
- `lib/features/fields/screens/field_form_screen.dart`
- `lib/features/fields/screens/fields_screen.dart`
- `lib/features/irrigation/models/irrigation_event.dart`
- `lib/features/irrigation/models/irrigation_routine.dart`
- `lib/features/irrigation/screens/irrigation_screen.dart`
- `lib/features/irrigation/screens/watering_event_form_screen.dart`
- `lib/features/profile/screens/app_information_screen.dart`
- `lib/features/shell/workspace_loading_screen.dart`
- `scripts/build_icon_catalog.cjs`
- `scripts/geography_inventory.cjs`
- `supabase/migrations/20261203_farmer_workspace.sql`
- `supabase/migrations/20261204_farmer_workspace_hardening.sql`
- `supabase/migrations/20261205_farmer_workspace_retry.sql`
- `supabase/rollout/farmer_workspace_preflight.sql`
- `test/backend/farm_persistence.cjs`
- `test/features/environmental_panel_test.dart`
- `test/features/farm_home_persistence_test.dart`
- `test/features/farm_workspace_test.dart`
- `test/features/manual_irrigation_test.dart`
- `test/features/migration_safety_test.dart`
- `test/features/onboarding_review_test.dart`
- `test/features/ui_migration_test.dart`

---

# Historical implementation records (superseded where inconsistent)

# AgriWatch implementation status

## Current stabilization continuation — 2026-12-04 (supersedes historical rows below)

This is incremental work on the existing application. It is **not a declaration of final application completion**. Detailed verification commands and final build results are recorded in AGRIWATCH_REGRESSION_REPORT.md.

Implemented in this continuation: safe database save replay; exact unconfirmed-request retention before queued newer edits; guards against stale account-screen callbacks; reload confirmation for unsaved empty-workspace deletions; secure 128-bit record IDs; manual completed watering with past dates and preserved status; confirmed record deletion; schedule editing/removal without history loss; legacy-method preservation; Profile → My Reports; environmental dataset/horizon/coverage presentation and mapped-only measurement rejection. Existing Firebase bridge, report and advisory implementations remain intact.

| Module | Implementation / visual parity | Backend integration | Automated verification | Live verification | Remaining issues / AI / future work |
|---|---|---|---|---|---|
| Firebase auth/session | Existing real flows retained; visual partial | Existing Firebase Auth + third-party Supabase token bridge | Existing role/session/token regression suite retained | Two disposable signups, returning email sign-in and bridge reads passed | Device OTP/Google/session restart, recovery delivery and logout acceptance pending; no AI dependency |
| Profile/onboarding | Review/edit/save retained; visual partial | Current Firestore defaults preserved; optional Supabase profiles unchanged | Existing profile/onboarding/retry tests retained | Disposable farmer/citizen profile create/edit/re-read passed; foreign profile read denied 403 | Full farmer/location onboarding and canonical geography pending; no AI dependency |
| Fields | CRUD and account-save lifecycle implemented; visual partial | Relational SQL/RPC prepared; **not hosted** | PostgreSQL restart/ownership/replay/rollback tests pass; Flutter persistence tests extended | Hosted farm RPC 404; management authorization 401 | Approved staging target/authentication and trusted Supabase profile readiness required; default deployed build still does not persist farm data |
| Irrigation/history | Schedule CRUD; manual record CRUD; history preservation; visual partial | Same farmer-owned relational store | New manual-history/removal tests pass; SQL cascades and history updates tested | Not hosted | Same rollout dependency; manual functionality has no AI requirement; future advice must use a separate validated recommendation contract |
| Citizen/farmer dashboards / guest | Existing navigation retained; misleading storage copy corrected; partial parity | Real service entry points retained; environmental data unavailable | Existing navigation/narrow-screen tests plus local English/Urdu renders | No device interaction verified | Complete visual/large-text/gesture acceptance; real observations for metric cards |
| Reports/tracking | Existing real wizard/list/detail preserved; partial parity | Active Supabase report adapter retained | Existing ownership/mapping/submission/retry tests retained | Both disposable accounts can retrieve their report lists; no fabricated reports submitted | Controlled staging submission/lifecycle acceptance; photos/extra metadata need separate backend approval; no AI dependency |
| Advisory | Existing authenticated API retained; visual partial | Existing ChatApi route and Firebase token provider unchanged | Existing token refresh/response tests retained | Authenticated history reads pass for both disposable accounts; one general question returned a nonempty answer (200) | Device messaging/attachments and response quality acceptance; environmental context contract separate |
| Explore/environmental panels | Loading/error/retry/provenance/coverage wiring; partial visual parity | Existing repository with honest unavailable default; no invented endpoint | District-race/provenance/crosswalk tests retained; mapped-only measurement rejection added | No model API available | Authoritative catalog, actual output schemas/units/provenance, adapter and coverage thresholds |
| Geography | Existing 126 boundaries preserved; crosswalk architecture prepared | Colab/Drive V2 files not exported locally | Existing catalog and ambiguity tests retained | No authoritative comparison possible yet | Final crosswalk explicitly deferred by user; export requirements in AI plan |
| Notifications/preferences | Honest unavailable UI; reference inbox incomplete | No connected inbox/read-state/push/preference service | Existing unavailable-state tests retained | Not connected | Separately approved normal backend infrastructure; not inherently an AI feature |
| Account management/help | Profile/recovery/link/logout paths retained; My Reports added; partial parity | Existing Firebase identity services; no new deletion workflow | Existing reset/confirmation/failure tests retained | Profile API checks only | Reauthentication + cross-service deletion/phone-change workflow, support/policy/update sources; separate approval |
| Builds/localization/accessibility | Existing native status bar, design system and icon catalog preserved | No service changes | Final format/analyze/tests/debug/release/web outcomes in regression report | No Android device | Release build uses existing debug signing; full Figma, accessibility and live acceptance remain incomplete |

**Persistence answer:** local SQL retains fields, schedules and history after database close/reopen. Flutter is wired to it only in appropriately configured builds. No hosted migration was applied; the current saved build configuration is still Firestore-profile based and farm persistence is gated. Enabling a flag alone cannot bridge that deployment/profile-readiness gap.

Final stable-source verification: **80 Flutter tests passed, 1 skipped; no analyzer issues; debug APK, release APK and normal tree-shaken web build all succeeded**. SQL policy/replay/restart checks passed separately. Release signing remains the existing debug configuration. See the regression report for live test scope and limitations.

**Geography answer:** authoritative V2 data lives in `/content/drive/MyDrive/AgriWatch_V2/` in Colab. The user will export the actual catalogs and identifier schemas. Counts are 160 districts, 577 tehsils, 603 modeled settlements (1,340 directly modeled locations total), and 145,506 mapped settlement registry entries. No names or IDs were guessed from that difference.

Updated 2026-12-03. This document is the requested application-status report; it supersedes the earlier status text. See AGRIWATCH_REFERENCE_PARITY.md for the screen matrix and AGRIWATCH_REGRESSION_REPORT.md for command evidence. The application is **not yet certified as complete or ready for final deployment**.

## Work completed in this review

- Located the actual sibling TypeScript reference and compared current navigation, service wiring, design tokens and feature modules with committed pre-redesign behavior.
- Preserved the existing Home/Explore/Reports/Profile dock, citizen Home and authorized citizen advisory. Fixed Home's pushed Explore routes to include a scaffold and Back.
- Replaced the welcome scan/pulse artwork with the reference contour, dashed river, pin and crop vector, bilingual outlook text and a readable wordmark. Removed perpetual decorative tickers. Added the supplied reference wheat image to the farmer outlook card without implying a current field photograph.
- Retained genuine Firebase OTP verification; removed artificial success/error waits and raw generic exception text; reset old invalid state on resend.
- Retained email password contents exactly, guarded duplicate auth actions, disabled fields during requests and translated existing email errors. Added real Firebase reset-email UI with validation, in-flight state, conditional acknowledgement, error/retry and retained input. No live reset request was sent during testing.
- Added unsaved-change confirmation to profile, report, field and watering-event forms. Existing successful saves can return their results normally.
- Added direct report category/location editing from review without changing supported categories, report ownership or submission fields.
- Added Urdu display/search labels for all 126 bundled boundaries; original geographic IDs and map geometry remain unchanged.
- Added provisional typed environmental records and a repository interface, with explicit service-unavailable behavior. No HTTP adapter, fake data or endpoint was introduced.
- Added splash playback error fallback, reduced-motion path and Continue; corrected source import casing for case-sensitive builds.
- Added date-picker mounted guards and invalid irrigation-interval rejection; preserved unknown saved crop values in field editing.
- Connected Profile Help/About actions; applied reference colors to Language, Urdu defaults to the theme and native app-bar status-bar styling.
- Added regression checks for draft retention, recovery failure, nested navigation, bilingual boundary labels and environmental provenance.

## Feature status

| Feature | Status | Remaining acceptance |
|---|---|---|
| Four-tab navigation / citizen Home | IMPLEMENTED BUT NOT FULLY VERIFIED | Automated behavior checks; device/role acceptance outstanding |
| General citizen and farmer advisory | IMPLEMENTED BUT NOT FULLY VERIFIED | Existing authenticated ChatApi preserved; no live question/response exercised |
| Phone/Google/email auth and session | IMPLEMENTED BUT NOT FULLY VERIFIED | Live device OTP, resend, Google and session restoration |
| Email recovery | IMPLEMENTED BUT NOT FULLY VERIFIED | Callback/error behavior tested separately; real provider/email delivery unverified |
| Welcome/design system/workspace loader | PARTIALLY IMPLEMENTED | Reference artwork and tokens present; complete screenshot/accessibility acceptance pending |
| Profile/onboarding/access requests | PARTIALLY IMPLEMENTED | Review-before-save and failure retention tested; canonical location/farmer setup and device parity remain incomplete |
| Reports list/create/review/receipt/tracking | IMPLEMENTED BUT NOT FULLY VERIFIED | Existing Supabase insert/ownership paths retained; deployed submission not exercised |
| Reference-only report metadata and photos | PENDING BACKEND | Active adapter supports four categories, district, crop and description; rejects photos |
| Public Explore and bilingual map search | IMPLEMENTED BUT NOT FULLY VERIFIED | Real local boundaries; device gesture and visual acceptance pending |
| District observations/history/weather | PENDING BACKEND | No connected environmental/weather adapter |
| Drought forecast and validated recommendations | PENDING AI INTEGRATION | Model deployment, coverage and response specification required |
| Manual fields and irrigation | PARTIALLY IMPLEMENTED | Functional session state; optional gated account repository exists but staging/RLS acceptance missing |
| Notification feed/read state/push/preferences | PENDING BACKEND | Honest unavailable screen remains; no fabricated warnings or unread counts |
| Help/About/privacy information | PARTIALLY IMPLEMENTED | Basic pages connected; published policy, support channel and runtime release metadata absent |
| Account phone change/delete/briefing submission | NOT IMPLEMENTED | No approved end-to-end workflows supplied |
| Full English/Urdu and accessibility acceptance | PARTIALLY IMPLEMENTED | Remaining hardcoded/legacy labels, font scaling and screen-reader/device checks |
| Complete screen-by-screen visual parity | PARTIALLY IMPLEMENTED | No browser/native automation session; local widget renders are narrower evidence |

No entire module is labelled COMPLETE AND VERIFIED on the strength of unit tests alone. Completed checks are recorded individually in the regression report.

## Backend and persistence decisions

Firebase authentication, Firestore profile defaults, optional Supabase profiles/access requests, Supabase reports, linked-account gateway and authenticated advisory remain authoritative. No backend function, database schema, security policy, deployed resource, role claim or auth architecture was modified.

The workspace already contained a farm-storage migration and client repository before this review. Its presence is not proof of deployment. ENABLE_FARM_PERSISTENCE and USE_SUPABASE_PROFILES gate account saving; default field/watering state remains temporary. This review did not enable either flag or deploy that migration. Fields still lack canonical geographic association and optional-acreage persistence semantics.

Reference photo/GPS/title/date/category behavior cannot safely be imposed on the current report repository without an agreed backend contract. Existing Firestore photo code does not justify routing active Supabase reports through a different backend.

## Remaining work by priority

- P0: staging/live auth, advisory and own-report acceptance; farm ownership/concurrency/security verification before enabling storage; preserve existing claims and identities.
- P1: complete reference onboarding/account/detail presentation, comprehensive bilingual and large-text checks, geography crosswalk, durable farm rollout, full device comparison and integration of real observations.
- P2: notifications and support infrastructure, reviewed policy/release metadata, measured performance and broader accessibility acceptance.

## Files changed in this review

Flutter: core/design/{app_design,unsaved_changes_guard}.dart; features/Splash/splash_screen.dart; auth/screens/{email_auth_screen,otp_screen,password_recovery_screen,welcome_screen}.dart; auth/widgets/welcome_atlas.dart; complaints/screens/submit_complaint_screen.dart; explore/explore_screen.dart; explore/models/{district_labels,environmental_record}.dart; explore/services/environmental_repository.dart; fields/screens/field_form_screen.dart; fields/repositories/farm_workspace_repository.dart (brace-style correction only); home/home_screen.dart; irrigation/models/irrigation_routine.dart; irrigation/screens/{irrigation_screen,watering_event_form_screen}.dart; language/language_screen.dart; profile/screens/{profile_edit_screen,profile_screen}.dart; main.dart.

Assets/config/tests: assets/images/wheat-field.jpg; pubspec.yaml asset declaration; test/features/migration_safety_test.dart. Local visual tooling/renders are under .local and are not production fixtures. Existing uncommitted changes outside this list were preserved.

Documents: AGRIWATCH_REFERENCE_PARITY.md; this status report; AGRIWATCH_APP_AUDIT.md; AGRIWATCH_AI_INTEGRATION_PLAN.md; AGRIWATCH_BACKEND_REQUIREMENTS.md; AGRIWATCH_REGRESSION_REPORT.md.


## Additional client corrections

- Added a third onboarding review step with explicit save confirmation, editable details, retained input on failure and an honest unlinked-phone label. Citizen setup does not require farm details; institutional access remains separate.
- Added shared logout confirmation and failure handling using the existing authentication service.
- Added unavailable weather/soil/vegetation dashboard entries, reference-colored advisor/irrigation cards, map hatching and a labelled drought color reference without assigning invented classifications.
- Additional modified files: profile/screens/profile_setup_screen.dart and settings_screen.dart; auth/widgets/confirm_sign_out.dart; core/design/app_typography.dart; shell/workspace_loading_screen.dart; test/features/onboarding_review_test.dart.

## Remaining-implementation continuation — authoritative update

This section supersedes temporary-storage and disconnected-environmental-interface statements above. Existing uncommitted migration work was preserved.

Implemented:
- Additive farm migration hardening, owner-derived atomic upserts, explicit farmer-only read rejection, constraints/indexes, nullable acreage and deletion cascades. Both migrations executed successfully in an isolated PostgreSQL WASM database, including reopen/read persistence and cross-account policy tests.
- Automatic account load and accepted-edit saves in configured farmer builds. Edits made during a pending save queue a fresh snapshot at the confirmed revision. Errors retain drafts, display status inside fields/irrigation, and allow Home retry/reload. Unconfigured production navigation no longer creates temporary farm records.
- Existing environmental repository now drives district request state and provenance presentation, with honest unavailable defaults and stale-response protection. No live endpoint or model outputs.
- Exported all 126 mobile boundary IDs and added reviewed-only geographic crosswalk resolution; corrected mapped/directly-modeled settlement distinctions.
- Optional field acreage preserves NULL; password recovery now reachable from Settings.
- Fixed normal icon tree-shaking with an attributed application-used glyph catalog; same Iconsax font/appearance, no dependency upgrade. Original package license retained. Normal web build succeeded without the workaround.

| Module | Implementation | Visual parity | Backend | Automated | Live | Remaining / AI |
|---|---|---|---|---|---|---|
| Fields / irrigation / history | IMPLEMENTED BUT NOT FULLY VERIFIED | Partial; status and optional acreage improved | SQL/RPC prepared; not deployed | PostgreSQL ownership/rollback/reopen tests + queued-save widget test pass | Blocked: management HTTP 401 | Staging deployment, signed Firebase token tests, profile readiness and build flags; no AI needed |
| Environmental district panels | IMPLEMENTED BUT NOT FULLY VERIFIED | Partial; real-data presentation path now exists | Unavailable repository wired | District race/provenance tests pass | No service supplied | Adapter, crosswalk and validated data required |
| Geographic crosswalk | PARTIALLY IMPLEMENTED | Map geometry unchanged | No invented mapping | Unique/reviewed mapping tests pass | No pipeline catalog supplied | Team must supply versioned catalogs, boundaries and coverage |
| Auth / onboarding / profile / recovery | IMPLEMENTED BUT NOT FULLY VERIFIED | Partial; existing layouts retained | Existing Firebase/profile paths preserved | Existing suite passes | Not exercised with disposable accounts | Live provider/session acceptance; no AI dependency |
| Reports and tracking | IMPLEMENTED BUT NOT FULLY VERIFIED | Partial; backend-supported workflow retained | Existing Supabase repository preserved | Existing regression suite passes | No production test reports submitted | Photos/extra metadata need separately approved backend |
| Advisor | IMPLEMENTED BUT NOT FULLY VERIFIED | Partial | Existing authenticated API retained | Token/response tests retained | No live prompt sent | Field-specific context contract pending |
| Notifications/preferences | PENDING BACKEND | Honest unavailable screens | No approved live inbox/preferences service | Existing unavailable-state checks | Not connected | Separate infrastructure approval |
| Account deletion / phone change | NOT IMPLEMENTED | Unavailable action retained | No new cross-service deletion/phone workflow | Not claimed | Not claimed | Separate infrastructure/identity workflow approval |
| Normal web build | COMPLETE AND VERIFIED | Glyph mapping retained | Unchanged | Build succeeded with tree-shaking | Browser interaction unverified | Full visual acceptance still pending |

**Persistence deployment distinction:** records survive database restart in the isolated test. They do not yet persist in the default deployed app: no hosted migration was applied, saved config has USE_SUPABASE_PROFILES=false, and the farm enable flag remains gated. No live storage success is claimed. Refresh local management authorization and identify staging; verify existing trusted profiles before enabling flags. Do not switch profile backends blindly.

Remaining Figma differences include full farmer onboarding/location flow, complete account/security layouts, richer map/detail layouts with validated data, report-only metadata/photos unsupported by the active backend, notification inbox, and comprehensive device/large-text parity. This continuation does not certify every partial row as complete.

Additional changed files: supabase/migrations/20261204_farmer_workspace_hardening.sql; test/backend/farm_persistence.cjs; features/home/home_screen.dart; fields models/repository/forms/list; irrigation screen; profile/settings; explore/environmental_panel and geographic_crosswalk; tests for environmental panel, farm Home and nullable acreage; scripts/geography_inventory.cjs; docs/geography/mobile_boundary_inventory.json; core/design/app_icons.dart and existing Iconsax import sites; scripts/build_icon_catalog.cjs; docs/licenses/iconsax-LICENSE. No authentication, report or advisory service architecture was replaced.
