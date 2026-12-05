# Project A deployment approval checks

Controlled pilot: signed Firebase and native Supabase sessions verified canonical membership parity, government and NGO capability isolation, cross-account and cross-jurisdiction denial, pending/rejected denial, and revocation against an already issued NGO session. The demo web-admin candidate was denied under the existing protected guard and was not added to the legacy admin list. Positive web-admin approval is pending. Phone OTP and physical App Language/Logout checks await manual acceptance.

The signed crop case flowed through information request, reply, response, resolution and closure. Also exercised citizen reporting, irrigation routing, PDMA-to-NDMA transfer and acceptance, fallback, an explicitly assigned NGO, a same-request replay and exact CMP consistency across provider sessions. Signed farm RPCs preserved irrigation history after schedule removal and remained isolated after fresh sign-in. The stale revision and competing case action timed out at the client; a fresh read showed the unchanged farm revision and only one committed case transition. Prompt conflict responses remain unverified. Existing Project A legacy data fingerprints matched after excluding the exact demo owners. The private recovery archive still matched its checksum. Table coverage and full decoding were checked previously; a full restore rehearsal was not performed.

Flutter analysis was clean. Flutter tests passed (94 passed, one skipped), functions passed (37), and staged web tests passed (20). Local Authority and farm database tests and a configured flags-off Android APK build passed. A browser running the loopback React build signed in as the synthetic Agriculture representative, displayed the same hosted CMP reference and actual closure response, cleared the workspace on sign-out, and blocked unauthenticated navigation to the protected administration route. The Android device was disconnected. APK installation and general rollout remain pending.

The recovery prerequisite passed on December 5, 2026 using Windows PostgreSQL native tools. `pg_dump`, `pg_restore`, `pg_dumpall` and `psql` are installed in `C:\Program Files\PostgreSQL\19\bin`, all version 19.0. `psql` verified the Project A connection against its PostgreSQL 17.11 server using the Supabase CA and full TLS verification. The private custom archive of public/auth/storage passed table-of-contents checks, full decoding and checksum verification. No restore was executed.

The exact reviewed SQL transaction committed on `gtbfmrefgwodphjurvdq`. Postflight found 17 new tables and 23 functions, RLS enabled on every new table, no anonymous table or function grants and no authenticated direct Authority-table or internal write grants. Anonymous Authority API access returned HTTP 401. The direct management-role call to the private enrollment helper was denied as intended. Identity bindings, pilot scopes, cases and mobile workspaces all remained empty. Legacy fingerprints for 13 users, 14 provider identities, 5 complaints, 1 mobile profile, 10 native fields, 1 SQL request and 1 admin matched before and after. All retained legacy policies and function metadata matched. No users or demo data were created, production flags remained off, and Project B was untouched.

Recheck after renewed approval: Project A production reference and both reviewed SQL hashes matched. The compatibility query returned zero failures. Comparison again found no drift in 14 relations, 44 policies, 15 function metadata entries or five legacy function definitions. The backup listing again returned an empty physical inventory and PITR disabled. No batch or post-deployment operations were run. Project B was not queried.

Approved deployment attempt: the CLI resolved Project A as `gtbfmrefgwodphjurvdq` and production. Both SHA-256 hashes matched. The rerun preflight returned zero failures. Comparison found no differences in 14 inspected relations, 44 policies, 15 RPC metadata entries and five legacy function definitions. The inspected column-grant query returned no rows in either snapshot, so it did not establish effective grants. Counts remained 13 native Auth users, three Firebase and two native complaints, one mobile profile, one SQL request and ten native fields.

The recovery prerequisite did not pass. The backup listing contained no physical backups and PITR was disabled. The CLI attempted to initialize its dump login and failed before creating a logical dump because Docker and Podman were unavailable. No native PostgreSQL backup tool or WSL distribution was available. The approved DDL was not submitted and deployment postflight was not run. The Project A mobile configuration still has Authority, farm persistence, Supabase profile and Supabase request flags disabled. Project B was untouched.

Project A's SELECT-only compatibility check returned zero failures. Local PGlite ran the assembled farm and Authority transaction and the assembled rollback. Verified an empty initial pilot, preserved legacy profile/report/native farm data and report policy, denied unenrolled and expired accounts, exercised scoped case workflow and farm retries, and preserved records after rollback. The independent farm restart test also passed. Project B was untouched. [Approval batch and hashes](supabase/proposals/HOSTED_AUTHORITY_HANDOFF.md)

# Hosted readiness and local workflow verification - 2026-12-05

Hosted read-only verification succeeded through the authenticated CLI on Project A. The inventory recorded Auth provider counts, UUID and Firebase report ownership, receipt defaults, SQL request ownership, profile and farm tables, legacy authorization policies/functions, and the absence of the standard migration-history schema. Project B's table-presence check found no shared baseline. [Hosted findings and approval boundaries](supabase/proposals/HOSTED_AUTHORITY_HANDOFF.md)

Local verification after wiring the protected React pages and flagged mobile form: 93 Flutter tests passed with one skipped, 37 function tests passed, 20 staged web tests passed, and the Authority-enabled staging web build completed. Isolated farm persistence checks passed. The Authority database scenario uses test-only claims and covers a generated CMP reference, same-key replay, crop-damage routing, request for information and reporter reply, investigation response, resolution and closure, irrigation routing, cross-district escalation, pending assignment and explicit NGO transfer. The new rollback disables RPCs and retains legacy complaint rows.

After correcting four brace lints, full Flutter analysis found no issues and 17 targeted Authority and personal-workflow tests passed. The configured debug APK built with the Authority flag off. Gradle reported Kotlin compatibility warnings and the web build reported a bundle-size warning. The new APK is a local verification artifact. The device still has the previously installed language update.

Hosted signed-session and browser-to-device case workflow tests await an approved environment and test cohort. No production records or apps were modified. Manual language acceptance is still pending.

# Authority stage fresh verification - 2026-12-04

- Full Flutter suite: **93 passed, 1 skipped**; includes new Authority pending/rejected/unavailable/revocation and action-visibility checks plus accepted personal-flow regressions.
- Functions `npm test`: **37 passed**, including provider verification, anonymous/revoked proof rejection, no automatic identity merging and protected institutional provisioning.
- Full `flutter analyze --no-pub`: **no issues**. New Dart files formatted using the installed SDK.
- `node test/backend/authority_workspace.cjs`: isolated candidate SQL passes canonical Firebase/native resolution, conflicting binding rejection, self-grant/direct-table denial, automatic routing and fallback, NGO assignment isolation, revision/retry handling, responses/information replies, transfers, revocation and native web-admin approval checks. Rollback disables new RPCs while preserving existing complaints/events. Synthetic JWT claims here are not hosted signature verification.
- `node test/backend/farm_persistence.cjs`: existing ownership, role/issuer denial, persistence/reopen, retry/revision and cascade tests pass.
- Configured APK build succeeded (Gradle 349.1 seconds; existing Kotlin future-compatibility warnings). `adb install -r` succeeded on the connected Redmi; no uninstall/data clear. Saved previous APK locally. App launched; installed file hash matches build `3f2f325758c66a8fefadad6f21ea0b041c441ef854e006a895b151f82856be95`.
- Owner must manually confirm language typography. Existing Home/Reports/Profile/Explore/Navigation/Farmer-tools PASS is preserved as the acceptance baseline, not re-certified by local tests. New institutional backend/UI has no hosted/device acceptance yet.

No production credentials or private report bodies are included in this report. Management credential refresh remains the owner's local CLI action; Project B is unchanged. Read [rollout constraints](supabase/proposals/AUTHORITY_ROLLOUT.md) before activation.

---

# Revised architecture and language typography - 2026-12-04

Owner's latest physical-device acceptance is authoritative: Home PASS, Reports PASS, Profile PASS, Explore PASS, Navigation PASS, Farmer tools PASS, App Language FAIL. The owner clarified that language selection/saving/navigation work; only oversized fonts and formatting failed. These results supersede older unverified-device statements below.

This continuation changes only language-screen presentation in runtime code: heading 20 (English) / 17 (Urdu), supporting text 13, option titles 15, action 14; separate language fonts/directions and Urdu line spacing. Existing 230 x 230 logo, storage, selection and navigation remain unchanged. Other working-tree implementation changes predate this continuation and were preserved.

Final local verification: `flutter test --no-pub test/features/device_feedback_test.dart .local/render_language_test.dart --update-goldens` passed all 10 checks (8 existing regression tests and 2 local renders). `flutter analyze --no-pub lib/features/language/language_screen.dart` found no issues. English/Urdu 390 x 844 renders were inspected. Width 320/393 and text scales 1/1.5/2 passed. This is local rendering, not renewed device acceptance; no replacement APK was installed by this continuation.

Architecture/routing review is documented in AGRIWATCH_SYSTEM_ARCHITECTURE.md and AGRIWATCH_REPORTING_WORKFLOW.md; the prior agreed scope links the revised decision. Reviewed mobile, sibling web source, approval service and SQL contracts. Fresh Project A management probe returned HTTP 401: hosted institutional catalog verification remains blocked. No hosted migration, permission/identity change, account creation or report mutation occurred.

---

# Physical-device correction verification - 2026-12-04

Fresh results: flutter test --no-pub --reporter expanded: 88 passed, 1 skipped, exit 0. New device_feedback_test.dart: 8 passed (registered name for both roles and account replacement, missing-name action, widths 320/393 at scales 1/1.5/2, unchanged logo). node test/backend/farm_persistence.cjs: passed with all three migrations in isolated database. Afaq root report-contract suite: 4 passed. Identity-link experiment identity-client/identity-link/staging-isolation suites: 16 passed. These are local contract/security tests, not hosted integration.

Physical Redmi 428a4f1b is connected; installed package com.example.agriwatch version 1.0.0 (1), debuggable. Its original APK matched local debug artifact; runtime confirmed both Supabase build values absent and SELECT never sent. Owner confirms Profile name correct. Screenshot shows old role greeting. Android input injection denied INJECT_EVENTS; no bypass attempted. Screenshots/logs remain ignored under .local, without credentials in report output.

Analysis and final configured debug/release/web builds are pending collection. First configured debug compilation succeeded. No production report submitted; no test accounts created; no real status modified; no app-data clearing or uninstall. Current OTP/email/Google reauthentication, sign-out, farm hosted CRUD, web-to-mobile status transitions and full accessibility acceptance remain unverified. All historical results below are superseded where inconsistent.

---

# Recovered verification audit - 2026-12-04

This is the authoritative recovery summary. Earlier entries retained below describe historical intermediate runs and must not override this section. No analyzer, test, build, formatter, database migration or live API probe was run during this audit. Only this report and AGRIWATCH_IMPLEMENTATION_STATUS.md were edited.

## Latest completed checks recovered from disk

| Check | Latest recorded outcome | Evidence |
|---|---|---|
| Formatting | Exit 0 | `.local/final-format.log`; results JSON |
| `flutter analyze --no-pub` | No issues; exit 0 (196.8 s tool time; 208.0 s wrapper time) | `.local/final-analyze.log` |
| `flutter test --no-pub --reporter expanded` | 80 passed, 1 skipped; exit 0 | `.local/final-tests.log`, final `+80 ~1: All tests passed!` |
| `node test/backend/farm_persistence.cjs` | Passed in prior session; isolated database only | Recovered closing session report; test source applies profile prerequisite plus all three farm migrations |
| `flutter build apk --debug --no-pub` | Built; exit 0 | `.local/final-debug.log`; existing `build/app/outputs/flutter-apk/app-debug.apk` (194,553,156 bytes) |
| `flutter build apk --release --no-pub` | Built; exit 0, reported 64.8 MB | `.local/final-release.log`; existing `build/app/outputs/flutter-apk/app-release.apk` (67,935,879 bytes) |
| `flutter build web --no-pub` | Built with normal icon tree-shaking; exit 0 | `.local/final-web.log`; existing `build/web/main.dart.js` (4,679,430 bytes) |
| Widget rendering | Prior session: 2 tests passed; 18 EN/UR images presently exist | `.local/renders`; recovered session/report |
| Whitespace check | Prior session records exit 0 | Previous verification record; not rerun during recovery |

`.local/final-stabilization-results.json` independently records zero exits for format/analyze/tests/debug/release/web. The skipped test is the existing disposable linked-account integration fixture, per prior report. The final ordinary builds supersede the earlier icon-subsetting failure and `--no-tree-shake-icons` workaround. `android/app/build.gradle.kts` still assigns debug signing to release. Existing Kotlin/plugin compatibility warnings remain. Artifact presence is not proof of deployment or byte-for-byte identity with every current file; no source/build fingerprint was recorded for this audit.

## Persistence evidence and limits

Inspected repository, Home save lifecycle, three farm SQL migrations, preflight and database test source. The test uses disk-backed PostgreSQL WASM, synthetic JWT claims and database close/reopen. It covers ownership, direct-write revocation, farmer/citizen/anonymous/issuer/institutional restrictions, revoked role, rollback, stale revisions, exact replay, private-function denial, nullable acreage, history update and profile-delete cascade. It does not validate hosted Firebase signature verification, device restart or live Supabase farm behavior.

Prior session `01a23fb8-980d-7ad3-897a-2ba4910656ca` explicitly ends with no remote migrations applied. `.local/current-live-results.json` corroborates farm read HTTP 404 for both disposable accounts. Management metadata HTTP 401 is recorded in the recovered session and prior report. No fresh remote schema/migration-ledger query was performed; recheck staging state before applying anything.

## Recovered live acceptance

`.local/current-live-results.json`: disposable farmer/citizen own profile creation/update/re-read 200; foreign profile denial 403; own report list retrieval 200; advisory history 200; farm RPC 404. Prior session closing report also confirms email auth/bridge reads and a nonempty authenticated advisory response. These are historical checks, not new requests. No fabricated production report was submitted. No live farm CRUD, signed-token farm RLS, report creation/lifecycle, OTP/Google device flow, recovery email delivery, logout/session restoration, or attachment acceptance is claimed.

## Regression boundary and remaining checks

Core backend/auth/chat/repository paths have no Git diff against HEAD; presentation and Home wiring have substantial accumulated uncommitted changes. Existing full-suite results cover auth, reports, advisory response/token handling, navigation, failure retention and localization alongside new farm/environmental tests. Full visual parity, device gestures/keyboard, screen readers, large text, performance, actual model data and production signing remain incomplete. Eighteen widget screenshots are narrower evidence than device/Figma acceptance.

Resume verification after staging preflight, missing migration application and profile readiness: signed-token two-farmer/citizen isolation and CRUD; lost-response retries/concurrency; process/device restart; then staging build flags and end-to-end device workflows. Preserve the current verified source baseline and avoid recreating completed UI/persistence code. Full file inventory and backend-versus-AI split are in AGRIWATCH_IMPLEMENTATION_STATUS.md.


---

# Historical implementation records (superseded where inconsistent)

# AgriWatch verification report

## Final continuation results — 2026-12-04

These results supersede earlier counts and build-workaround statements below. The existing uncommitted UI migration was preserved. Logs are retained in `.local/final-*.log` and the machine-readable `.local/final-stabilization-results.json`.

| Check | Actual result |
|---|---|
| `dart format` on all Dart files changed in this continuation | Exit 0 |
| `flutter analyze --no-pub` | **No issues**, exit 0; final sequential run 208.0 s including startup |
| `flutter test --no-pub --reporter expanded` | **80 passed, 1 skipped**, exit 0; skipped existing disposable linked-account integration fixture |
| `node test/backend/farm_persistence.cjs` | Exit 0; all three farm migrations applied to isolated disk-backed PostgreSQL WASM |
| `flutter build apk --debug --no-pub` | Exit 0; `build/app/outputs/flutter-apk/app-debug.apk`; 145.1 s including startup |
| `flutter build apk --release --no-pub` | Exit 0; `build/app/outputs/flutter-apk/app-release.apk`, 64.8 MB; 273.7 s including startup |
| `flutter build web --no-pub` | Exit 0; `build/web`; 273.6 s including startup; Wasm dry run passed |
| Local production-widget rendering | 2 tests passed; 18 English/Urdu images; fields and irrigation images inspected |
| `git diff --check` | Exit 0; line-ending notices only |

**Icon issue:** final release and web builds succeeded with normal tree-shaking, without `--no-tree-shake-icons`. Existing used-glyph catalog preserved. Iconsax shrank from 1,292,372 bytes to 21,516 in Android release and 21,920 on web. No dependency upgrade or icon redesign was required.

**Build limits:** release compilation still uses the repository's existing debug signing configuration, so this is not store-ready signing. Flutter emitted existing future Kotlin Gradle Plugin compatibility warnings for the app/Firebase plugins. No Android device was connected (`flutter devices` listed Windows, Chrome and Edge only). No installation/device acceptance is claimed. These builds do not enable the gated farm deployment.

Database tests cover authenticated owner reads; foreign-owner isolation; revoked direct writes; citizen, anonymous database role, Firebase anonymous-provider, invalid issuer and institutional-claim rejection; stored-role revocation; profile-delete cascade; invalid-time/date rollback; stale revisions; exact replay after a lost response; denied internal-function invocation; history updates; and close/reopen persistence. Claims in this isolated harness are synthetic; hosted signed-token RLS tests await migration deployment. No hosted table was reset or modified by the migration tests.

Client regressions include retained unconfirmed save snapshots, queued changes, account-epoch invalidation, completed-history editing with stable IDs/status/date and legacy method, removal of schedules without deleting history, and rejection of numeric measurements for mapped-only geographic coverage. Existing report, authentication, localization, navigation and failure-state tests remain in the full passing suite.

### Live checks using two newly created disposable accounts

- Firebase signup, asynchronous `role: authenticated` bridge claim, returning email sign-in and authenticated Supabase bridge reads: passed for both accounts.
- Firestore farmer/citizen profile creation, own update and independent re-read: HTTP 200. Cross-account profile read: HTTP 403, as required. No real user profile was modified.
- Supabase report list retrieval: HTTP 200 for both disposable accounts. **No fabricated reports were submitted**; live report creation/status transitions and foreign-report access with a newly created report were not exercised.
- Existing advisory `/api/advisory/conversations`: HTTP 200 for both accounts. One disposable conversation was created (201), and a general manual-watering-log question returned a nonempty answer (200). This verifies authenticated response plumbing, not agronomic accuracy or attachment behavior.
- Hosted `read_farmer_workspace`: HTTP 404. Management metadata query: HTTP 401. Therefore no hosted migration application, live farm persistence, signed-token farm RLS or mobile restart persistence is claimed.
- No recovery email was sent to an uncontrolled inbox. Phone/Google device auth, password-recovery delivery, UI session restoration and logout remain unverified live.

One advisory probe initially omitted the client route prefix and returned 404; corrected using `ChatApi._uri`, then passed. Intermediate Flutter checks found three missing-braces style diagnostics and a new test finder that did not reliably scroll a button into view; corrected. A suite overlapped the coverage-enum move and saw a transient compile error; the final sequential run on stable sources passed all 80 tests. Stalled/interrupted runs are not counted as passes.

### Visual verification limits

Screenshots are generated by Flutter at 390×844 using bundled fonts, test-only identities and explicit fixture records. Nine screens in each language: welcome, farmer Home, citizen Home, Explore, field form, fields, irrigation, recovery and workspace loading. They check rendering and selected RTL layouts, not interactive reference parity, full scrolling, keyboard interaction, large-text/accessibility, live data or a physical device. Existing narrow-phone tests remain in the full suite. No mock system status bar or invented environmental readings were introduced.

Updated 2026-12-03. This is the requested test report. Results apply to the current working tree, which includes pre-existing uncommitted migration work. No deployment or database migration was performed.

## Completed checks

- `flutter test --no-pub --reporter expanded`: **72 passed, 1 skipped**, exit 0. The skipped disposable linked-account test requires its integration environment.
- `flutter test --no-pub test/features/onboarding_review_test.dart --reporter expanded`: **1 passed**, exit 0. Tests citizen review before save, unlinked phone messaging, and retained details after a failed save.
- Earlier migration safety/local render run: **10 passed**; subsequent dedicated local rendering: **2 passed**, producing 14 English/Urdu widget screenshots.
- Dart formatting completed on modified files. `git diff --check`: exit 0, line-ending notices only.
- Earlier analysis before the final onboarding edit: no issues. Current analysis/build results are recorded below when complete.

## Regression coverage

Tests exercise role claims and revocation, advisory token refresh, real report contract mapping and references, submission failure retention and double-submit protection, report history/filter navigation, profile failure retention, citizen Home/advisory access, tab state, nested Explore Back navigation, draft discard confirmation, logout confirmation, password recovery failure, all 126 bilingual district labels, invalid irrigation intervals, environmental provenance and unavailable-data invariants. These are automated client tests with controlled collaborators, not live-service acceptance.

The first new onboarding test run failed because its scrolling finder matched both the page and editable-text scrollables. Restricting the test to the page scrollable fixed the harness; the targeted rerun and full suite passed. Earlier visual harness font/asset issues were corrected before screenshots were inspected. Stalled sandbox commands are not counted as successful checks.

## Build history

- Standard `flutter build web --no-pub` failed in icon subsetting (codepoint 0 / IconTreeShakerException).
- `flutter build web --no-pub --no-tree-shake-icons` subsequently succeeded. This is a workaround, not a fix to normal icon subsetting; it increases asset size.
- `flutter build apk --debug --no-pub --no-tree-shake-icons` succeeded before the final onboarding edit. Android plugin/Kotlin compatibility warnings remain; no dependency upgrade was attempted.
- Final rebuild outcomes follow below. Debug compilation is not release signing or deployment acceptance.

## Visual evidence and limits

Local production-widget renders at 390 x 844 are saved under `.local/renders`: welcome, farmer Home, citizen Home, Explore, field form, recovery and workspace loader in English and Urdu. Representative welcome/field/Explore images were visually inspected. Test-only identities and unavailable environmental data were used; no private records were captured. Existing automated layout checks also cover selected 320/430-pixel screens.

These artifacts are not an interactive device comparison against the TypeScript reference. The in-app browser had no enabled browser surface, and native computer automation failed because its pipe was unavailable. `flutter devices` listed desktop/browser targets and no Android device during this continuation. No APK was installed. Earlier claims of a connected Redmi do not describe current verification availability.

## Not verified

Live Firebase OTP/resend/Google/email/recovery delivery/session restoration; deployed advisory messages/history/attachments; deployed Supabase report submission and ownership; optional farm repository deployment/RLS/concurrency; push/SMS delivery; real model outputs; full reference screenshot parity; device gestures, keyboard, screen readers, large text and performance. No real recovery email or report was submitted for testing.

No new backend schema, security policy, auth architecture, server function or deployed endpoint was introduced. The pre-existing farm migration remains undeployed by this review. See AGRIWATCH_IMPLEMENTATION_STATUS.md and AGRIWATCH_BACKEND_REQUIREMENTS.md for unresolved acceptance requirements.
## Final rebuild results

- Latest flutter build apk --debug --no-pub --no-tree-shake-icons: exit 0; Gradle 145.1 seconds. Artifact: build/app/outputs/flutter-apk/app-debug.apk. Includes the onboarding review changes. No installation or device acceptance claimed.

- Final `flutter analyze --no-pub`: **no issues**, exit 0, 41.2 seconds. The preceding run found one missing-braces style diagnostic in the onboarding guard; corrected without changing behavior.
- Latest `flutter build web --no-pub --no-tree-shake-icons`: **built build/web**, exit 0, 297.3 seconds; Wasm dry run also succeeded. No browser interaction or deployment claimed.
- The 72-pass suite and Android build preceded only that nonsemantic braces correction; no additional behavior changed afterwards.
## Persistence and final stabilization verification

Current continuation added farm PostgreSQL policy/restart tests, Home queued-save/failure-retention tests, environmental district-race/provenance tests, crosswalk ambiguity checks, and nullable-acreage mapping coverage. Exact final command outcomes follow below.

Completed intermediate evidence:
- `node test/backend/farm_persistence.cjs`: passed with both migrations applied to isolated PostgreSQL WASM. Reopened disk-backed database retains records. Cross-account access, anonymous/citizen/invalid issuer/institutional denial, direct-write revocation, stale revision, invalid-write rollback, history update and parent deletion cascade exercised. This is database policy testing with synthetic claims; hosted JWT verification is not tested.
- Farm Home persistence widget regression: 1 passed. Environmental/geography regression: 2 passed after correcting test-local preferences initialization.
- Full suite before the extra nullable-acreage assertion: 75 passed, 1 skipped.
- Standard `flutter build web --no-pub`: initially reproduced invalid codepoint 0 from the unannotated Iconsax catalog. After adding the used-glyph catalog, normal build succeeded (300.6 seconds), with Iconsax font reduced from 1,292,372 to 21,920 bytes. No --no-tree-shake-icons workaround required.
- Standard `flutter build apk --debug --no-pub`: succeeded, Gradle 87.2 seconds. Existing Kotlin/plugin future compatibility warnings remain.
- Local visual comparison detected intentional field-form text differences (optional acreage and account-save copy) in English/Urdu. Inspected the new Urdu image, then regenerated 14 screenshots using `flutter test --no-pub .local/render_migration_test.dart --update-goldens --reporter expanded`: 2 passed. Updating these artifact baselines is not proof of Figma parity. No device or browser automation was retried.
- Analysis found one unnecessary null-aware operator after making acreage optional; corrected. Final analysis outcome follows below.
- `git diff --check`: exit 0, line-ending notices only. Inspected auth/service/report/advisory paths remain unchanged in this continuation.

Live management probe: HTTP 401 from existing saved management authorization. No schema applied remotely, no live report created, no user data reset. User-supplied publishable key cannot authorize migrations. Saved build still uses Firestore profiles; deployment/profile readiness requires verification before enabling farm flags. Live farmer/citizen/session/recovery/advisory/report/farm acceptance remains unverified.

Release-mode compilation uses the repository's existing debug signing configuration; even if successful it is not a store-ready signed release. Production signing and full deployment acceptance remain outstanding.
