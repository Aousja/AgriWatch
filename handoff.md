# AgriWatch — Development Handoff

**Snapshot:** 5 December 2026 | **Last confirmed local commit:** `5bb1405` | **Next agent:** Claude Code or Codex

**Evidence:** Owner-provided Codex transcript ending during pilot identity script editing, plus earlier project decisions and reported device checks. This is a reconstructed handoff, not an independent repository audit. Verify the current working tree, commit, deployed state and partially executed pilot operations before making changes. The last transcript is truncated; do not assume commands approved in it completed successfully.

## 1. Goal

Deliver the stable non-AI AgriWatch mobile application and shared web/backend workflows for the FYP, then integrate the separately developed GeoAI system. Preserve existing functionality and the Figma/TypeScript-inspired Flutter design, with English and Urdu support.

- **Farmer:** local drought outlook, alerts, crop advisory, fields, irrigation, reports and personal tracking.
- **General Public:** drought awareness, local environmental information, general advisory, alerts and community reporting.
- **Authority / Organization:** verified institutional membership, jurisdiction-scoped cases, responses, referrals, escalation and permitted monitoring/alert actions. PDMA, NDMA, departments and NGOs share a reusable permission model, not separate mobile roles.
- **Administration:** protected web-only operations. No mobile administrator registration or dashboard. Guests may view public information.
- **Shared backend:** Supabase Project A (`gtbfmrefgwodphjurvdq`, `https://gtbfmrefgwodphjurvdq.supabase.co`) only. Project B (`bvogzrgltxuswbegwayt`) is irrelevant and must remain untouched. Use local infrastructure for isolated database tests.
- Authentication must preserve existing Firebase phone OTP and Supabase identities, using verified issuer/subject bindings to a canonical application identity. Do not assume that Firebase authentication creates a native Supabase session. Preserve legacy ownership and records.
- Route complaints by incident location and category to eligible verified organizations, with an authorized fallback queue and PDMA oversight. NGOs require explicit assignment. Do not claim official government integration or invent case data.
- Original FYP proposal is a functional foundation, not a rigid technical specification; justified improvements are permissible. Document significant changes for supervisor review. AI integration remains separate; do not fabricate forecasts or make current workflows depend on unfinished models.
- Owner also requested logout to return directly to authentication and a GitHub push after reviewing the completed work.

## 2. Current State

### Repository and environment

- Windows project root: `C:\agriwatch_mobile\agriwatch`.
- Expected GitHub repository from prior owner context: `https://github.com/Aousja/AgriWatch.git`; verify actual remote and current branch. Branch and push status are not established by the latest transcript.
- Last confirmed commits: `517451b` (Authority workspace and routing), `feee984` (protected web operations and routed reports), `db52ece` (reviewed rollout and recovery gate), `5bb1405` (verified Project A pilot schema deployment). Later logout and pilot script edits are not confirmed committed.
- Android device: Redmi Note 9 Pro, ADB serial `428a4f1b`; tools previously at `C:\Android\platform-tools\adb.exe`. Automated taps were blocked by Android permissions; owner can navigate manually. Preserve existing app data.
- Supabase CLI available via `npx --yes supabase`; management login restored. PostgreSQL native tools reported version 19.0 under `C:\Program Files\PostgreSQL\19\bin`; hosted server reported PostgreSQL 17.11. Recheck if necessary.

### Reported completed work and verification

| Area | Latest confirmed evidence |
|---|---|
| Flutter suite | 93 passed, 1 skipped (before latest logout changes) |
| Backend function suite | 37 passed |
| Web suite | 20 passed |
| Final targeted rerun at earlier checkpoint | 25 passed; not additional to full-suite total |
| Flutter analysis | Clean before latest edits |
| Android / staged web builds | Successful before latest edits |
| Local DB integration | Authority and farm tests passed; crop-damage closure, retries, fallback, escalation, NGO restrictions, rollback and farm restart verified locally |
| Owner device checks | Home, Reports, Profile, Explore, Navigation, Farmer tools passed; not proof of hosted farm persistence |
| Language screen | Smaller English/Urdu typography implemented and updated APK installed with `adb install -r`; logo unchanged 230 × 230. Visual owner acceptance still pending. |
| Logout | Source fix and regression test added in final session; successful fresh test run, APK installation and device acceptance not reported. |
| Authority mobile and protected web operations | Implemented locally; full actual deployed web and device workflow acceptance pending. |

### Hosted Project A — already deployed; do not reapply

The approved single-transaction migration committed successfully. Target, reviewed SQL hashes, zero-failure preflight and no catalog drift were confirmed. Batch created an empty pilot registry, applied all three farm migrations in dependency order, and installed the farm pilot restrictions and Authority schema.

- Postflight: **17 new tables, 23 functions**, RLS enabled on every new table; anonymous Authority request HTTP 401.
- Legacy user, identity, profile, complaint and native farm fingerprints matched before and after deployment.
- Native PostgreSQL tools made a logical backup of `public`, `auth`, `storage` using verified TLS. Checksum, required-table coverage and full decoding passed. **No restore rehearsal performed.** Actual archive location/checksum must be obtained securely from local deployment evidence, not guessed or copied into this file. Storage objects and external settings are not guaranteed covered by database archive.
- At checkpoint `5bb1405`, pilot registry was empty and Authority/farm flags were OFF. Subsequent pilot identity commands were approved, but results are missing. **Current pilot accounts/enrollment/records are UNKNOWN; read-only reconciliation is required before retrying.** No later successful activation or lifecycle test is evidenced.
- `ENABLE_AUTHORITY_MEMBERSHIPS` was disabled. Verify exact farm and profile flags from local configuration (earlier names include `ENABLE_FARM_PERSISTENCE` and `USE_SUPABASE_PROFILES`). Do not expose configuration secrets. Keep general production activation disabled.
- Project B was untouched throughout reported rollout.

## 3. Active Files

Paths below are relative to the repository root unless specified. Verify existence and current contents, especially ignored `.local` files, which may not travel via GitHub.

| Path | Purpose |
|---|---|
| `HANDOFF.md` | This resume document; update after each milestone. |
| `AGRIWATCH_IMPLEMENTATION_STATUS.md` | Implementation and hosted deployment state. |
| `AGRIWATCH_REGRESSION_REPORT.md` | Test/build evidence and acceptance gaps. |
| `AGRIWATCH_SYSTEM_ARCHITECTURE.md` | Three mobile roles, web-only admin, organization and identity model. |
| `AGRIWATCH_REPORTING_WORKFLOW.md` | Routing, assignment, case transitions and reporter tracking. |
| `AGRIWATCH_BACKEND_CONSOLIDATION.md` | Project A-only backend and authentication constraints. |
| `AGRIWATCH_REFERENCE_PARITY.md` | UI parity and remaining reference requirements; verify current file. |
| `supabase/proposals/HOSTED_AUTHORITY_HANDOFF.md` | **Read first:** hosted evidence, reviewed hashes, migration/rollback and pilot plan. |
| `supabase/proposals/AUTHORITY_ROLLOUT.md` | Authority rollout contract and restrictions. |
| `supabase/proposals/20261204_authority_workspace_v1.sql` | Authority SQL candidate source; already incorporated into deployed batch. |
| `supabase/proposals/authority_disable_v1.sql` | Non-destructive disable/rollback candidate. |
| `supabase/migrations/` | Locate the three farm migrations (`20261203_farmer_workspace.sql`, `20261204_farmer_workspace_hardening.sql`, `20261205_farmer_workspace_retry.sql` from prior context); verify paths/order against handoff. Already applied to Project A. |
| `lib/features/authority/authority_repository.dart` | Authenticated Authority API/membership repository. |
| `lib/features/authority/authority_workspace.dart` | Capability/state-gated Home/Explore/Cases/Profile workspace. |
| `lib/features/authority/report_routing_panel.dart` | Reporter categorization, routing, actual history and replies. |
| `lib/features/complaints/repositories/supabase_complaint_repository.dart` | Legacy report retrieval/submission and feature-gated routing RPC. |
| `lib/features/complaints/screens/complaint_detail_screen.dart` | Reporter detail and routing panel integration. |
| `lib/features/auth/services/application_role.dart` | Existing role compatibility and effective role logic. |
| `lib/features/profile/models/user_profile.dart` | Profile role representation. |
| `lib/features/profile/services/user_profile_service.dart` | Profile and effective Authority resolution. |
| `lib/features/shell/app_shell.dart` | Role-specific navigation/workspace routing. |
| `lib/features/auth/widgets/confirm_sign_out.dart` | **Latest active edit:** shared `signOutToAuthentication` helper. |
| `lib/features/profile/screens/profile_screen.dart` | Uses shared logout helper; preserve registered-name and profile behavior. |
| `lib/features/profile/screens/settings_screen.dart` | Uses shared logout helper. |
| `lib/features/auth/screens/phone_screen.dart` | Authentication destination after logout. |
| `functions/identity-compatibility.js` | Verified identity compatibility logic. |
| `functions/test/identity-compatibility.test.js` | Identity compatibility tests. |
| `staging/firebase-web/src/supabase/authorityApi.js` | Shared authenticated web RPC adapter; locate actual protected web UI changes via `git show feee984`. |
| `test/backend/authority_workspace.cjs` | Isolated PostgreSQL integration tests (PGlite; inspect local dependency setup). |
| `test/features/authority_workspace_test.dart` | Authority widget tests and action visibility. |
| `test/features/migration_safety_test.dart` | **Latest active edit:** logout navigation regression test, including workspace unmount. |
| `scripts/build_configured.ps1` | Existing configured build entry point; inspect parameters instead of guessing. |
| `.local/flutter-defines.json` | Private build configuration; inspect target and flag booleans safely, never print credentials. |
| `.local/project-a-pilot-apply-reviewed.sql` | Exact reviewed deployed batch; retain evidence, do not rerun. |
| `.local/project-a-pilot-rollback-reviewed.sql` | Reviewed rollback; not a full data restore. Do not execute without approval. |
| `.local/pilot_firebase_preflight.cjs` | Firebase management and sign-in provider preflight. |
| `.local/project-a-pilot-identity.cjs` | **Interruption point:** demo identity preparation; final edit switched CLI invocation from `cmd.exe` to PowerShell. |
| `.local/project-a-pilot-enrollment.cjs` | Prepared pilot enrollment script; execution not established. |
| `.local/project-a-pilot-workflows.cjs` | Prepared hosted pilot workflow script; execution not established. |

Do not assume the actual source for every teammate's deployed website is available. Earlier context identifies Afaq's deployed website as `https://agri-watch-rho.vercel.app/login`; verify repository access and actual integration separately. Do not confuse staged web build success with deployed website acceptance.

## 4. Changes Made

1. **Mobile UI and existing regressions:** migrated toward the AgriWatch reference design; preserved Farmer/Citizen features and repaired previously failing report retrieval, personalized greeting and profile usability. The owner reported six passing device checks. Language typography was reduced without shrinking the 230 × 230 logo; English/Urdu source encoding was intact (PowerShell display was misleading).
2. **Canonical identity and Authority workspace:** retained supported Firebase and Supabase authentication, introduced verified issuer/subject bindings, organization membership, jurisdiction and capabilities. Added an Authority workspace and restricted case APIs. Pending, revoked and unavailable memberships must not expose case actions. Existing complaint and farm ownership remain intact.
3. **Complaint and web workflows:** reused existing complaints and CMP defaults; added feature-gated routing for crop damage and irrigation, authorized fallback for ambiguous categories, explicit NGO assignments, case history, information requests/replies, transfer acceptance/decline, escalation and closure. Added protected web membership approval/revocation and case management. Hosted candidate adapted to existing Firebase ownership on institutional requests.
4. **Migration and recovery:** local tests covered legacy preservation, restricted pilot access/expiry, repeat deployment rejection and rollback retaining data. Fixed duplicate SQL definition and null-sensitive admin check (`is distinct from true`). Project A-only reviewed batch deployed after native backup; no repeat migration needed.
5. **Latest logout fix:** centralized logout in `signOutToAuthentication`, changed Profile and Settings to return directly to sign-in and clear previous route stack. Added test `confirmed logout replaces the workspace with sign-in`; adjusted test route to `PageRouteBuilder<void>`. Re-run tests before calling fixed on device.
6. **Latest pilot work:** Firebase email/password and phone providers reported enabled. Created preflight, identity, enrollment and workflow scripts under `.local`. Owner approved identity commands for Farmer A/B, Citizen, pending applicant and institutional cohort. The final transcript ends during a change to the identity script's child-process invocation. No successful enrollment or hosted workflow result is shown. Existing admin allowlist can access operational records; Codex explicitly decided not to grant it to synthetic admin. Preserve this security boundary; use a scoped approved mechanism or an authorized existing administrator, not broad privileges for demo users.

## 5. What Failed & Why

| Failure / limitation | Cause or evidence | Status / action |
|---|---|---|
| Supabase management HTTP 401 | Earlier credential unavailable/stale; CLI login restored | Resolved; use authenticated local CLI, verify target |
| Firebase institutional claims vs native UUID permissions | Legacy complaint authorization expects Supabase UUID/district permission | Canonical binding layer deployed; signed-session verification pending |
| Backup gate blocked migration | No physical backup/PITR, Docker/Podman unavailable for CLI dump | Native TLS logical dump succeeded; restore rehearsal still outstanding |
| Urdu appeared corrupted | PowerShell display, not source UTF-8 corruption | Resolved diagnosis; do not rewrite translations unnecessarily |
| Language typography oversized | Visual proportions, not language selection/persistence failure | Corrected installed build; manual acceptance pending |
| Android automated taps | Android permission denial | Use owner manual navigation; preserve data |
| Logout did not return to authentication | Previous navigation implementation; workspace may unmount during sign-out | Source fix/test added; final run and device confirmation pending |
| Pilot identity script interrupted | Last log shows CLI child-process change and usage limit warning; exact execution failure/output absent | Inspect script and existing demo account state; do not guess failure or blindly rerun |
| Demo administrator security | Legacy admin allowlist grants access to operational records | Do not grant to synthetic admin; scoped path or owner-approved existing admin needed |
| Codex usage exhaustion | Session stopped mid-work | Resume from working tree, not just last commit; keep incremental checkpoints |
| Hosted end-to-end acceptance | No confirmed signed-session results, pilot activation or device-to-web lifecycle yet | Main remaining work |

Anonymous HTTP 401 and RLS-enabled tables are not sufficient proof of correct authenticated permissions. A decoded backup is not proof of a successful restore. Local test results are not hosted acceptance. No confirmed GitHub push appears in the supplied logs.

## 6. Next Step

### A. Resume safely at the exact interruption point

In PowerShell:

```powershell
cd C:\agriwatch_mobile\agriwatch
git status --short
git branch --show-current
git log -5 --oneline
git remote -v
```

Read this handoff and `supabase/proposals/HOSTED_AUTHORITY_HANDOFF.md`, then inspect the latest logout diff and four pilot scripts. Check ignored files locally without printing secrets. Confirm Project A target and read-only current pilot status, including any already-created identities, memberships, access requests and records. Reconcile partial success across Firebase/Supabase; do not recreate accounts, reset credentials, rerun migrations or enroll duplicates blindly. If a new machine lacks `.local` files, reconstruct from reviewed tracked contracts and request required local access securely rather than committing private artifacts.

### B. Finish logout regression first

Review the shared helper and both callers; ensure confirmed logout clears authenticated state and back stack, opens authentication directly, and works when the workspace unmounts. Cancel must leave the session intact. Run targeted test and analysis, then full suite before release:

```powershell
flutter test test/features/migration_safety_test.dart
flutter analyze
flutter test
```

Use existing configured build script after inspecting its parameters and safe configuration. Install only with owner-approved data-preserving update (`adb install -r`) using the correct build/device. Do not replace a production session with a pilot session. Ask owner to test Profile and Settings logout, back navigation, sign-in again, and the corrected App Language appearance.

### C. Resume controlled hosted pilot (already authorized in supplied owner prompt)

Owner approved synthetic demo accounts and test records on Project A only, plus pilot-only flags **after** signed-session checks pass. This is not permission for general production activation, broad admin grants or changes to existing records. Approved cohort: Farmer A, Farmer B, Citizen, pending Authority applicant, PDMA, Agriculture, Irrigation, NGO, NDMA representatives and protected web administrator subject to the admin security boundary. Use synthetic/demo labels and no invented real phone numbers or official affiliations. Preserve credentials in protected local storage; do not print or commit them.

1. Inspect and repair the interrupted `.local/project-a-pilot-identity.cjs` invocation as needed; verify existing accounts before any retry. Use verified issuer/subject bindings and supported authentication. Never merge via unverified email/phone/name.
2. Complete scoped enrollment only for missing approved accounts. Use read-only checks to confirm pilot expiry, membership status, jurisdiction and capabilities. If protected admin review cannot be restricted appropriately, stop that action and request owner assistance.
3. Test actual signed sessions for Firebase and supported Supabase auth: canonical identity, profile name, legacy ownership, pending/rejected/revoked membership denial, non-pilot denial, cross-account and cross-jurisdiction denial, anonymous denial, unassigned NGO denial. Service-role success is not evidence of user authorization.
4. Only after these pass, enable Authority/farm flags in restricted pilot clients; keep general production flags disabled. Prefer separate pilot Android application ID and storage if feasible. Never clear or uninstall existing owner app.
5. Run real hosted synthetic complaint workflow: Farmer submits crop damage → actual CMP reference → Agriculture demo organization → review → request info → Farmer replies → progress → resolution → closure → reporter sees actual status/history. Verify irrigation and citizen reports, fallback when no recipient, PDMA oversight/NDMA escalation, transfers, NGO explicit assignment, retries/concurrency and cross-client consistency. No real organizations contacted or real cases modified.
6. Test hosted farm CRUD and watering history, deletion preserving history, restart and logout/login persistence, Farmer A/B isolation, Citizen denial, revision and retry handling. Keep test records isolated and labeled.
7. Verify actual available web UI and mobile flows; record which surfaces were tested, distinguish API-only tests from UI/device acceptance, and disclose unavailable teammate repositories/deployments.

### D. Stable non-AI checkpoint and GitHub

- Re-run Flutter analysis/tests, backend/web tests using repository scripts, database integration tests, and configured Android/web builds. Recheck prior six device workflows and all three registered account types. Check outstanding non-AI requirements, including alerts, situation PDFs and approved scope improvements; do not declare completeness solely from pilot success.
- Preserve the backup securely; if feasible, rehearse restoration in an isolated local environment. Never restore into Project A or Project B.
- Update implementation/regression/architecture/reporting/backend/hosted handoff docs and this file. Include actual results, failure causes, flags, remaining blockers and next steps. Save reviewed local commits incrementally.
- Owner requested a GitHub push after work; verify actual remote/branch, inspect teammate changes and review exact outgoing commits including history for secrets, database dumps, credentials, private logs, signing material and `.local` artifacts. Stage only reviewed files. Do not force-push or overwrite teammate work. Confirm branch destination if uncertain; earlier recommendation was a development branch until pilot acceptance. Report actual push status, not intent.
- Present remaining general activation/release decisions separately; no unrestricted activation without owner approval. AI model integration follows on a separate workstream/branch once stable non-AI baseline is established.

**Resume instruction:** prioritize the logout test and partial-pilot reconciliation. Do not repeat completed architecture, backup or schema deployment work. Keep changes targeted and record evidence before claiming success.
